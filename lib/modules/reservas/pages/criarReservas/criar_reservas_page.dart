import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/reservas/models/recurso_model.dart';
import 'package:projeto_condomin/modules/reservas/models/reserva_model.dart';
import 'package:projeto_condomin/modules/reservas/services/calendario_config_service.dart';
import 'package:projeto_condomin/modules/reservas/services/recurso_service.dart';
import 'package:projeto_condomin/modules/reservas/services/reserva_service.dart';
import 'package:projeto_condomin/modules/reservas/widgets/dialog_calendario_reservas.dart';
import 'package:projeto_condomin/modules/reservas/widgets/dialog_periodo_reserva.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class CriarReservaPage extends StatefulWidget {
  const CriarReservaPage({super.key});

  @override
  State<CriarReservaPage> createState() => _CriarReservaPageState();
}

class _CriarReservaPageState extends State<CriarReservaPage> {
  final _reservaService = ReservaService();
  final _recursoService = RecursoService();
  final _calendarioConfigService = CalendarioConfigService();

  RecursoModel? _recursoSelecionado;
  DateTime? _dataSelecionada;
  Map<String, String>? _periodoSelecionado;

  final Set<String> _adicionaisSelecionadosIds = {};
  bool _isFeriadoSelecionado = false;
  bool _isFimSemanaSelecionado = false;
  List<int> _diasFimSemanaConfig = const [6, 7];

  String? _condUsuario;
  String? _moradorNome;
  String? _moradorId;
  String? _moradorBloco;
  String? _moradorApartamento;

  bool _salvando = false;
  bool _aceitouContrato = false;

  final _df = DateFormat('dd/MM/yyyy');
  final _moeda = NumberFormat.simpleCurrency(locale: 'pt_BR');

  @override
  void initState() {
    super.initState();
    _carregarUsuario();
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> _carregarUsuario() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final data = userDoc.data() ?? <String, dynamic>{};
    final cond = (data['cond'] ?? '').toString();

    List<int> diasConfig = const [6, 7];
    if (cond.isNotEmpty) {
      final cfg = await _calendarioConfigService.obterConfig(cond);
      diasConfig = cfg.diasFimSemana;
    }

    if (!mounted) return;

    setState(() {
      _moradorId = user.uid;
      _condUsuario = cond;
      _moradorNome = (data['nome'] ?? 'Morador').toString();
      _moradorBloco = data['bloco']?.toString().trim();
      _moradorApartamento = data['apartamento']?.toString().trim();
      _diasFimSemanaConfig = diasConfig;
    });
  }

  Future<void> _abrirModalContratoReserva() async {
    final r = _recursoSelecionado;
    if (r == null) return;

    final texto = (r.contratoReservaTexto ?? '').trim();
    final scrollController = ScrollController();
    final ValueNotifier<bool> chegouAoFim = ValueNotifier(false);
    bool aceiteTemp = _aceitouContrato;

    void verificarScroll() {
      if (!scrollController.hasClients) return;

      final pos = scrollController.position;

      // se o texto cabe inteiro, já libera
      if (pos.maxScrollExtent <= 0) {
        if (!chegouAoFim.value) {
          chegouAoFim.value = true;
        }
        return;
      }

      final noFim = pos.pixels >= (pos.maxScrollExtent - 8);
      if (chegouAoFim.value != noFim) {
        chegouAoFim.value = noFim;
      }
    }

    scrollController.addListener(verificarScroll);

    scrollController.addListener(verificarScroll);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final media = MediaQuery.of(sheetContext);
        final alturaMax = media.size.height * 0.86;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          verificarScroll();
        });

        return SafeArea(
          child: Container(
            constraints: BoxConstraints(maxHeight: alturaMax),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: StatefulBuilder(
              builder: (context, setModalState) {
                return Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.deepPurple.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.description_outlined,
                              color: Colors.deepPurple,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Termos da reserva',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Leia com atenção antes de concluir a reserva.',
                          style: TextStyle(
                            fontSize: 12.8,
                            color: Colors.black.withOpacity(0.60),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Stack(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF6F7FB),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.black.withOpacity(0.06),
                                ),
                              ),
                              child: Scrollbar(
                                controller: scrollController,
                                thumbVisibility: true,
                                radius: const Radius.circular(999),
                                child: SingleChildScrollView(
                                  controller: scrollController,
                                  padding: const EdgeInsets.only(right: 8),
                                  child: Text(
                                    texto.isEmpty
                                        ? 'Este recurso exige aceite, mas ainda não possui termos cadastrados.'
                                        : texto,
                                    style: TextStyle(
                                      color: Colors.black.withOpacity(0.78),
                                      fontWeight: FontWeight.w600,
                                      height: 1.5,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            ValueListenableBuilder<bool>(
                              valueListenable: chegouAoFim,
                              builder: (_, fim, __) {
                                if (fim) return const SizedBox.shrink();

                                return Positioned(
                                  left: 12,
                                  right: 12,
                                  bottom: 10,
                                  child: IgnorePointer(
                                    child: Container(
                                      height: 34,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Colors.white.withOpacity(0),
                                            Colors.white.withOpacity(0.92),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      alignment: Alignment.bottomCenter,
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 4,
                                        ),
                                        child: Text(
                                          'Role para continuar lendo',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.black.withOpacity(
                                              0.50,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
                      child: ValueListenableBuilder<bool>(
                        valueListenable: chegouAoFim,
                        builder: (_, fim, __) {
                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: aceiteTemp
                                  ? Colors.green.withOpacity(0.08)
                                  : Colors.orange.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: aceiteTemp
                                    ? Colors.green.withOpacity(0.22)
                                    : Colors.orange.withOpacity(0.22),
                              ),
                            ),
                            child: CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              value: aceiteTemp,
                              onChanged: fim
                                  ? (v) {
                                      setModalState(() {
                                        aceiteTemp = v == true;
                                      });
                                    }
                                  : null,
                              title: const Text(
                                'Li e aceito os termos da reserva',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                              subtitle: Text(
                                !fim
                                    ? 'Role até o final do texto para liberar o aceite.'
                                    : (aceiteTemp
                                          ? 'Aceite confirmado.'
                                          : 'Marque para liberar a reserva.'),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(50),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text('Fechar'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ValueListenableBuilder<bool>(
                              valueListenable: chegouAoFim,
                              builder: (_, fim, __) {
                                return ElevatedButton(
                                  onPressed: (fim && aceiteTemp)
                                      ? () {
                                          setState(() {
                                            _aceitouContrato = true;
                                          });
                                          Navigator.pop(sheetContext);
                                        }
                                      : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.deepPurple,
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(50),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: const Text(
                                    'Salvar',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );

    scrollController.removeListener(verificarScroll);
    scrollController.dispose();
    chegouAoFim.dispose();
  }

  bool _isFimSemanaPorConfig(DateTime data) {
    return _diasFimSemanaConfig.contains(data.weekday);
  }

  List<String> _iniciosDoRecurso(RecursoModel r) {
    return r.periodos
        .map((p) => (p['inicio'] ?? '').trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  double _valorBaseAtual() {
    final r = _recursoSelecionado;
    if (r == null) return 0;

    if (_dataSelecionada == null) {
      return r.valorDiaUtil ?? r.valor ?? 0;
    }

    return r.valorBaseParaData(
      data: _dataSelecionada!,
      isFeriado: _isFeriadoSelecionado,
      isFimSemana: _isFimSemanaSelecionado,
    );
  }

  double _valorAdicionaisAtual() {
    final r = _recursoSelecionado;
    if (r == null) return 0;

    double total = 0;
    for (final item in r.adicionais) {
      if (_adicionaisSelecionadosIds.contains(item.id)) {
        total += item.valor;
      }
    }
    return total;
  }

  double _valorTotalAtual() {
    return _valorBaseAtual() + _valorAdicionaisAtual();
  }

  Future<void> _selecionarDataEPeriodo() async {
    final r = _recursoSelecionado;
    final cond = _condUsuario;

    if (r == null || cond == null || cond.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione um recurso primeiro.')),
      );
      return;
    }

    final data = await DialogCalendarioReservas.abrir(
      context,
      diaTodo: r.diaTodo,
      iniciosPeriodos: r.diaTodo ? const [] : _iniciosDoRecurso(r),
      initialFocusedDay: _dataSelecionada,
      carregarOcupadosDoMes: (mes) {
        return _reservaService.carregarOcupadosDoMes(
          cond: cond,
          recursoId: r.id,
          mes: mes,
          diaTodo: r.diaTodo,
        );
      },
    );

    if (data == null) return;

    final dataOnly = _dateOnly(data);

    bool ehFeriado = false;
    try {
      ehFeriado = await _recursoService.isFeriado(cond: cond, data: dataOnly);
    } catch (_) {
      ehFeriado = false;
    }

    final ehFimSemana = _isFimSemanaPorConfig(dataOnly);

    if (!mounted) return;
    setState(() {
      _dataSelecionada = dataOnly;
      _isFeriadoSelecionado = ehFeriado;
      _isFimSemanaSelecionado = ehFimSemana;
      _periodoSelecionado = null;
    });

    if (r.diaTodo) {
      final conflito = await _reservaService.existeConflitoNoDia(
        cond: cond,
        recursoId: r.id,
        diaDateOnly: dataOnly,
      );

      if (conflito) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Esse dia já está reservado para este recurso.'),
            backgroundColor: Colors.orange,
          ),
        );

        setState(() {
          _dataSelecionada = null;
          _periodoSelecionado = null;
          _isFeriadoSelecionado = false;
          _isFimSemanaSelecionado = false;
        });
        return;
      }

      return;
    }

    final jaTemReserva = await _reservaService.moradorJaReservouNoDia(
      cond: cond,
      recursoId: r.id,
      moradorId: _moradorId ?? '',
      diaDateOnly: dataOnly,
    );

    if (jaTemReserva) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Você já tem uma reserva desse recurso nesse dia. Cancele a reserva anterior para escolher outro período.',
          ),
          backgroundColor: Colors.orange,
        ),
      );

      setState(() {
        _dataSelecionada = null;
        _periodoSelecionado = null;
        _isFeriadoSelecionado = false;
        _isFimSemanaSelecionado = false;
      });
      return;
    }

    final ocupados = await _reservaService.carregarOcupadosDoDia(
      cond: cond,
      recursoId: r.id,
      diaDateOnly: dataOnly,
      diaTodo: false,
    );

    final periodo = await DialogPeriodoReserva.abrir(
      context,
      periodosDisponiveis: r.periodos,
      periodosOcupados: ocupados,
    );

    if (periodo == null) {
      if (!mounted) return;
      setState(() {
        _periodoSelecionado = null;
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _periodoSelecionado = periodo;
    });
  }

  DateTime _montarDateTimeReserva() {
    final d = _dataSelecionada!;
    final r = _recursoSelecionado!;

    if (r.diaTodo) {
      return DateTime(d.year, d.month, d.day, 0, 0);
    }

    final ini = (_periodoSelecionado?['inicio'] ?? '00:00').trim();
    final parts = ini.split(':');
    final h = int.parse(parts[0]);
    final m = int.parse(parts[1]);

    return DateTime(d.year, d.month, d.day, h, m);
  }

  Future<void> _confirmarReservar() async {
    if (_salvando) return;

    final r = _recursoSelecionado;
    final cond = _condUsuario;

    if (r == null ||
        cond == null ||
        cond.isEmpty ||
        _dataSelecionada == null ||
        _moradorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione recurso e data.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!r.diaTodo && _periodoSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione um período disponível.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (r.exigirAceiteContrato && !_aceitouContrato) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Você precisa aceitar os termos da reserva.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _salvando = true);

    try {
      final dataOnly = _dateOnly(_dataSelecionada!);

      if (!r.diaTodo) {
        final jaTemReserva = await _reservaService.moradorJaReservouNoDia(
          cond: cond,
          recursoId: r.id,
          moradorId: _moradorId ?? '',
          diaDateOnly: dataOnly,
        );

        if (jaTemReserva) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Você já tem uma reserva desse recurso nesse dia. Cancele a reserva anterior para escolher outro período.',
              ),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
      }

      final dataHora = _montarDateTimeReserva();

      final existe = r.diaTodo
          ? await _reservaService.existeConflitoNoDia(
              cond: cond,
              recursoId: r.id,
              diaDateOnly: dataOnly,
            )
          : await _reservaService.existeConflitoPeriodo(
              cond: cond,
              recursoId: r.id,
              diaDateOnly: dataOnly,
              periodoInicio: (_periodoSelecionado!['inicio'] ?? '').trim(),
            );

      if (existe) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              r.diaTodo
                  ? 'Esse dia já está reservado.'
                  : 'Esse período já está reservado.',
            ),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      final adicionaisSelecionados = r.adicionais
          .where((item) => _adicionaisSelecionadosIds.contains(item.id))
          .map(
            (item) => AdicionalSelecionadoReservaModel(
              id: item.id,
              nome: item.nome,
              valor: item.valor,
            ),
          )
          .toList();

      final valorBase = r.valorBaseParaData(
        data: dataOnly,
        isFeriado: _isFeriadoSelecionado,
        isFimSemana: _isFimSemanaSelecionado,
      );

      final valorAdicionais = adicionaisSelecionados.fold<double>(
        0,
        (soma, item) => soma + item.valor,
      );

      final valorTotal = valorBase + valorAdicionais;

      final fimSemanaOuFeriado =
          _isFeriadoSelecionado || _isFimSemanaSelecionado;

      final prazoLimiteCancelamento = dataHora.subtract(
        Duration(hours: r.horasMinimasCancelamentoSemMulta),
      );

      final reserva = ReservaModel(
        id: '',
        cond: cond,
        recursoId: r.id,
        recursoNome: r.nome,
        moradorId: _moradorId!,
        moradorNome: _moradorNome ?? 'Morador',
        bloco: (_moradorBloco ?? '').isEmpty ? null : _moradorBloco,
        apartamento: (_moradorApartamento ?? '').isEmpty
            ? null
            : _moradorApartamento,
        data: dataHora,
        tipo: r.diaTodo ? 'dia' : 'periodo',
        periodoInicio: r.diaTodo
            ? '00:00'
            : (_periodoSelecionado!['inicio'] ?? '').trim(),
        periodoFim: r.diaTodo
            ? '23:59'
            : (_periodoSelecionado!['fim'] ?? '').trim(),
        valor: valorTotal,
        valorBase: valorBase,
        valorAdicionais: valorAdicionais,
        valorTotal: valorTotal,
        fimSemanaOuFeriado: fimSemanaOuFeriado,
        adicionaisSelecionados: adicionaisSelecionados,
        status: 'ativa',
        cancelamentoForaPrazo: false,
        prazoLimiteCancelamento: prazoLimiteCancelamento,
        geraMultaCancelamento: false,
        valorMultaCancelamento: r.valorMultaCancelamento,
        contratoAceito: !r.exigirAceiteContrato || _aceitouContrato,
        contratoTextoSnapshot: r.exigirAceiteContrato
            ? (r.contratoReservaTexto ?? '')
            : null,
        contratoVersao: r.exigirAceiteContrato
            ? (r.contratoReservaVersao ?? 'v1')
            : null,
        contratoAceitoEm: r.exigirAceiteContrato ? DateTime.now() : null,
      );

      await _reservaService.criarReserva(reserva);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reserva criada com sucesso! ✅'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao criar reserva: $e')));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  String _textoSelecao() {
    if (_recursoSelecionado == null) {
      return 'Selecionar data';
    }

    if (_dataSelecionada == null) {
      return 'Selecionar data';
    }

    final r = _recursoSelecionado!;
    final data = _df.format(_dataSelecionada!);

    if (r.diaTodo) return '$data • 00:00 → 23:59';

    final ini = (_periodoSelecionado?['inicio'] ?? '').trim();
    final fim = (_periodoSelecionado?['fim'] ?? '').trim();

    if (ini.isEmpty || fim.isEmpty) {
      return '$data • Período não selecionado';
    }

    return '$data • $ini → $fim';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: const AppBarPadrao(titulo: 'Agendar Reserva'),
      body: _condUsuario == null
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _cardRecurso(),
                    const SizedBox(height: 14),
                    _cardDataPeriodo(),
                    const SizedBox(height: 14),
                    _cardValoresReserva(),
                    if (_recursoSelecionado?.exigirAceiteContrato == true) ...[
                      const SizedBox(height: 14),
                      _cardContratoReserva(),
                    ],
                    const SizedBox(height: 14),
                    _botaoReservar(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _cardRecurso() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: StreamBuilder<List<RecursoModel>>(
        stream: _recursoService.listarRecursos(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final recursos = snapshot.data ?? [];
          if (recursos.isEmpty) {
            return const Text('Nenhum recurso disponível.');
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _recursoSelecionado?.id,
                items: recursos
                    .map(
                      (r) => DropdownMenuItem(
                        value: r.id,
                        child: Text(
                          r.nome,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                decoration: InputDecoration(
                  labelText: 'Recurso',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  prefixIcon: const Icon(Icons.meeting_room_rounded),
                ),
                onChanged: (id) {
                  if (id == null) return;
                  final novo = recursos.firstWhere((x) => x.id == id);
                  setState(() {
                    _recursoSelecionado = novo;
                    _dataSelecionada = null;
                    _periodoSelecionado = null;
                    _adicionaisSelecionadosIds.clear();
                    _isFeriadoSelecionado = false;
                    _isFimSemanaSelecionado = false;
                    _aceitouContrato = false;
                  });
                },
              ),
              if (_recursoSelecionado != null) ...[
                const SizedBox(height: 10),
                Builder(
                  builder: (_) {
                    final r = _recursoSelecionado!;
                    final baseUtil = (r.valorDiaUtil ?? r.valor ?? 0)
                        .toDouble();
                    final baseFim =
                        (r.valorFimSemanaFeriado ??
                                r.valorDiaUtil ??
                                r.valor ??
                                0)
                            .toDouble();

                    final semCusto = baseUtil <= 0 && baseFim <= 0;

                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F7FB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.black.withOpacity(0.06),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                semCusto
                                    ? Icons.verified_rounded
                                    : Icons.payments_rounded,
                                size: 18,
                                color: semCusto
                                    ? Colors.deepPurple
                                    : Colors.green,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                semCusto ? 'Sem custo' : 'Valores do recurso',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          if (!semCusto) ...[
                            const SizedBox(height: 8),
                            Text(
                              'Dia útil: ${_moeda.format(baseUtil)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Fim de semana/feriado: ${_moeda.format(baseFim)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                          if (r.adicionais.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              '${r.adicionais.length} adicional(is) disponível(is)',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Colors.black.withOpacity(0.70),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            'Cancelamento sem multa até ${r.horasMinimasCancelamentoSemMulta}h antes.',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Colors.black.withOpacity(0.72),
                            ),
                          ),
                          if (r.aplicarMultaPorCancelamentoForaPrazo)
                            Text(
                              'Cancelamento fora do prazo pode gerar multa de ${_moeda.format(r.valorMultaCancelamento ?? 0)}.',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Colors.red,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _cardDataPeriodo() {
    final texto = _textoSelecao();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Data e período',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.date_range_outlined),
              label: Text(texto),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: _salvando ? null : _selecionarDataEPeriodo,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _recursoSelecionado == null
                ? 'Selecione um recurso para liberar o calendário.'
                : (_recursoSelecionado!.diaTodo
                      ? 'Dia inteiro bloqueia o dia todo para reservas.'
                      : 'Somente períodos disponíveis podem ser reservados.'),
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.black.withOpacity(0.55),
              fontWeight: FontWeight.w600,
            ),
          ),
          if (_dataSelecionada != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F7FB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.black.withOpacity(0.06)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_available_rounded,
                    color: Colors.deepPurple,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _textoSelecao(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _cardValoresReserva() {
    final r = _recursoSelecionado;
    if (r == null) return const SizedBox.shrink();

    final valorBase = _valorBaseAtual();
    final valorAdicionais = _valorAdicionaisAtual();
    final valorTotal = _valorTotalAtual();

    final bool semCusto = valorBase <= 0 && valorAdicionais <= 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Valores da reserva',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F7FB),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _dataSelecionada == null
                      ? 'Valor inicial do recurso. Ao selecionar a data, o total será recalculado.'
                      : (_isFeriadoSelecionado || _isFimSemanaSelecionado)
                      ? 'Valor aplicado: fim de semana/feriado'
                      : 'Valor aplicado: dia útil',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Valor base',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(_moeda.format(valorBase)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Opcionais',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(_moeda.format(valorAdicionais)),
                  ],
                ),
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total da reserva',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      semCusto ? 'Sem custo' : _moeda.format(valorTotal),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  semCusto
                      ? 'Total: Sem custo'
                      : 'Total: ${_moeda.format(valorTotal)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          if (r.adicionais.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Opcionais',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ...r.adicionais.map((item) {
              final checked = _adicionaisSelecionadosIds.contains(item.id);

              return CheckboxListTile(
                value: checked,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(item.nome),
                subtitle: Text('+ ${_moeda.format(item.valor)}'),
                onChanged: (value) {
                  setState(() {
                    if (value == true) {
                      _adicionaisSelecionadosIds.add(item.id);
                    } else {
                      _adicionaisSelecionadosIds.remove(item.id);
                    }
                  });
                },
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _cardContratoReserva() {
    final r = _recursoSelecionado!;
    final texto = (r.contratoReservaTexto ?? '').trim();
    final semTexto = texto.isEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.description_outlined, color: Colors.deepPurple),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Termos da reserva',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Leia e aceite os termos antes de concluir a reserva.',
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.black.withOpacity(0.60),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _aceitouContrato
                  ? Colors.green.withOpacity(0.08)
                  : Colors.orange.withOpacity(0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _aceitouContrato
                    ? Colors.green.withOpacity(0.22)
                    : Colors.orange.withOpacity(0.22),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _aceitouContrato
                      ? Icons.verified_rounded
                      : Icons.warning_amber_rounded,
                  color: _aceitouContrato
                      ? Colors.green
                      : Colors.orange.shade800,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _aceitouContrato ? 'Termos aceitos' : 'Aceite pendente',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: _aceitouContrato
                              ? Colors.green.shade700
                              : Colors.orange.shade800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _aceitouContrato
                            ? 'O aceite já foi confirmado para liberar a reserva.'
                            : 'É obrigatório ler e aceitar os termos para liberar a reserva.',
                        style: TextStyle(
                          fontSize: 12.4,
                          color: Colors.black.withOpacity(0.68),
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: semTexto ? null : _abrirModalContratoReserva,
              icon: Icon(
                _aceitouContrato
                    ? Icons.visibility_outlined
                    : Icons.article_outlined,
              ),
              label: Text(
                _aceitouContrato
                    ? 'Ver termos aceitos'
                    : 'Ler e aceitar termos',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          if (semTexto) ...[
            const SizedBox(height: 10),
            Text(
              'Este recurso exige aceite, mas ainda não possui termos cadastrados.',
              style: TextStyle(
                color: Colors.red.shade700,
                fontWeight: FontWeight.w700,
                fontSize: 12.6,
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool get _podeReservar {
    final r = _recursoSelecionado;

    if (_salvando) return false;
    if (r == null) return false;
    if (_condUsuario == null || (_condUsuario ?? '').isEmpty) return false;
    if (_moradorId == null || (_moradorId ?? '').isEmpty) return false;
    if (_dataSelecionada == null) return false;
    if (!r.diaTodo && _periodoSelecionado == null) return false;

    if (r.exigirAceiteContrato && !_aceitouContrato) {
      return false;
    }

    return true;
  }

  Widget _botaoReservar() {
    final recursoExigeContrato =
        _recursoSelecionado?.exigirAceiteContrato == true;
    final bloqueadoPorContrato = recursoExigeContrato && !_aceitouContrato;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bloqueadoPorContrato)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.withOpacity(0.18)),
            ),
            child: Text(
              'Para continuar, leia e aceite os termos da reserva.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.red.shade700,
                fontWeight: FontWeight.w700,
                fontSize: 12.8,
              ),
            ),
          ),
        SizedBox(
          width: double.infinity,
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
            label: Text(_salvando ? 'Reservando...' : 'Reservar'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _podeReservar
                  ? Colors.deepPurple
                  : Colors.grey.shade400,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: _podeReservar ? _confirmarReservar : null,
          ),
        ),
      ],
    );
  }
}
