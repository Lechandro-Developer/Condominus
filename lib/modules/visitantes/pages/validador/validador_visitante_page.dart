import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/models/users_model.dart';
import 'package:projeto_condomin/modules/visitantes/models/visitante_model.dart';
import 'package:projeto_condomin/modules/visitantes/pages/validador/scanner_qr_visitante_page.dart';
import 'package:projeto_condomin/modules/visitantes/services/visitante_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class ValidadorVisitantePage extends StatefulWidget {
  final UsersModel usuarioLogado;
  final String cond;
  final String? codigoInicial;

  const ValidadorVisitantePage({
    super.key,
    required this.usuarioLogado,
    required this.cond,
    this.codigoInicial,
  });

  @override
  State<ValidadorVisitantePage> createState() => _ValidadorVisitantePageState();
}

class CodigoFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String text = newValue.text.toUpperCase().replaceAll('-', '');

    if (text.length > 10) {
      text = text.substring(0, 10);
    }

    String formatted = text;
    if (text.length > 3) {
      formatted = '${text.substring(0, 3)}-${text.substring(3)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _ValidadorVisitantePageState extends State<ValidadorVisitantePage> {
  final _service = VisitantesService();
  final _codigoCtrl = TextEditingController();

  bool _loading = false;
  _ValidacaoResultado? _resultado;

  @override
  void initState() {
    super.initState();
    final cod = (widget.codigoInicial ?? '').trim();
    if (cod.isNotEmpty) _codigoCtrl.text = cod;
  }

  @override
  void dispose() {
    _codigoCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanQr() async {
    final codigo = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ScannerQrVisitantePage()),
    );

    if (!mounted) return;
    if (codigo == null || codigo.trim().isEmpty) return;

    _codigoCtrl.text = codigo.trim();
    await _validar();
  }

  DateTime _soDia(DateTime d) => DateTime(d.year, d.month, d.day);

  int _toMin(DateTime d) => d.hour * 60 + d.minute;

  String _formatPeriodoPrestador(DateTime de, DateTime ate) {
    final dataIniStr = DateFormat('dd/MM/yyyy').format(de);
    final dataFimStr = DateFormat('dd/MM/yyyy').format(ate);
    final horaIniStr = DateFormat('HH:mm').format(de);
    final horaFimStr = DateFormat('HH:mm').format(ate);

    return 'Dias: $dataIniStr até $dataFimStr\nHorário: $horaIniStr até $horaFimStr';
  }

  Future<void> _validar() async {
    final codigo = _codigoCtrl.text.trim();

    if (codigo.isEmpty) {
      setState(() {
        _resultado = _ValidacaoResultado.erro('Informe o código do visitante.');
      });
      return;
    }

    setState(() {
      _loading = true;
      _resultado = null;
    });

    try {
      final v = await _service.buscarPorCodigo(
        cond: widget.cond,
        codigo: codigo,
      );

      if (v == null) {
        setState(() {
          _resultado = _ValidacaoResultado.erro('Código não encontrado.');
        });
        return;
      }

      final agora = DateTime.now().toLocal();
      final deLocal = v.validoDe.toLocal();
      final ateLocal = v.validoAte.toLocal();
      final isPrestador = v.tipo.trim().toLowerCase() == 'prestador';

      if (agora.isBefore(deLocal)) {
        setState(() {
          _resultado = _ValidacaoResultado.erro(
            isPrestador
                ? 'Ainda não está liberado.\n${_formatPeriodoPrestador(deLocal, ateLocal)}'
                : 'Convite não é válido para hoje.\n'
                      'Válido em: ${DateFormat('dd/MM/yyyy').format(deLocal)}',
            visitante: v,
          );
        });
        return;
      }

      if (agora.isAfter(ateLocal)) {
        await _service.expirarSePassou(cond: widget.cond, id: v.id);

        if (!mounted) return;
        setState(() {
          _resultado = _ValidacaoResultado.erro(
            'Convite expirado.\n'
            'Válido até: ${DateFormat('dd/MM/yyyy HH:mm').format(ateLocal)}',
            visitante: v,
          );
        });
        return;
      }

      final statusAtual = v.status.trim().toLowerCase();
      if (statusAtual != 'ativo') {
        setState(() {
          _resultado = _ValidacaoResultado.erro(
            'Convite não está ativo (status: ${v.status}).',
            visitante: v,
          );
        });
        return;
      }

      bool dentroDoPeriodo;

      if (isPrestador) {
        final hoje = _soDia(agora);
        final dataIni = _soDia(deLocal);
        final dataFim = _soDia(ateLocal);
        final dentroDaData = !hoje.isBefore(dataIni) && !hoje.isAfter(dataFim);

        final agoraMin = _toMin(agora);
        final entradaMin = _toMin(deLocal);
        final saidaMin = _toMin(ateLocal);

        final dentroDaHora = entradaMin <= saidaMin
            ? (agoraMin >= entradaMin && agoraMin <= saidaMin)
            : (agoraMin >= entradaMin || agoraMin <= saidaMin);

        dentroDoPeriodo = dentroDaData && dentroDaHora;
      } else {
        dentroDoPeriodo = _soDia(agora) == _soDia(deLocal);
      }

      if (!dentroDoPeriodo) {
        setState(() {
          _resultado = _ValidacaoResultado.erro(
            isPrestador
                ? 'Fora do período permitido.\n${_formatPeriodoPrestador(deLocal, ateLocal)}'
                : 'Convite não é válido para hoje.\n'
                      'Válido em: ${DateFormat('dd/MM/yyyy').format(deLocal)}',
            visitante: v,
          );
        });
        return;
      }

      await _service.registrarEntrada(cond: widget.cond, id: v.id);

      if (!mounted) return;
      setState(() {
        _resultado = _ValidacaoResultado.sucesso(
          'Entrada liberada ✅',
          visitante: v,
        );
      });

      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _resultado = _ValidacaoResultado.erro('Erro ao validar: $e');
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: const AppBarPadrao(titulo: 'Validador de Visitantes'),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardCodigo(),
              const SizedBox(height: 12),
              if (_resultado != null) _cardResultado(_resultado!),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardCodigo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Digite o código do visitante',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codigoCtrl,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                    CodigoFormatter(),
                  ],
                  onSubmitted: (_) => _loading ? null : _validar(),
                  decoration: InputDecoration(
                    labelText: 'Código',
                    prefixIcon: const Icon(Icons.key_rounded),
                    filled: true,
                    fillColor: const Color(0xFFF6F7FB),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.black.withOpacity(0.06),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _loading ? null : _scanQr,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6A5AE0),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: const Icon(Icons.qr_code_scanner_rounded),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _validar,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.verified_rounded),
              label: Text(_loading ? 'Validando...' : 'Validar entrada'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6A5AE0),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardResultado(_ValidacaoResultado r) {
    final cor = r.ok ? Colors.green : Colors.red;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cor.withOpacity(0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cor.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                r.ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: cor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  r.titulo,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: cor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            r.mensagem,
            style: TextStyle(
              color: Colors.black.withOpacity(0.75),
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
          if (r.visitante != null) ...[
            const SizedBox(height: 12),
            _detalhesVisitante(r.visitante!),
          ],
        ],
      ),
    );
  }

  Widget _detalhesVisitante(VisitanteModel v) {
    final tipo = v.tipo == 'prestador' ? 'Prestador' : 'Visitante';
    final ap = (v.apartamento ?? '').trim().isEmpty
        ? '-'
        : v.apartamento!.trim();

    final isPrestador = v.tipo.trim().toLowerCase() == 'prestador';
    final validade = isPrestador
        ? '${DateFormat('dd/MM/yyyy HH:mm').format(v.validoDe.toLocal())}'
              ' até ${DateFormat('dd/MM/yyyy HH:mm').format(v.validoAte.toLocal())}'
        : DateFormat('dd/MM/yyyy').format(v.validoDe.toLocal());

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.70),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(v.nome, style: const TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text(
            '$tipo • Ap $ap • ${v.moradorNome}',
            style: TextStyle(
              color: Colors.black.withOpacity(0.70),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Válido: $validade',
            style: TextStyle(
              color: Colors.black.withOpacity(0.60),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ValidacaoResultado {
  final bool ok;
  final String titulo;
  final String mensagem;
  final VisitanteModel? visitante;

  const _ValidacaoResultado._(
    this.ok,
    this.titulo,
    this.mensagem, {
    this.visitante,
  });

  factory _ValidacaoResultado.sucesso(String msg, {VisitanteModel? visitante}) {
    return _ValidacaoResultado._(
      true,
      'Entrada liberada',
      msg,
      visitante: visitante,
    );
  }

  factory _ValidacaoResultado.erro(String msg, {VisitanteModel? visitante}) {
    return _ValidacaoResultado._(
      false,
      'Entrada negada',
      msg,
      visitante: visitante,
    );
  }
}
