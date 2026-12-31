import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'package:projeto_condomin/models/users_model.dart';
import 'package:projeto_condomin/modules/visitantes/services/visitante_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/time_picker_5min.dart';

class CriarVisitantePage extends StatefulWidget {
  final String cond;
  final UsersModel usuarioLogado;

  const CriarVisitantePage({
    super.key,
    required this.cond,
    required this.usuarioLogado,
  });

  @override
  State<CriarVisitantePage> createState() => _CriarVisitantePageState();
}

class _CriarVisitantePageState extends State<CriarVisitantePage> {
  final _service = VisitantesService();

  final _nome = TextEditingController();
  final _cpf = TextEditingController();
  final _placa = TextEditingController();
  final _obs = TextEditingController();

  TimeOfDay? _horaEntrada;
  TimeOfDay? _horaSaida;

  DateTime? dataInicio;
  DateTime? dataFim;

  bool _salvando = false;
  String tipo = 'visitante';

  final _df = DateFormat('dd/MM/yyyy');

  final _cpfMask = MaskTextInputFormatter(
    mask: '###.###.###-##',
    filter: {"#": RegExp(r'[0-9]')},
  );

  @override
  void dispose() {
    _nome.dispose();
    _cpf.dispose();
    _placa.dispose();
    _obs.dispose();
    super.dispose();
  }

  bool _cpfValido(String cpf) {
    cpf = cpf.replaceAll(RegExp(r'[^0-9]'), '');

    if (cpf.length != 11) return false;
    if (RegExp(r'^(\d)\1*$').hasMatch(cpf)) return false;

    int calcDigito(String str, int peso) {
      int soma = 0;
      for (int i = 0; i < str.length; i++) {
        soma += int.parse(str[i]) * peso--;
      }
      final resto = soma % 11;
      return resto < 2 ? 0 : 11 - resto;
    }

    final dig1 = calcDigito(cpf.substring(0, 9), 10);
    final dig2 = calcDigito(cpf.substring(0, 10), 11);

    return cpf.endsWith('$dig1$dig2');
  }

  bool get _isPrestador => tipo == 'prestador';

  DateTime _soDia(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _juntarDataHora(DateTime data, TimeOfDay hora) {
    return DateTime(data.year, data.month, data.day, hora.hour, hora.minute);
  }

  void _snack(String msg, {Color color = Colors.red}) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  void _setTipo(String novo) {
    setState(() {
      tipo = novo;

      dataInicio = null;
      dataFim = null;
      _horaEntrada = null;
      _horaSaida = null;

      if (tipo == 'visitante') _cpf.clear();
    });
  }

  Future<DateTime?> _pickInicio() async {
    final maxDias = _isPrestador ? 30 : 7;
    return showDatePicker(
      context: context,
      initialDate: dataInicio ?? DateTime.now(),
      firstDate: _soDia(DateTime.now()),
      lastDate: _soDia(DateTime.now().add(Duration(days: maxDias))),
    );
  }

  Future<DateTime?> _pickFim() async {
    final base = _soDia(dataInicio ?? DateTime.now());
    return showDatePicker(
      context: context,
      initialDate: dataFim ?? base,
      firstDate: base,
      lastDate: _soDia(DateTime.now().add(const Duration(days: 30))),
    );
  }

  Future<TimeOfDay?> _pickTime5(TimeOfDay initial) async {
    return showTimePicker5Min(context, initial);
  }

  Future<void> _salvar() async {
    if (_salvando) return;

    final nome = _nome.text.trim();
    final cpf = _cpf.text.trim();

    if (nome.isEmpty) {
      _snack('Informe o nome.');
      return;
    }

    if (_isPrestador && cpf.isEmpty) {
      _snack('CPF é obrigatório para prestador.');
      return;
    }

    if (cpf.isNotEmpty && !_cpfValido(cpf)) {
      _snack('CPF inválido.');
      return;
    }

    if (_isPrestador) {
      if (dataInicio == null || dataFim == null) {
        _snack('Selecione a data de início e a data final.');
        return;
      }

      if (_soDia(dataFim!).isBefore(_soDia(dataInicio!))) {
        _snack('Data final deve ser igual ou após a data de início.');
        return;
      }

      if (_horaEntrada == null || _horaSaida == null) {
        _snack('Selecione o horário de entrada e saída.');
        return;
      }
    } else {
      if (dataInicio == null) {
        _snack('Selecione a data.');
        return;
      }
    }

    DateTime validoDe;
    DateTime validoAte;

    if (_isPrestador) {
      final ini = _soDia(dataInicio!);
      final fim = _soDia(dataFim!);

      validoDe = _juntarDataHora(ini, _horaEntrada!);
      validoAte = _juntarDataHora(fim, _horaSaida!);

      if (!validoAte.isAfter(validoDe)) {
        _snack('Saída deve ser após a entrada.');
        return;
      }
    } else {
      final d = _soDia(dataInicio!);
      validoDe = DateTime(d.year, d.month, d.day, 0, 0);
      validoAte = DateTime(d.year, d.month, d.day, 23, 59);
    }

    setState(() => _salvando = true);

    try {
      await _service.criarConvite(
        criadoPorId: widget.usuarioLogado.id,
        cond: widget.cond,
        tipo: tipo,
        nome: nome,
        cpf: cpf.isEmpty ? null : cpf,
        placa: _placa.text.trim(),
        observacao: _obs.text.trim(),
        apartamento: (widget.usuarioLogado.apartamento ?? '').toString(),
        bloco: (widget.usuarioLogado.bloco ?? '').toString(),
        moradorId: widget.usuarioLogado.id,
        moradorNome: widget.usuarioLogado.nome,
        criadoPorRole: widget.usuarioLogado.role,
        criadoPorNome: widget.usuarioLogado.nome,
        validoDe: validoDe,
        validoAte: validoAte,
      );

      if (!mounted) return;
      _snack('Convite criado ✅', color: Colors.green);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _snack('Erro: $e');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final apartamento = (widget.usuarioLogado.apartamento ?? '')
        .toString()
        .trim();
    final bloco = (widget.usuarioLogado.bloco ?? '').toString().trim();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: const AppBarPadrao(titulo: 'Criar convite'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          children: [
            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tipo',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Visitante'),
                        selected: tipo == 'visitante',
                        selectedColor: Colors.deepPurple,
                        labelStyle: TextStyle(
                          color: tipo == 'visitante'
                              ? Colors.white
                              : Colors.black,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: _salvando
                            ? null
                            : (_) => _setTipo('visitante'),
                      ),
                      ChoiceChip(
                        label: const Text('Prestador'),
                        selected: tipo == 'prestador',
                        selectedColor: Colors.deepPurple,
                        labelStyle: TextStyle(
                          color: tipo == 'prestador'
                              ? Colors.white
                              : Colors.black,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: _salvando
                            ? null
                            : (_) => _setTipo('prestador'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _nome,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Nome*',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    controller: _cpf,
                    keyboardType: TextInputType.number,
                    inputFormatters: [_cpfMask],
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: _isPrestador
                          ? 'CPF do Prestador*'
                          : 'CPF (opcional)',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),
                  TextField(
                    controller: _placa,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Placa (opcional)',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),
                  TextField(
                    controller: _obs,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Observação (opcional)',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (bloco.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        'Bloco: $bloco',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                  if (apartamento.isNotEmpty)
                    Text(
                      'Apartamento: $apartamento',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            _card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Validade',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),

                  if (!_isPrestador) ...[
                    OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_month_rounded),
                      label: Text(
                        dataInicio == null
                            ? 'Selecionar data'
                            : _df.format(dataInicio!),
                      ),
                      onPressed: _salvando
                          ? null
                          : () async {
                              final pick = await _pickInicio();
                              if (pick != null) {
                                setState(() => dataInicio = pick);
                              }
                            },
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: Text(
                        'Visitante: vale o dia inteiro (00:00 até 23:59).',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.black.withOpacity(0.55),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.calendar_month_rounded),
                            label: Text(
                              dataInicio == null
                                  ? 'Início'
                                  : _df.format(dataInicio!),
                            ),
                            onPressed: _salvando
                                ? null
                                : () async {
                                    final pick = await _pickInicio();
                                    if (pick != null) {
                                      setState(() {
                                        dataInicio = pick;
                                        if (dataFim != null &&
                                            _soDia(
                                              dataFim!,
                                            ).isBefore(_soDia(pick))) {
                                          dataFim = pick;
                                        }
                                      });
                                    }
                                  },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.calendar_month_rounded),
                            label: Text(
                              dataFim == null ? 'Final' : _df.format(dataFim!),
                            ),
                            onPressed: _salvando
                                ? null
                                : () async {
                                    final pick = await _pickFim();
                                    if (pick != null) {
                                      setState(() => dataFim = pick);
                                    }
                                  },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.login_rounded),
                            label: Text(
                              _horaEntrada == null
                                  ? 'Entrada'
                                  : _horaEntrada!.format(context),
                            ),
                            onPressed: _salvando
                                ? null
                                : () async {
                                    final pick = await _pickTime5(
                                      _horaEntrada ?? TimeOfDay.now(),
                                    );
                                    if (pick != null) {
                                      setState(() => _horaEntrada = pick);
                                    }
                                  },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.logout_rounded),
                            label: Text(
                              _horaSaida == null
                                  ? 'Saída'
                                  : _horaSaida!.format(context),
                            ),
                            onPressed: _salvando
                                ? null
                                : () async {
                                    final base =
                                        _horaEntrada ?? TimeOfDay.now();
                                    final pick = await _pickTime5(base);
                                    if (pick != null) {
                                      setState(() => _horaSaida = pick);
                                    }
                                  },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: Text(
                        'Prestador: acesso somente nesse intervalo.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.black.withOpacity(0.55),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 14),

            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                icon: _salvando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: Text(_salvando ? 'Salvando...' : 'Criar convite'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _salvando ? null : _salvar,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: child,
    );
  }
}
