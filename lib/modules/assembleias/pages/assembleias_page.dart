import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/assembleias/pages/detalhes_assembleia_page.dart';
import 'package:projeto_condomin/modules/assembleias/pages/nova_assembleia_page.dart';
import 'package:projeto_condomin/modules/assembleias/widget/dialog_calendario_assembleias.dart';
import 'package:projeto_condomin/modules/assembleias/widget/dialog_periodo_assembleia.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class AssembleiasPage extends StatefulWidget {
  const AssembleiasPage({super.key});

  @override
  State<AssembleiasPage> createState() => _AssembleiasPageState();
}

class _AssembleiasPageState extends State<AssembleiasPage> {
  static const roxo = Colors.deepPurple;

  final TextEditingController _buscaCtrl = TextEditingController();
  final ValueNotifier<String> _buscaNotifier = ValueNotifier('');
  final ValueNotifier<String> _statusNotifier = ValueNotifier('Agendada');
  final ValueNotifier<String> _tipoNotifier = ValueNotifier('Todas');

  bool _isSindico = false;
  String _cond = '';

  @override
  void initState() {
    super.initState();
    _carregarRoleECond();
  }

  @override
  void dispose() {
    _buscaCtrl.dispose();
    _buscaNotifier.dispose();
    _statusNotifier.dispose();
    _tipoNotifier.dispose();
    super.dispose();
  }

  Future<void> _carregarRoleECond() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    if (!mounted) return;

    final data = doc.data() ?? {};
    final role = (data['role'] ?? '').toString().trim().toLowerCase();
    final cond = (data['cond'] ?? '').toString().trim();

    setState(() {
      _isSindico = role == 'sindico';
      _cond = cond;
    });
  }

  Stream<QuerySnapshot> _assembleiasStream() async* {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final cond = (userDoc.data()?['cond'] ?? '').toString().trim();
    if (cond.isEmpty) return;

    yield* FirebaseFirestore.instance
        .collection('assembleias')
        .where('cond', isEqualTo: cond)
        .orderBy('dataAssembleia', descending: false)
        .snapshots();
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _applyPeriodo(DateTime dia, String periodo) {
    if (periodo == 'manha') {
      return DateTime(dia.year, dia.month, dia.day, 8, 0);
    }
    return DateTime(dia.year, dia.month, dia.day, 13, 0);
  }

  DateTime _startOfMonth(DateTime d) => DateTime(d.year, d.month, 1);
  DateTime _endOfMonthExclusive(DateTime d) => DateTime(d.year, d.month + 1, 1);

  Future<Map<DateTime, Set<String>>> _carregarPeriodosDoMes(
    DateTime mes,
    String cond,
  ) async {
    final start = _startOfMonth(mes);
    final end = _endOfMonthExclusive(mes);

    final snap = await FirebaseFirestore.instance
        .collection('assembleias')
        .where('cond', isEqualTo: cond)
        .where('ocupandoAgenda', isEqualTo: true)
        .where('dataDia', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('dataDia', isLessThan: Timestamp.fromDate(end))
        .get();

    final map = <DateTime, Set<String>>{};

    for (final d in snap.docs) {
      final m = d.data();

      final tsDia = m['dataDia'];
      if (tsDia is! Timestamp) continue;

      final dia = _dateOnly(tsDia.toDate());

      final p = (m['periodo'] ?? '').toString().toLowerCase().trim();
      final periodo = (p == 'manha' || p == 'tarde')
          ? p
          : (() {
              final ts = m['dataAssembleia'];
              if (ts is Timestamp) {
                final dt = ts.toDate();
                return dt.hour < 12 ? 'manha' : 'tarde';
              }
              return '';
            })();

      if (periodo.isEmpty) continue;

      map.putIfAbsent(dia, () => <String>{});
      map[dia]!.add(periodo);
    }

    return map;
  }

  Future<Set<String>> _periodosOcupadosNoDia({
    required DateTime dia,
    required String cond,
    String? excludeId,
  }) async {
    final snap = await FirebaseFirestore.instance
        .collection('assembleias')
        .where('cond', isEqualTo: cond)
        .where('ocupandoAgenda', isEqualTo: true)
        .where('dataDia', isEqualTo: Timestamp.fromDate(_dateOnly(dia)))
        .get();

    final set = <String>{};

    for (final d in snap.docs) {
      if (excludeId != null && d.id == excludeId) continue;

      final m = d.data();

      final p = (m['periodo'] ?? '').toString().toLowerCase().trim();
      if (p == 'manha' || p == 'tarde') {
        set.add(p);
        continue;
      }

      final ts = m['dataAssembleia'];
      if (ts is Timestamp) {
        final dt = ts.toDate();
        set.add(dt.hour < 12 ? 'manha' : 'tarde');
      }
    }

    return set;
  }

  List<QueryDocumentSnapshot> _filtrarDocs({
    required List<QueryDocumentSnapshot> docs,
    required String busca,
    required String filtroSelecionado,
    required String tipoSelecionado,
  }) {
    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;

      final status = (data['status'] ?? '').toString().toLowerCase();
      final tipoRaw = (data['tipo'] ?? '').toString().toLowerCase().trim();
      final tipoFormatado = _formatTipo(tipoRaw).toLowerCase();
      final titulo = (data['titulo'] ?? '').toString().toLowerCase();
      final descricao = (data['descricao'] ?? '').toString().toLowerCase();
      final local = (data['local'] ?? '').toString().toLowerCase();

      final q = busca.trim().toLowerCase();

      final matchBusca =
          q.isEmpty ||
          tipoFormatado.contains(q) ||
          titulo.contains(q) ||
          descricao.contains(q) ||
          local.contains(q) ||
          _formatStatus(status).toLowerCase().contains(q);

      final matchStatus =
          filtroSelecionado == 'Todas' ||
          (filtroSelecionado == 'Agendada' && status == 'agendada') ||
          (filtroSelecionado == 'Andamento' && status == 'andamento') ||
          (filtroSelecionado == 'Encerrada' && status == 'encerrada') ||
          (filtroSelecionado == 'Cancelada' && status == 'cancelada');

      final matchTipo =
          tipoSelecionado == 'Todas' ||
          (tipoSelecionado == 'Ordinária' && tipoRaw == 'ordinaria') ||
          (tipoSelecionado == 'Extraordinária' && tipoRaw == 'extraordinaria');

      return matchBusca && matchStatus && matchTipo;
    }).toList();
  }

  Widget _buildFiltroComTitulo({
    required String titulo,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        child,
      ],
    );
  }

  Widget _buildDropdownSelected({required String label}) {
    return Center(
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _statusDropdown(String filtroSelecionado) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: filtroSelecionado,
          dropdownColor: const Color(0xFF8E58C7),
          borderRadius: BorderRadius.circular(16),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white,
            size: 20,
          ),
          isExpanded: true,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          items: const [
            DropdownMenuItem(value: 'Todas', child: Text('Todas')),
            DropdownMenuItem(value: 'Agendada', child: Text('Agendada')),
            DropdownMenuItem(value: 'Andamento', child: Text('Andamento')),
            DropdownMenuItem(value: 'Encerrada', child: Text('Encerrada')),
            DropdownMenuItem(value: 'Cancelada', child: Text('Cancelada')),
          ],
          onChanged: (value) {
            if (value != null) _statusNotifier.value = value;
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Todas'),
              _buildDropdownSelected(label: 'Agendada'),
              _buildDropdownSelected(label: 'Andamento'),
              _buildDropdownSelected(label: 'Encerrada'),
              _buildDropdownSelected(label: 'Cancelada'),
            ];
          },
        ),
      ),
    );
  }

  Widget _tipoDropdown(String tipoSelecionado) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: tipoSelecionado,
          dropdownColor: const Color(0xFF8E58C7),
          borderRadius: BorderRadius.circular(16),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white,
            size: 20,
          ),
          isExpanded: true,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          items: const [
            DropdownMenuItem(value: 'Todas', child: Text('Todas')),
            DropdownMenuItem(value: 'Ordinária', child: Text('Ordinária')),
            DropdownMenuItem(
              value: 'Extraordinária',
              child: Text('Extraordinária'),
            ),
          ],
          onChanged: (value) {
            if (value != null) _tipoNotifier.value = value;
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Todas'),
              _buildDropdownSelected(label: 'Ordinária'),
              _buildDropdownSelected(label: 'Extraordinária'),
            ];
          },
        ),
      ),
    );
  }

  Widget _header({
    required int total,
    required String filtroSelecionado,
    required String tipoSelecionado,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF6A5AE0), Color(0xFFA452BA)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6A5AE0).withOpacity(0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.groups_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Assembleias',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  Text(
                    '$total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              if (_isSindico)
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NovaAssembleiaPage(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.deepPurple,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _buscaCtrl,
            decoration: InputDecoration(
              hintText: 'Buscar assembleia, descrição ou local...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _buscaCtrl,
                builder: (_, value, __) {
                  if (value.text.trim().isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _buscaCtrl.clear();
                      _buscaNotifier.value = '';
                      FocusScope.of(context).unfocus();
                    },
                  );
                },
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (v) => _buscaNotifier.value = v,
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildFiltroComTitulo(
                  titulo: 'Status',
                  child: _statusDropdown(filtroSelecionado),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFiltroComTitulo(
                  titulo: 'Tipo',
                  child: _tipoDropdown(tipoSelecionado),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmarExcluir(String assembleiaId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir assembleia?'),
        content: const Text('Essa ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('assembleias')
          .doc(assembleiaId)
          .delete();

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Assembleia excluída.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao excluir: $e')));
    }
  }

  Future<void> _abrirEditarBottomSheet({
    required String assembleiaId,
    required Map<String, dynamic> data,
    required String cond,
  }) async {
    String tipo = (data['tipo'] ?? 'ordinaria').toString();

    DateTime? dataAssembleia;
    final ts = data['dataAssembleia'];
    if (ts is Timestamp) dataAssembleia = ts.toDate();

    final descCtrl = TextEditingController(
      text: (data['descricao'] ?? '').toString(),
    );
    final localCtrl = TextEditingController(
      text: (data['local'] ?? '').toString(),
    );

    bool salvando = false;

    String? periodoSelecionado;
    final p = (data['periodo'] ?? '').toString().toLowerCase().trim();
    if (p == 'manha' || p == 'tarde') {
      periodoSelecionado = p;
    } else if (dataAssembleia != null) {
      periodoSelecionado = (dataAssembleia.hour < 12) ? 'manha' : 'tarde';
    }

    String labelDataPeriodo() {
      if (dataAssembleia == null || periodoSelecionado == null) {
        return 'Selecionar data e período';
      }
      final dia = DateFormat('dd/MM/yyyy').format(dataAssembleia!);
      final per = periodoSelecionado == 'manha' ? 'Manhã' : 'Tarde';
      return '$dia • $per';
    }

    Future<void> selecionarDataEPeriodo(StateSetter setModal) async {
      final base = dataAssembleia ?? DateTime.now();

      final dia = await DialogCalendarioAssembleias.abrir(
        context,
        carregarPeriodosDoMes: (mes) => _carregarPeriodosDoMes(mes, cond),
        initialFocusedDay: base,
      );
      if (dia == null) return;

      final ocupados = await _periodosOcupadosNoDia(
        dia: _dateOnly(dia),
        cond: cond,
        excludeId: assembleiaId,
      );

      final periodo = await DialogPeriodoAssembleia.abrir(
        context,
        periodosOcupados: ocupados,
      );
      if (periodo == null) return;

      setModal(() {
        periodoSelecionado = periodo;
        final d = _dateOnly(dia);
        dataAssembleia = _applyPeriodo(d, periodo);
      });
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return SafeArea(
          child: DraggableScrollableSheet(
            initialChildSize: 0.78,
            minChildSize: 0.55,
            maxChildSize: 0.92,
            builder: (context, scrollCtrl) {
              return StatefulBuilder(
                builder: (context, setModal) {
                  return Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(22),
                      ),
                    ),
                    child: SingleChildScrollView(
                      controller: scrollCtrl,
                      padding: EdgeInsets.fromLTRB(
                        16,
                        10,
                        16,
                        16 + MediaQuery.of(context).viewInsets.bottom,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 44,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: roxo.withOpacity(0.10),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: roxo.withOpacity(0.18),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.edit_rounded,
                                  color: roxo,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'Editar assembleia',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Fechar',
                                onPressed: salvando
                                    ? null
                                    : () => Navigator.pop(context),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue:
                                (tipo == 'ordinaria' ||
                                    tipo == 'extraordinaria')
                                ? tipo
                                : 'ordinaria',
                            decoration: InputDecoration(
                              labelText: 'Tipo',
                              prefixIcon: const Icon(Icons.category_rounded),
                              filled: true,
                              fillColor: const Color(0xFFF6F7FB),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: Colors.black.withOpacity(0.06),
                                ),
                              ),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'ordinaria',
                                child: Text('Ordinária'),
                              ),
                              DropdownMenuItem(
                                value: 'extraordinaria',
                                child: Text('Extraordinária'),
                              ),
                            ],
                            onChanged: salvando
                                ? null
                                : (v) =>
                                      setModal(() => tipo = v ?? 'ordinaria'),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: localCtrl,
                            enabled: !salvando,
                            decoration: InputDecoration(
                              labelText: 'Local',
                              prefixIcon: const Icon(
                                Icons.location_on_outlined,
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF6F7FB),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: Colors.black.withOpacity(0.06),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: roxo,
                                  width: 1.4,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: descCtrl,
                            enabled: !salvando,
                            maxLines: 3,
                            decoration: InputDecoration(
                              labelText: 'Descrição (opcional)',
                              prefixIcon: const Icon(
                                Icons.description_outlined,
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF6F7FB),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: Colors.black.withOpacity(0.06),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                  color: roxo,
                                  width: 1.4,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: salvando
                                  ? null
                                  : () => selecionarDataEPeriodo(setModal),
                              icon: const Icon(Icons.event_rounded),
                              label: Text(labelDataPeriodo()),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: roxo,
                                side: BorderSide(color: roxo.withOpacity(0.25)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: salvando
                                  ? null
                                  : () async {
                                      setModal(() => salvando = true);
                                      try {
                                        final diaOnly = (dataAssembleia == null)
                                            ? null
                                            : DateTime(
                                                dataAssembleia!.year,
                                                dataAssembleia!.month,
                                                dataAssembleia!.day,
                                              );

                                        await FirebaseFirestore.instance
                                            .collection('assembleias')
                                            .doc(assembleiaId)
                                            .set({
                                              'descricao': descCtrl.text.trim(),
                                              'local': localCtrl.text.trim(),
                                              'tipo': tipo,
                                              if (dataAssembleia != null)
                                                'dataAssembleia':
                                                    Timestamp.fromDate(
                                                      dataAssembleia!,
                                                    ),
                                              if (periodoSelecionado != null)
                                                'periodo': periodoSelecionado,
                                              if (diaOnly != null)
                                                'dataDia': Timestamp.fromDate(
                                                  diaOnly,
                                                ),
                                            }, SetOptions(merge: true));

                                        if (!context.mounted) return;
                                        Navigator.pop(context);

                                        if (!mounted) return;
                                        ScaffoldMessenger.of(
                                          this.context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Assembleia atualizada!',
                                            ),
                                          ),
                                        );
                                      } catch (e) {
                                        setModal(() => salvando = false);
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(
                                          this.context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text('Erro ao salvar: $e'),
                                          ),
                                        );
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: roxo,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: salvando
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 3,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.save_rounded),
                              label: const Text(
                                'Salvar alterações',
                                style: TextStyle(fontWeight: FontWeight.w900),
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
          ),
        );
      },
    );

    descCtrl.dispose();
    localCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: const AppBarPadrao(
        titulo: 'Assembleias',
        titleWidget: Text('Assembleias'),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: _assembleiasStream(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final docs = snapshot.data?.docs ?? [];

            return ValueListenableBuilder<String>(
              valueListenable: _buscaNotifier,
              builder: (_, busca, __) {
                return ValueListenableBuilder<String>(
                  valueListenable: _statusNotifier,
                  builder: (_, filtroSelecionado, __) {
                    return ValueListenableBuilder<String>(
                      valueListenable: _tipoNotifier,
                      builder: (_, tipoSelecionado, __) {
                        final assembleias = _filtrarDocs(
                          docs: docs,
                          busca: busca,
                          filtroSelecionado: filtroSelecionado,
                          tipoSelecionado: tipoSelecionado,
                        );

                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                          child: Column(
                            children: [
                              _header(
                                total: assembleias.length,
                                filtroSelecionado: filtroSelecionado,
                                tipoSelecionado: tipoSelecionado,
                              ),
                              Expanded(
                                child: assembleias.isEmpty
                                    ? _AssembleiaEmptyState(busca: busca)
                                    : AppAnimations.animatedList(
                                        padding: EdgeInsets.zero,
                                        itemCount: assembleias.length,
                                        beginOffset: const Offset(0, 0.06),
                                        itemBuilder: (context, index) {
                                          final doc = assembleias[index];
                                          final data =
                                              doc.data()
                                                  as Map<String, dynamic>;

                                          final Timestamp? dataTs =
                                              data['dataAssembleia'];
                                          final dataFormatada = dataTs != null
                                              ? DateFormat(
                                                  'dd/MM/yyyy • HH:mm',
                                                ).format(dataTs.toDate())
                                              : 'Data não informada';

                                          final status = (data['status'] ?? '')
                                              .toString();
                                          final statusColor = _statusColor(
                                            status,
                                          );

                                          return _AssembleiaCard(
                                            titulo: (data['titulo'] ?? '')
                                                .toString(),
                                            tipo: _formatTipo(
                                              (data['tipo'] ?? '').toString(),
                                            ),
                                            local: (data['local'] ?? '')
                                                .toString(),
                                            descricao: (data['descricao'] ?? '')
                                                .toString(),
                                            dataFormatada: dataFormatada,
                                            statusLabel: _formatStatus(status),
                                            statusColor: statusColor,
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      DetalhesAssembleiaPage(
                                                        assembleiaId: doc.id,
                                                      ),
                                                ),
                                              );
                                            },
                                            showMenu: _isSindico,
                                            onEditar: (_cond.trim().isEmpty)
                                                ? null
                                                : () => _abrirEditarBottomSheet(
                                                    assembleiaId: doc.id,
                                                    data: data,
                                                    cond: _cond,
                                                  ),
                                            onExcluir: () =>
                                                _confirmarExcluir(doc.id),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Color _statusColor(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'agendada':
        return roxo;
      case 'andamento':
        return Colors.orange;
      case 'encerrada':
        return Colors.green;
      case 'cancelada':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatTipo(String? tipo) {
    switch ((tipo ?? '').toLowerCase()) {
      case 'ordinaria':
        return 'Assembleia Ordinária';
      case 'extraordinaria':
        return 'Assembleia Extraordinária';
      default:
        return 'Assembleia';
    }
  }

  String _formatStatus(String? status) {
    switch ((status ?? '').toLowerCase()) {
      case 'agendada':
        return 'Agendada';
      case 'andamento':
        return 'Em andamento';
      case 'encerrada':
        return 'Encerrada';
      case 'cancelada':
        return 'Cancelada';
      default:
        return 'Indefinido';
    }
  }
}

class _AssembleiaEmptyState extends StatelessWidget {
  final String busca;

  const _AssembleiaEmptyState({required this.busca});

  @override
  Widget build(BuildContext context) {
    final texto = busca.trim().isEmpty
        ? 'Nenhuma assembleia encontrada.'
        : 'Nada encontrado para "${busca.trim()}".';

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F7FB),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: Colors.deepPurple.withOpacity(0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.groups_outlined,
                size: 34,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Nenhuma assembleia por aqui',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.black.withOpacity(0.55),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssembleiaCard extends StatelessWidget {
  final String titulo;
  final String tipo;
  final String local;
  final String descricao;
  final String dataFormatada;
  final String statusLabel;
  final Color statusColor;
  final VoidCallback onTap;
  final bool showMenu;
  final VoidCallback? onEditar;
  final VoidCallback? onExcluir;

  const _AssembleiaCard({
    required this.titulo,
    required this.tipo,
    required this.local,
    required this.descricao,
    required this.dataFormatada,
    required this.statusLabel,
    required this.statusColor,
    required this.onTap,
    required this.showMenu,
    this.onEditar,
    this.onExcluir,
  });

  @override
  Widget build(BuildContext context) {
    final hasLocal = local.trim().isNotEmpty;
    final tituloExibido = titulo.trim().isEmpty ? tipo : titulo.trim();

    final statusLower = statusLabel.trim().toLowerCase();
    final podeEditar =
        statusLower == 'agendada' || statusLower == 'em andamento';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withOpacity(0.05)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: statusColor.withOpacity(0.18)),
                    ),
                    child: Icon(Icons.groups_rounded, color: statusColor),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tituloExibido,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tipo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.black.withOpacity(0.55),
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (showMenu) ...[
                    const SizedBox(width: 2),
                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_vert,
                        color: Colors.black.withOpacity(0.55),
                      ),
                      onSelected: (v) {
                        if (v == 'editar') onEditar?.call();
                        if (v == 'excluir') onExcluir?.call();
                      },
                      itemBuilder: (context) => [
                        if (podeEditar && onEditar != null)
                          const PopupMenuItem(
                            value: 'editar',
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined, size: 18),
                                SizedBox(width: 10),
                                Text('Editar assembleia'),
                              ],
                            ),
                          ),
                        if (onExcluir != null)
                          const PopupMenuItem(
                            value: 'excluir',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: Colors.red,
                                ),
                                SizedBox(width: 10),
                                Text('Excluir assembleia'),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Text(
                descricao.trim().isEmpty ? 'Sem descrição.' : descricao.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.black87, height: 1.3),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.place_outlined,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      hasLocal ? local.trim() : 'Local não informado',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      dataFormatada,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.black.withOpacity(0.35),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Ver detalhes',
                    style: TextStyle(
                      color: Colors.black.withOpacity(0.55),
                      fontWeight: FontWeight.w600,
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
}
