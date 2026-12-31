import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/reservas/models/recurso_model.dart';
import 'package:projeto_condomin/modules/reservas/services/recurso_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/time_picker_5min.dart';

class CriarRecursoPage extends StatefulWidget {
  const CriarRecursoPage({super.key});

  @override
  State<CriarRecursoPage> createState() => _CriarRecursoPageState();
}

enum FormatoReservaRecurso { diaInteiro, periodos }

class _CriarRecursoPageState extends State<CriarRecursoPage> {
  final _nomeController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _valorDiaUtilController = TextEditingController();
  final _valorFimSemanaFeriadoController = TextEditingController();

  final _contratoTextoController = TextEditingController();
  final _contratoVersaoController = TextEditingController(
    text: 'Termos de reserva',
  );
  final _horasCancelamentoController = TextEditingController(text: '24');
  final _valorMultaController = TextEditingController();

  final _recursoService = RecursoService();
  final List<_AdicionalFormItem> _adicionais = [];

  String _termosPadrao() {
    return '''
TERMO DE UTILIZAÇÃO DO ESPAÇO

Ao realizar a reserva deste recurso, o morador declara estar ciente e de acordo com as seguintes condições:

1. A reserva garante o direito de uso do espaço apenas no período selecionado.
2. Em caso de cancelamento fora do prazo mínimo definido, poderá ser aplicada multa conforme regras do condomínio.
3. Caso o morador não compareça e não realize o cancelamento, o valor da reserva poderá ser cobrado integralmente.
4. O espaço deve ser utilizado de forma adequada, sendo o morador responsável por eventuais danos causados.
5. O condomínio poderá aplicar penalidades em caso de descumprimento das regras.

Ao prosseguir, o morador concorda integralmente com estes termos.
''';
  }

  bool _carregando = false;
  // ignore: unused_field
  String? _condUsuario;

  bool _exigirAceiteContrato = false;
  bool _aplicarMultaForaPrazo = false;

  FormatoReservaRecurso formato = FormatoReservaRecurso.diaInteiro;

  final List<_Periodo> _periodos = [
    _Periodo(
      inicio: const TimeOfDay(hour: 7, minute: 0),
      fim: const TimeOfDay(hour: 12, minute: 0),
    ),
    _Periodo(
      inicio: const TimeOfDay(hour: 13, minute: 0),
      fim: const TimeOfDay(hour: 17, minute: 0),
    ),
  ];

  static const int _minPeriodos = 2;
  static const int _maxPeriodos = 6;

  @override
  void initState() {
    super.initState();
    _carregarUsuario();
  }

  Future<void> _carregarUsuario() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final data = doc.data() ?? {};
    if (!mounted) return;

    setState(() {
      _condUsuario = (data['cond'] ?? '').toString();
    });
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _descricaoController.dispose();
    _valorDiaUtilController.dispose();
    _valorFimSemanaFeriadoController.dispose();
    _contratoTextoController.dispose();
    _contratoVersaoController.dispose();
    _horasCancelamentoController.dispose();
    _valorMultaController.dispose();

    for (final item in _adicionais) {
      item.nomeController.dispose();
      item.valorController.dispose();
    }

    super.dispose();
  }

  Future<void> _pickTime({
    required TimeOfDay initial,
    required void Function(TimeOfDay) onPicked,
  }) async {
    final picked = await showTimePicker5Min(context, initial);
    if (picked != null) onPicked(picked);
  }

  String _fmt(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  String? _validarPeriodos() {
    if (formato == FormatoReservaRecurso.diaInteiro) return null;

    if (_periodos.length < _minPeriodos) {
      return 'Adicione pelo menos $_minPeriodos períodos.';
    }

    for (final p in _periodos) {
      if (_toMinutes(p.inicio) >= _toMinutes(p.fim)) {
        return 'Verifique os horários: início precisa ser antes do fim.';
      }
    }

    final sorted = [..._periodos]
      ..sort((a, b) => _toMinutes(a.inicio).compareTo(_toMinutes(b.inicio)));

    for (int i = 0; i < sorted.length - 1; i++) {
      final fimAtual = _toMinutes(sorted[i].fim);
      final iniProximo = _toMinutes(sorted[i + 1].inicio);
      if (fimAtual > iniProximo) return 'Os períodos não podem se sobrepor.';
    }

    return null;
  }

  void _addPeriodo() {
    if (_periodos.length >= _maxPeriodos) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Limite de $_maxPeriodos períodos atingido.')),
      );
      return;
    }

    final last = _periodos.last;
    final startMin = _toMinutes(last.fim);

    if (startMin >= (23 * 60 + 55)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não há espaço para adicionar mais períodos.'),
        ),
      );
      return;
    }

    final endMin = (startMin + 60).clamp(0, 23 * 60 + 59);

    TimeOfDay fromMinutes(int total) =>
        TimeOfDay(hour: total ~/ 60, minute: total % 60);

    setState(() {
      _periodos.add(
        _Periodo(inicio: fromMinutes(startMin), fim: fromMinutes(endMin)),
      );
    });
  }

  void _removePeriodo(int index) {
    if (_periodos.length <= _minPeriodos) return;
    setState(() => _periodos.removeAt(index));
  }

  void _adicionarAdicional() {
    setState(() {
      _adicionais.add(
        _AdicionalFormItem(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          nomeController: TextEditingController(),
          valorController: TextEditingController(),
        ),
      );
    });
  }

  void _removerAdicional(int index) {
    final item = _adicionais[index];
    item.nomeController.dispose();
    item.valorController.dispose();

    setState(() {
      _adicionais.removeAt(index);
    });
  }

  double? _parseValor(String input) {
    var raw = input.trim();
    if (raw.isEmpty) return null;

    raw = raw
        .replaceAll('R\$', '')
        .replaceAll(' ', '')
        .replaceAll('.', '')
        .replaceAll(',', '.');

    final v = double.tryParse(raw);
    if (v == null || v < 0) return double.nan;
    return v;
  }

  int? _parseInt(String input) {
    final raw = input.trim();
    if (raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  Future<void> _salvarRecurso() async {
    if (_carregando) return;

    final nome = _nomeController.text.trim();
    final descricao = _descricaoController.text.trim();

    if (nome.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('O nome do recurso é obrigatório')),
      );
      return;
    }

    final erro = _validarPeriodos();
    if (erro != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
      return;
    }

    final valorDiaUtil = _parseValor(_valorDiaUtilController.text);
    if (valorDiaUtil != null && valorDiaUtil.isNaN) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Valor de dia útil inválido.')),
      );
      return;
    }

    final valorFimSemanaFeriado = _parseValor(
      _valorFimSemanaFeriadoController.text,
    );
    if (valorFimSemanaFeriado != null && valorFimSemanaFeriado.isNaN) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Valor de fim de semana/feriado inválido.'),
        ),
      );
      return;
    }

    final horasCancelamento = _parseInt(_horasCancelamentoController.text);
    if (horasCancelamento == null || horasCancelamento < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Prazo de cancelamento inválido.')),
      );
      return;
    }

    final valorMulta = _parseValor(_valorMultaController.text);
    if (valorMulta != null && valorMulta.isNaN) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Valor da multa inválido.')));
      return;
    }

    if (_exigirAceiteContrato && _contratoTextoController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe os termos do contrato.')),
      );
      return;
    }

    final adicionais = <AdicionalRecursoModel>[];

    for (final item in _adicionais) {
      final nomeExtra = item.nomeController.text.trim();
      final valorExtra = _parseValor(item.valorController.text);

      if (nomeExtra.isEmpty && item.valorController.text.trim().isEmpty) {
        continue;
      }

      if (nomeExtra.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Todo adicional precisa ter nome.')),
        );
        return;
      }

      if (valorExtra == null || valorExtra.isNaN) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Valor inválido no adicional "$nomeExtra".')),
        );
        return;
      }

      adicionais.add(
        AdicionalRecursoModel(id: item.id, nome: nomeExtra, valor: valorExtra),
      );
    }

    final bool diaTodo = (formato == FormatoReservaRecurso.diaInteiro);

    setState(() => _carregando = true);

    try {
      final periodosMap = diaTodo
          ? const [
              {'inicio': '00:00', 'fim': '23:59'},
            ]
          : _periodos
                .map((p) => {'inicio': _fmt(p.inicio), 'fim': _fmt(p.fim)})
                .toList();

      await _recursoService.criarRecurso(
        nome: nome,
        descricao: descricao,
        diaTodo: diaTodo,
        periodos: periodosMap,
        valorDiaUtil: valorDiaUtil,
        valorFimSemanaFeriado: valorFimSemanaFeriado,
        adicionais: adicionais,
        exigirAceiteContrato: _exigirAceiteContrato,
        contratoReservaTexto: _contratoTextoController.text.trim(),
        contratoReservaVersao: _contratoVersaoController.text.trim().isEmpty
            ? 'Termos de reserva'
            : _contratoVersaoController.text.trim(),
        horasMinimasCancelamentoSemMulta: horasCancelamento,
        aplicarMultaPorCancelamentoForaPrazo: _aplicarMultaForaPrazo,
        valorMultaCancelamento: _aplicarMultaForaPrazo ? valorMulta : null,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recurso criado com sucesso')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao criar recurso: $e')));
    } finally {
      if (mounted) setState(() => _carregando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarPadrao(titleWidget: const Text('Criar Recurso')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
          children: [
            AppAnimations.fadeSlide(index: 0, child: _cardFormBasico()),
            const SizedBox(height: 14),
            AppAnimations.fadeSlide(index: 1, child: _cardValoresEAdicionais()),
            const SizedBox(height: 14),
            AppAnimations.fadeSlide(index: 2, child: _cardFormatoReserva()),
            const SizedBox(height: 14),

            AppAnimations.fadeSlide(
              index: 3,
              child: AppAnimations.switcher(
                key: ValueKey('formato_${formato.name}'),
                child: formato == FormatoReservaRecurso.diaInteiro
                    ? _cardDiaInteiro()
                    : _cardPeriodos(),
              ),
            ),

            const SizedBox(height: 14),
            AppAnimations.fadeSlide(
              index: 4,
              child: _cardContratoECancelamento(),
            ),
            const SizedBox(height: 16),
            AppAnimations.fadeSlide(
              index: 5,
              beginOffset: const Offset(0, 0.15),
              child: _botaoSalvar(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardFormBasico() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informações do recurso',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          TextField(
            maxLength: 30,
            controller: _nomeController,
            decoration: InputDecoration(
              labelText: 'Nome do recurso',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descricaoController,
            maxLength: 40,
            maxLines: 1,
            decoration: InputDecoration(
              labelText: 'Descrição (opcional)',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardValoresEAdicionais() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Valores e opcionais',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            'Defina valores diferentes para dia útil e para fim de semana/feriado.',
            style: TextStyle(
              fontSize: 13,
              color: Colors.black.withOpacity(0.60),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _valorDiaUtilController,
            maxLength: 12,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Valor dia útil',
              hintText: 'Ex: 100,00',
              filled: true,
              fillColor: const Color(0xFFF6F7FB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              prefixIcon: const Icon(Icons.attach_money_rounded),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _valorFimSemanaFeriadoController,
            maxLength: 12,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Valor fim de semana/feriado',
              hintText: 'Ex: 150,00',
              filled: true,
              fillColor: const Color(0xFFF6F7FB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              prefixIcon: const Icon(Icons.event_available_rounded),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Opcionais extras',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _adicionarAdicional,
                icon: const Icon(Icons.add),
                label: const Text('Adicionar'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_adicionais.isEmpty)
            Text(
              'Se não adicionar nada, a reserva terá somente o valor base.',
              style: TextStyle(
                fontSize: 12.5,
                color: Colors.black.withOpacity(0.55),
                fontWeight: FontWeight.w600,
              ),
            ),
          ...List.generate(_adicionais.length, (index) {
            final item = _adicionais[index];

            return Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  Expanded(
                    flex: 6,
                    child: TextField(
                      controller: item.nomeController,
                      decoration: InputDecoration(
                        labelText: 'Nome do adicional',
                        filled: true,
                        fillColor: const Color(0xFFF6F7FB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: TextField(
                      controller: item.valorController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Valor',
                        filled: true,
                        fillColor: const Color(0xFFF6F7FB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _removerAdicional(index),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _cardFormatoReserva() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Formato de reserva',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            'Escolha como o morador vai reservar este recurso.',
            style: TextStyle(
              fontSize: 13,
              color: Colors.black.withOpacity(0.60),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Dia inteiro'),
                selected: formato == FormatoReservaRecurso.diaInteiro,
                selectedColor: Colors.deepPurple,
                labelStyle: TextStyle(
                  color: formato == FormatoReservaRecurso.diaInteiro
                      ? Colors.white
                      : Colors.black,
                  fontWeight: FontWeight.w800,
                ),
                onSelected: (_) =>
                    setState(() => formato = FormatoReservaRecurso.diaInteiro),
              ),
              ChoiceChip(
                label: const Text('Períodos no dia'),
                selected: formato == FormatoReservaRecurso.periodos,
                selectedColor: Colors.deepPurple,
                labelStyle: TextStyle(
                  color: formato == FormatoReservaRecurso.periodos
                      ? Colors.white
                      : Colors.black,
                  fontWeight: FontWeight.w800,
                ),
                onSelected: (_) =>
                    setState(() => formato = FormatoReservaRecurso.periodos),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cardContratoECancelamento() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Contrato e cancelamento',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _exigirAceiteContrato,
            title: const Text(
              'Exigir aceite dos termos',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            onChanged: (v) {
              setState(() {
                _exigirAceiteContrato = v;

                // ✅ AUTO PREENCHER TEXTO PADRÃO
                if (v && _contratoTextoController.text.trim().isEmpty) {
                  _contratoTextoController.text = _termosPadrao();
                }
              });
            },
          ),
          if (_exigirAceiteContrato) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _contratoVersaoController,
              decoration: InputDecoration(
                labelText: 'Título dos termos',
                hintText: 'Ex: Termos de reserva',
                filled: true,
                fillColor: const Color(0xFFF6F7FB),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _contratoTextoController,
              maxLines: 6,
              decoration: InputDecoration(
                labelText: 'Texto dos termos da reserva',
                filled: true,
                fillColor: const Color(0xFFF6F7FB),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _horasCancelamentoController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Horas mínimas para cancelar sem multa',
              hintText: 'Ex: 24',
              filled: true,
              fillColor: const Color(0xFFF6F7FB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _aplicarMultaForaPrazo,
            title: const Text(
              'Aplicar multa fora do prazo',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            onChanged: (v) {
              setState(() {
                _aplicarMultaForaPrazo = v;
              });
            },
          ),
          if (_aplicarMultaForaPrazo) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _valorMultaController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Valor da multa',
                hintText: 'Ex: 50,00',
                filled: true,
                fillColor: const Color(0xFFF6F7FB),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _cardDiaInteiro() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.deepPurple.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.all_inclusive_rounded,
              color: Colors.deepPurple,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Reserva por dia inteiro.\nPeríodo fixo: 00:00 até 23:59.',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.black.withOpacity(0.70),
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardPeriodos() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Defina os períodos',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _addPeriodo,
                icon: const Icon(Icons.add),
                label: const Text('Adicionar'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ..._periodos.asMap().entries.map((e) {
            final idx = e.key;
            final p = e.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _periodoTile(
                index: idx,
                titulo: 'Período ${idx + 1}',
                periodo: p,
              ),
            );
          }),
          const SizedBox(height: 2),
          Text(
            'Mínimo: $_minPeriodos períodos • Máximo: $_maxPeriodos',
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.black.withOpacity(0.55),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _periodoTile({
    required int index,
    required String titulo,
    required _Periodo periodo,
  }) {
    final canRemove = _periodos.length > _minPeriodos;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            titulo,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _pickTime(
                  initial: periodo.inicio,
                  onPicked: (t) => setState(() => periodo.inicio = t),
                ),
                child: Text('Início: ${_fmt(periodo.inicio)}'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _pickTime(
                  initial: periodo.fim,
                  onPicked: (t) => setState(() => periodo.fim = t),
                ),
                child: Text('Fim: ${_fmt(periodo.fim)}'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: canRemove ? () => _removePeriodo(index) : null,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
      ],
    );
  }

  Widget _botaoSalvar() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton.icon(
        icon: _carregando
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.check_circle_outline),
        label: Text(_carregando ? 'Salvando...' : 'Salvar recurso'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: _carregando ? null : _salvarRecurso,
      ),
    );
  }
}

class _Periodo {
  TimeOfDay inicio;
  TimeOfDay fim;

  _Periodo({required this.inicio, required this.fim});
}

class _AdicionalFormItem {
  final String id;
  final TextEditingController nomeController;
  final TextEditingController valorController;

  _AdicionalFormItem({
    required this.id,
    required this.nomeController,
    required this.valorController,
  });
}
