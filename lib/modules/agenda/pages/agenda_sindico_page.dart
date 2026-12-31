import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/manutencoes/models/manutencao_model.dart';
import 'package:projeto_condomin/modules/manutencoes/services/manutencao_service.dart';
import 'package:projeto_condomin/services/users_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../models/agenda_item_model.dart';
import '../services/agenda_service.dart';
import 'agenda_helpers.dart';

class AgendaSindicoPage extends StatefulWidget {
  const AgendaSindicoPage({super.key});

  @override
  State<AgendaSindicoPage> createState() => _AgendaSindicoPageState();
}

class _AgendaSindicoPageState extends State<AgendaSindicoPage> {
  late DateTime hoje;
  late DateTime mesAtual;
  late DateTime diaSelecionado;

  bool _carregandoUsuario = true;
  bool _calendarioAberto = true;

  String _cond = '';
  Stream<List<AgendaItemModel>>? _agendaStream;
  Stream<List<ManutencaoModel>>? _manutencaoStream;

  @override
  void initState() {
    super.initState();
    hoje = DateTime.now();
    mesAtual = DateTime(hoje.year, hoje.month, 1);
    diaSelecionado = DateTime(hoje.year, hoje.month, hoje.day);
    _iniciarPagina();
  }

  Future<void> _iniciarPagina() async {
    try {
      final usuario = await UserService.buscarUsuarioAtual();
      final cond = (usuario?.cond ?? '').trim();

      if (!mounted) return;

      setState(() {
        _cond = cond;
        _agendaStream = cond.isEmpty
            ? const Stream.empty()
            : AgendaService.streamTarefasAgenda(cond);
        _manutencaoStream = cond.isEmpty
            ? const Stream.empty()
            : ManutencaoService.buscarManutencoes(cond);
        _carregandoUsuario = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregandoUsuario = false;
      });
    }
  }

  void _mesAnterior() {
    final novoMes = DateTime(mesAtual.year, mesAtual.month - 1, 1);
    final ultimoDia = DateTime(novoMes.year, novoMes.month + 1, 0).day;
    final dia = diaSelecionado.day.clamp(1, ultimoDia);

    setState(() {
      mesAtual = novoMes;
      diaSelecionado = DateTime(novoMes.year, novoMes.month, dia);
    });
  }

  void _mesSeguinte() {
    final novoMes = DateTime(mesAtual.year, mesAtual.month + 1, 1);
    final ultimoDia = DateTime(novoMes.year, novoMes.month + 1, 0).day;
    final dia = diaSelecionado.day.clamp(1, ultimoDia);

    setState(() {
      mesAtual = novoMes;
      diaSelecionado = DateTime(novoMes.year, novoMes.month, dia);
    });
  }

  void _irParaHoje() {
    final h = DateTime.now();
    setState(() {
      hoje = h;
      mesAtual = DateTime(h.year, h.month, 1);
      diaSelecionado = DateTime(h.year, h.month, h.day);
      _calendarioAberto = false;
    });
  }

  List<DateTime> _diasGradeMes(DateTime mesBase) {
    final primeiroDia = DateTime(mesBase.year, mesBase.month, 1);
    final ultimoDia = DateTime(mesBase.year, mesBase.month + 1, 0);

    final primeiroWeekday = primeiroDia.weekday % 7; // domingo = 0
    final totalDiasMes = ultimoDia.day;

    final dias = <DateTime>[];

    for (int i = 0; i < primeiroWeekday; i++) {
      dias.add(primeiroDia.subtract(Duration(days: primeiroWeekday - i)));
    }

    for (int i = 1; i <= totalDiasMes; i++) {
      dias.add(DateTime(mesBase.year, mesBase.month, i));
    }

    while (dias.length % 7 != 0) {
      dias.add(dias.last.add(const Duration(days: 1)));
    }

    while (dias.length < 35) {
      dias.add(dias.last.add(const Duration(days: 1)));
    }

    return dias;
  }

  List<AgendaItemModel> _mapPreventivas(List<ManutencaoModel> manutencoes) {
    return manutencoes
        .where(
          (m) =>
              (m.tipo)?.toLowerCase() == 'preventiva' &&
              m.proximoLembreteEm != null,
        )
        .map(
          (m) => AgendaItemModel(
            id: m.id,
            cond: m.cond,
            autorId: null,
            titulo: m.titulo,
            descricao: m.descricao,
            dataHora: m.proximoLembreteEm,
            tipo: 'vistoria',
            cor: 'amarelo',
            concluida: false,
            origem: 'manutencao',
          ),
        )
        .toList();
  }

  Future<void> _abrirModalTarefa({
    AgendaItemModel? item,
    DateTime? clickedDate,
  }) async {
    final resultado = await showModalBottomSheet<_AgendaModalResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AgendaTarefaModal(item: item, clickedDate: clickedDate),
    );

    if (resultado == null) return;

    try {
      if (resultado.excluir && item != null && !item.somenteLeitura) {
        await AgendaService.excluirTarefaAgenda(item.id);
        return;
      }

      if (resultado.salvar != null) {
        final dados = resultado.salvar!;
        final firebaseUser = FirebaseAuth.instance.currentUser;

        if (firebaseUser == null) {
          throw Exception('Usuário não autenticado.');
        }

        if (_cond.isEmpty) {
          throw Exception('Condomínio não encontrado.');
        }

        if (item != null) {
          await AgendaService.atualizarTarefaAgenda(
            tarefaId: item.id,
            titulo: dados.titulo,
            descricao: dados.descricao,
            dataHora: dados.dataHora,
            tipo: dados.tipo,
            cor: dados.cor,
            concluida: dados.concluida,
          );
        } else {
          await AgendaService.criarTarefaAgenda(
            cond: _cond,
            autorId: firebaseUser.uid,
            titulo: dados.titulo,
            descricao: dados.descricao,
            dataHora: dados.dataHora,
            tipo: dados.tipo,
            cor: dados.cor,
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao salvar agenda: $e')));
    }
  }

  Widget _buildDiaCard({
    required DateTime date,
    required DateTime mesBase,
    required List<AgendaItemModel> eventosDia,
  }) {
    final isHoje = isSameDay(date, hoje);
    final isSel = isSameDay(date, diaSelecionado);
    final outroMes = date.month != mesBase.month;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        setState(() {
          diaSelecionado = DateTime(date.year, date.month, date.day);
          if (date.month != mesAtual.month || date.year != mesAtual.year) {
            mesAtual = DateTime(date.year, date.month, 1);
          }
          _calendarioAberto = false;
        });
      },
      onLongPress: outroMes ? null : () => _abrirModalTarefa(clickedDate: date),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: isSel
              ? Colors.white.withOpacity(0.15)
              : Colors.white.withOpacity(0.04),
          border: Border.all(
            color: isSel
                ? Colors.white.withOpacity(0.26)
                : isHoje
                ? Colors.white.withOpacity(0.14)
                : Colors.white.withOpacity(0.07),
          ),
        ),
        child: Opacity(
          opacity: outroMes ? 0.35 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${date.day}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isHoje ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
              const Spacer(),
              if (eventosDia.isNotEmpty)
                Row(
                  children: [
                    ...eventosDia
                        .take(3)
                        .map(
                          (ev) => Container(
                            width: 5,
                            height: 5,
                            margin: const EdgeInsets.only(right: 3),
                            decoration: BoxDecoration(
                              color: corAgenda(ev.cor),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    if (eventosDia.length > 3)
                      Text(
                        '+${eventosDia.length - 3}',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withOpacity(0.72),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDiasSemanaHeader() {
    const dias = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: dias
            .map(
              (d) => Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_carregandoUsuario) {
      return const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      );
    }

    if (_cond.isEmpty) {
      return const Scaffold(
        body: SafeArea(
          child: Center(
            child: Text('Condomínio não encontrado para o usuário.'),
          ),
        ),
      );
    }

    return StreamBuilder<List<AgendaItemModel>>(
      stream: _agendaStream,
      builder: (context, agendaSnap) {
        final tarefas = agendaSnap.data ?? [];

        return StreamBuilder<List<ManutencaoModel>>(
          stream: _manutencaoStream,
          builder: (context, manutSnap) {
            final manutencoes = manutSnap.data ?? [];
            final preventivas = _mapPreventivas(manutencoes);

            final eventos = [...tarefas, ...preventivas]
              ..sort((a, b) {
                final da = a.dataHora ?? DateTime(2000);
                final db = b.dataHora ?? DateTime(2000);
                return da.compareTo(db);
              });

            final mapaPorDia = <String, List<AgendaItemModel>>{};
            for (final ev in eventos) {
              final d = ev.dataHora;
              if (d == null) continue;
              final key = DateFormat('yyyy-MM-dd').format(d);
              mapaPorDia.putIfAbsent(key, () => []).add(ev);
            }

            final keySelecionado = DateFormat(
              'yyyy-MM-dd',
            ).format(diaSelecionado);

            final eventosDoDia = [...(mapaPorDia[keySelecionado] ?? [])]
              ..sort(
                (a, b) => (a.dataHora ?? DateTime(2000)).compareTo(
                  b.dataHora ?? DateTime(2000),
                ),
              );

            final diasMes = _diasGradeMes(mesAtual);

            return Scaffold(
              appBar: AppBarPadrao(titleWidget: const Text('Agenda')),
              floatingActionButton: FloatingActionButton(
                onPressed: () => _abrirModalTarefa(clickedDate: diaSelecionado),
                child: const Icon(Icons.add),
              ),
              body: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: Colors.white.withOpacity(0.05),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: _mesAnterior,
                              icon: const Icon(Icons.chevron_left),
                            ),
                            Expanded(
                              child: Center(
                                child: Text(
                                  toBeginningOfSentenceCase(
                                        DateFormat(
                                          'MMMM yyyy',
                                          'pt_BR',
                                        ).format(mesAtual),
                                      ) ??
                                      '',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: _mesSeguinte,
                              icon: const Icon(Icons.chevron_right),
                            ),
                          ],
                        ),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Row(
                        children: [
                          Text(
                            toBeginningOfSentenceCase(
                                  DateFormat('MMMM', 'pt_BR').format(mesAtual),
                                ) ??
                                '',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withOpacity(0.82),
                            ),
                          ),
                          const Spacer(),
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: _irParaHoje,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: Colors.white.withOpacity(0.06),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.08),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.today, size: 16),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'Hoje',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: Colors.white.withOpacity(0.05),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.08),
                          ),
                        ),
                        child: Column(
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                setState(() {
                                  _calendarioAberto = !_calendarioAberto;
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    AnimatedRotation(
                                      turns: _calendarioAberto ? 0.5 : 0,
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      child: const Icon(
                                        Icons.keyboard_arrow_down,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Calendário do mês',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      DateFormat(
                                        'dd/MM',
                                      ).format(diaSelecionado),
                                      style: TextStyle(fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            AnimatedCrossFade(
                              duration: const Duration(milliseconds: 180),
                              firstChild: const SizedBox.shrink(),
                              secondChild: Column(
                                children: [
                                  _buildDiasSemanaHeader(),
                                  const SizedBox(height: 6),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      0,
                                      12,
                                      12,
                                    ),
                                    child: GridView.builder(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      itemCount: diasMes.length,
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: 7,
                                            mainAxisExtent: 52,
                                            crossAxisSpacing: 6,
                                            mainAxisSpacing: 6,
                                          ),
                                      itemBuilder: (_, index) {
                                        final date = diasMes[index];
                                        final key = DateFormat(
                                          'yyyy-MM-dd',
                                        ).format(date);
                                        final eventosDia =
                                            mapaPorDia[key] ?? [];

                                        return _buildDiaCard(
                                          date: date,
                                          mesBase: mesAtual,
                                          eventosDia: eventosDia,
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              crossFadeState: _calendarioAberto
                                  ? CrossFadeState.showSecond
                                  : CrossFadeState.showFirst,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: Colors.white.withOpacity(0.05),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.07),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              toBeginningOfSentenceCase(
                                    DateFormat(
                                      "EEEE, dd 'de' MMMM",
                                      'pt_BR',
                                    ).format(diaSelecionado),
                                  ) ??
                                  '',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${eventosDoDia.length} evento(s) neste dia',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withOpacity(0.62),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Expanded(
                              child: eventosDoDia.isEmpty
                                  ? Center(
                                      child: TextButton(
                                        onPressed: () => _abrirModalTarefa(
                                          clickedDate: diaSelecionado,
                                        ),
                                        child: const Text(
                                          'Nenhum evento neste dia. Criar?',
                                        ),
                                      ),
                                    )
                                  : ListView.separated(
                                      itemCount: eventosDoDia.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 10),
                                      itemBuilder: (_, i) {
                                        final ev = eventosDoDia[i];
                                        final cor = corAgenda(ev.cor);

                                        return Container(
                                          padding: const EdgeInsets.all(14),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            color: cor.withOpacity(.12),
                                            border: Border.all(
                                              color: cor.withOpacity(.25),
                                            ),
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Container(
                                                width: 4,
                                                height: 48,
                                                decoration: BoxDecoration(
                                                  color: cor,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Icon(
                                                          iconeTipoAgenda(
                                                            ev.tipo,
                                                          ),
                                                          size: 16,
                                                          color: cor,
                                                        ),
                                                        const SizedBox(
                                                          width: 6,
                                                        ),
                                                        Expanded(
                                                          child: Text(
                                                            ev.titulo,
                                                            style: TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              fontSize: 14,
                                                              decoration:
                                                                  ev.concluida
                                                                  ? TextDecoration
                                                                        .lineThrough
                                                                  : null,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 6),
                                                    Text(
                                                      ev.dataHora != null
                                                          ? DateFormat(
                                                              'HH:mm',
                                                              'pt_BR',
                                                            ).format(
                                                              ev.dataHora!,
                                                            )
                                                          : '',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                    if (ev
                                                        .descricao
                                                        .isNotEmpty) ...[
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        ev.descricao,
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                              if (ev.concluida)
                                                const Icon(
                                                  Icons.check_circle,
                                                  color: Color(0xFF22C55E),
                                                  size: 18,
                                                ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _AgendaFormData {
  final String titulo;
  final String descricao;
  final DateTime dataHora;
  final String tipo;
  final String cor;
  final bool concluida;

  _AgendaFormData({
    required this.titulo,
    required this.descricao,
    required this.dataHora,
    required this.tipo,
    required this.cor,
    required this.concluida,
  });
}

class _AgendaModalResult {
  final _AgendaFormData? salvar;
  final bool excluir;

  _AgendaModalResult({this.salvar, this.excluir = false});
}

class _AgendaTarefaModal extends StatefulWidget {
  final AgendaItemModel? item;
  final DateTime? clickedDate;

  const _AgendaTarefaModal({required this.item, required this.clickedDate});

  @override
  State<_AgendaTarefaModal> createState() => _AgendaTarefaModalState();
}

class _AgendaTarefaModalState extends State<_AgendaTarefaModal> {
  late TextEditingController tituloController;
  late TextEditingController descricaoController;
  late DateTime dataHora;
  late String tipo;
  late String cor;
  late bool concluida;

  @override
  void initState() {
    super.initState();
    final base = widget.item?.dataHora ?? widget.clickedDate ?? DateTime.now();

    tituloController = TextEditingController(text: widget.item?.titulo ?? '');
    descricaoController = TextEditingController(
      text: widget.item?.descricao ?? '',
    );
    dataHora = base;
    tipo = widget.item?.tipo ?? 'tarefa';
    cor = widget.item?.cor ?? 'azul';
    concluida = widget.item?.concluida ?? false;
  }

  @override
  void dispose() {
    tituloController.dispose();
    descricaoController.dispose();
    super.dispose();
  }

  Future<void> _selecionarData() async {
    final d = await showDatePicker(
      context: context,
      initialDate: dataHora,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('pt', 'BR'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: const Color(0xFF7E57C2),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );
    if (d == null) return;

    setState(() {
      dataHora = DateTime(
        d.year,
        d.month,
        d.day,
        dataHora.hour,
        dataHora.minute,
      );
    });
  }

  Future<void> _selecionarHora() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(dataHora),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: const Color(0xFF7E57C2),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );
    if (t == null) return;

    setState(() {
      dataHora = DateTime(
        dataHora.year,
        dataHora.month,
        dataHora.day,
        t.hour,
        t.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.item != null;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 12,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: SingleChildScrollView(
              child: DefaultTextStyle(
                style: const TextStyle(color: Colors.black87),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isEdit ? 'Editar evento' : 'Novo evento',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: Colors.black87),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: tituloController,
                      style: const TextStyle(color: Colors.black87),
                      decoration: InputDecoration(
                        labelText: 'Título *',
                        labelStyle: const TextStyle(color: Colors.black54),
                        filled: true,
                        fillColor: const Color(0xFFF5F3FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descricaoController,
                      style: const TextStyle(color: Colors.black87),
                      decoration: InputDecoration(
                        labelText: 'Descrição',
                        labelStyle: const TextStyle(color: Colors.black54),
                        filled: true,
                        fillColor: const Color(0xFFF5F3FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      minLines: 2,
                      maxLines: 4,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _selecionarData,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.black87,
                              side: BorderSide(
                                color: Colors.black.withOpacity(0.10),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: Text(
                              DateFormat(
                                'dd/MM/yyyy',
                                'pt_BR',
                              ).format(dataHora),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _selecionarHora,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.black87,
                              side: BorderSide(
                                color: Colors.black.withOpacity(0.10),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: Text(
                              DateFormat('HH:mm', 'pt_BR').format(dataHora),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: tipo,
                      dropdownColor: Colors.white,
                      style: const TextStyle(color: Colors.black87),
                      items: const [
                        DropdownMenuItem(
                          value: 'tarefa',
                          child: Text('Tarefa'),
                        ),
                        DropdownMenuItem(
                          value: 'reuniao',
                          child: Text('Reunião'),
                        ),
                        DropdownMenuItem(
                          value: 'vistoria',
                          child: Text('Vistoria'),
                        ),
                        DropdownMenuItem(value: 'outro', child: Text('Outro')),
                      ],
                      onChanged: (v) => setState(() => tipo = v ?? 'tarefa'),
                      decoration: InputDecoration(
                        labelText: 'Tipo',
                        labelStyle: const TextStyle(color: Colors.black54),
                        filled: true,
                        fillColor: const Color(0xFFF5F3FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Cor',
                        style: TextStyle(
                          color: Colors.black.withOpacity(0.7),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ['azul', 'verde', 'amarelo', 'vermelho', 'roxo']
                          .map(
                            (c) => GestureDetector(
                              onTap: () => setState(() => cor = c),
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: corAgenda(c),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: cor == c
                                        ? Colors.black87
                                        : Colors.transparent,
                                    width: 3,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    if (isEdit) ...[
                      const SizedBox(height: 12),
                      SwitchListTile(
                        value: concluida,
                        onChanged: (v) => setState(() => concluida = v),
                        title: const Text(
                          'Marcar como concluída',
                          style: TextStyle(color: Colors.black87),
                        ),
                        activeThumbColor: const Color(0xFF7E57C2),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (isEdit) ...[
                          OutlinedButton.icon(
                            onPressed: () => Navigator.pop(
                              context,
                              _AgendaModalResult(excluir: true),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                              side: BorderSide(
                                color: Colors.red.withOpacity(0.25),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Excluir'),
                          ),
                          const Spacer(),
                        ],
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancelar'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            if (tituloController.text.trim().isEmpty) return;

                            Navigator.pop(
                              context,
                              _AgendaModalResult(
                                salvar: _AgendaFormData(
                                  titulo: tituloController.text.trim(),
                                  descricao: descricaoController.text.trim(),
                                  dataHora: dataHora,
                                  tipo: tipo,
                                  cor: cor,
                                  concluida: concluida,
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF7E57C2),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                          ),
                          child: Text(isEdit ? 'Salvar' : 'Criar'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
