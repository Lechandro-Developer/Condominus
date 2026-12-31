import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/models/users_model.dart';
import 'package:projeto_condomin/modules/correspondencias/models/correspondencia_model.dart';
import 'package:projeto_condomin/modules/correspondencias/pages/criar_correspondencia_page.dart';
import 'package:projeto_condomin/modules/correspondencias/services/correspondencia_service.dart';
import 'package:projeto_condomin/services/users_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import 'detalhes_correspondencia_page.dart';

class CorrespondenciasMoradorPage extends StatefulWidget {
  final String userId;
  final String cond;

  const CorrespondenciasMoradorPage({
    super.key,
    required this.userId,
    required this.cond,
  });

  @override
  State<CorrespondenciasMoradorPage> createState() =>
      _CorrespondenciasMoradorPageState();
}

class _CorrespondenciasMoradorPageState
    extends State<CorrespondenciasMoradorPage> {
  final _service = CorrespondenciasService();

  UsersModel? morador;
  UsersModel? usuarioLogado;

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  String textoPesquisa = '';
  String filtroStatus = 'Todas';

  static const int _pageSize = 30;

  final List<CorrespondenciaModel> _items = [];
  DocumentSnapshot<Map<String, dynamic>>? _lastDoc;

  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = true;

  final _df = DateFormat('dd/MM/yyyy • HH:mm');
  final _dfDia = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _carregarMorador();
    _carregarUsuario();

    _scrollCtrl.addListener(() {
      if (_scrollCtrl.position.pixels >=
              _scrollCtrl.position.maxScrollExtent - 220 &&
          !_loadingMore &&
          !_loading &&
          _hasMore) {
        _carregarMais();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _carregarMorador() async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.userId)
        .get();

    if (!mounted) return;

    if (doc.exists) {
      setState(() => morador = UsersModel.fromFirestore(doc));
    }
  }

  Future<void> _carregarUsuario() async {
    final user = await UserService.buscarUsuarioAtual();
    if (!mounted) return;

    setState(() => usuarioLogado = user);
    await _resetECarregar();
  }

  String? _statusQuery() {
    switch (filtroStatus) {
      case 'Pendente':
        return 'pendente';
      case 'Entregue':
        return 'entregue';
      default:
        return null;
    }
  }

  Future<void> _resetECarregar() async {
    setState(() {
      _items.clear();
      _lastDoc = null;
      _hasMore = true;
      _loading = true;
    });

    try {
      final snap = await _service.buscarPagina(
        cond: widget.cond,
        moradorId: widget.userId,
        status: _statusQuery(),
        limit: _pageSize,
        startAfter: null,
      );

      final docs = snap.docs;
      final novos = docs
          .map((d) => CorrespondenciaModel.fromFirestore(d))
          .toList();

      if (!mounted) return;

      setState(() {
        _items.addAll(novos);
        _lastDoc = docs.isNotEmpty ? docs.last : null;
        _hasMore = docs.length == _pageSize;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao carregar: $e')));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _carregarMais() async {
    if (!_hasMore || _lastDoc == null) return;

    setState(() => _loadingMore = true);

    try {
      final snap = await _service.buscarPagina(
        cond: widget.cond,
        moradorId: widget.userId,
        status: _statusQuery(),
        limit: _pageSize,
        startAfter: _lastDoc,
      );

      final docs = snap.docs;
      final novos = docs
          .map((d) => CorrespondenciaModel.fromFirestore(d))
          .toList();

      if (!mounted) return;

      setState(() {
        _items.addAll(novos);
        _lastDoc = docs.isNotEmpty ? docs.last : _lastDoc;
        _hasMore = docs.length == _pageSize;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao carregar mais: $e')));
    } finally {
      if (mounted) {
        setState(() => _loadingMore = false);
      }
    }
  }

  bool _matchBusca(CorrespondenciaModel c) {
    final q = textoPesquisa.trim().toLowerCase();
    if (q.isEmpty) return true;

    final apt = (c.apartamento ?? '').toLowerCase();
    final bloco = (c.bloco ?? '').toLowerCase();
    final desc = c.descricao.toLowerCase();
    final nome = c.moradorNome.toLowerCase();
    final status = c.status.toLowerCase();

    return nome.contains(q) ||
        apt.contains(q) ||
        bloco.contains(q) ||
        desc.contains(q) ||
        status.contains(q);
  }

  List<CorrespondenciaModel> _listaFiltrada() {
    final lista = _items.where(_matchBusca).toList();
    lista.sort((a, b) => b.criadoEm.toDate().compareTo(a.criadoEm.toDate()));
    return lista;
  }

  Color _corStatus(String status) =>
      status.toLowerCase().trim() == 'entregue' ? Colors.green : Colors.orange;

  String _textoStatus(String status) =>
      status.toLowerCase().trim() == 'entregue' ? 'Entregue' : 'Pendente';

  String _fmtTs(Timestamp t) => _df.format(t.toDate());

  DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  String _rotuloGrupo(DateTime day) {
    final hoje = _startOfDay(DateTime.now());
    final ontem = hoje.subtract(const Duration(days: 1));
    final d0 = _startOfDay(day);

    if (d0 == hoje) return 'Hoje';
    if (d0 == ontem) return 'Ontem';
    return _dfDia.format(d0);
  }

  List<_RowItem> _buildGroupedRows(List<CorrespondenciaModel> lista) {
    final rows = <_RowItem>[];
    DateTime? currentDay;

    for (final c in lista) {
      final day = _startOfDay(c.criadoEm.toDate());

      if (currentDay == null || day != currentDay) {
        currentDay = day;
        rows.add(_RowItem.header(_rotuloGrupo(day)));
      }

      rows.add(_RowItem.item(c));
    }

    return rows;
  }

  @override
  Widget build(BuildContext context) {
    if (usuarioLogado == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (morador == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isSindico = usuarioLogado!.role == 'sindico';
    final listaFiltrada = _listaFiltrada();
    final rows = _buildGroupedRows(listaFiltrada);

    final totalTela = listaFiltrada.length;
    final pendentesTela = listaFiltrada
        .where((c) => c.status.toLowerCase().trim() == 'pendente')
        .length;
    final entreguesTela = listaFiltrada
        .where((c) => c.status.toLowerCase().trim() == 'entregue')
        .length;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBarPadrao(
        titleWidget: Text('Correspondências • ${morador!.nome}'),
      ),
      body: SafeArea(
        child: ListView(
          controller: _scrollCtrl,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            _headerMorador(
              total: totalTela,
              pendentes: pendentesTela,
              entregues: entreguesTela,
              isSindico: isSindico,
            ),
            const SizedBox(height: 14),

            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 80),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (rows.isEmpty)
              _estadoVazio(
                msg: textoPesquisa.trim().isEmpty
                    ? 'Nenhuma correspondência encontrada.'
                    : 'Nenhum resultado encontrado.',
              )
            else
              ...List.generate(rows.length + 1, (i) {
                if (i == rows.length) {
                  if (_loadingMore) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (!_hasMore) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Center(
                        child: Text(
                          'Fim da lista',
                          style: TextStyle(
                            color: Colors.black.withOpacity(0.45),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  }

                  return const SizedBox(height: 12);
                }

                final row = rows[i];

                if (row.isHeader) {
                  return _HeaderDia(text: row.headerText!);
                }

                final c = row.correspondencia!;
                final criadoEm = _fmtTs(c.criadoEm);
                final entregueEm = c.entregueEm != null
                    ? _fmtTs(c.entregueEm!)
                    : null;

                return AppAnimations.fadeSlide(
                  index: i,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () async {
                        final updated = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetalhesCorrespondenciaPage(
                              correspondencia: c,
                              usuarioLogado: usuarioLogado!,
                            ),
                          ),
                        );

                        if (updated == true) {
                          await _resetECarregar();
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.inventory_2_outlined,
                                    color: Colors.deepPurple,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      c.moradorNome,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  _StatusPill(
                                    text: _textoStatus(c.status),
                                    color: _corStatus(c.status),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                c.descricao,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: Colors.grey[800]),
                              ),
                              const SizedBox(height: 10),
                              Builder(
                                builder: (_) {
                                  final bloco = (c.bloco ?? '').trim();
                                  final apto = (c.apartamento ?? '').trim();

                                  final local = [
                                    if (bloco.isNotEmpty) 'Bloco $bloco',
                                    if (apto.isNotEmpty) 'Apartamento $apto',
                                  ].join(' • ');

                                  return Row(
                                    children: [
                                      Icon(
                                        Icons.apartment_outlined,
                                        size: 16,
                                        color: Colors.grey[600],
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          local.isEmpty
                                              ? 'Local não informado'
                                              : local,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        color: Colors.grey,
                                      ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today_outlined,
                                    size: 16,
                                    color: Colors.grey[600],
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'Criada em: $criadoEm',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.black.withOpacity(0.62),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (entregueEm != null) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.verified_rounded,
                                      size: 16,
                                      color: Colors.grey[600],
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Entregue em: $entregueEm',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.black.withOpacity(0.62),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _headerMorador({
    required int total,
    required int pendentes,
    required int entregues,
    required bool isSindico,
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
                  Icons.inventory_2_outlined,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Correspondências',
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
              ),
              if (isSindico)
                InkWell(
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CriarCorrespondenciaPage(),
                      ),
                    );
                    await _resetECarregar();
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
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Buscar correspondência, descrição, bloco...',
              prefixIcon: const Icon(Icons.search),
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
              suffixIcon: textoPesquisa.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => textoPesquisa = '');
                      },
                    )
                  : null,
            ),
            onChanged: (v) {
              setState(() => textoPesquisa = v.toLowerCase().trim());
            },
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildFiltroComTitulo(
                  titulo: 'Status',
                  child: _statusDropdown(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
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

  Widget _statusDropdown() {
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
          value: filtroStatus,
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
            DropdownMenuItem(value: 'Pendente', child: Text('Pendente')),
            DropdownMenuItem(value: 'Entregue', child: Text('Entregue')),
          ],
          onChanged: (value) async {
            if (value != null) {
              setState(() => filtroStatus = value);
              await _resetECarregar();
            }
          },
          selectedItemBuilder: (context) {
            return const [
              _DropdownSelectedItem(label: 'Todas'),
              _DropdownSelectedItem(label: 'Pendente'),
              _DropdownSelectedItem(label: 'Entregue'),
            ];
          },
        ),
      ),
    );
  }

  Widget _estadoVazio({String msg = 'Nenhuma correspondência encontrada.'}) {
    return Padding(
      padding: const EdgeInsets.only(top: 90),
      child: Center(
        child: Column(
          children: [
            Icon(Icons.inbox_outlined, size: 66, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text(
              msg,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}

class _DropdownSelectedItem extends StatelessWidget {
  final String label;
  const _DropdownSelectedItem({required this.label});

  @override
  Widget build(BuildContext context) {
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
}

class _HeaderDia extends StatelessWidget {
  final String text;
  const _HeaderDia({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 6),
      child: Row(
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: Colors.black.withOpacity(0.70),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Divider(color: Colors.black.withOpacity(0.08), height: 1),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String text;
  final Color color;

  const _StatusPill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _RowItem {
  final bool isHeader;
  final String? headerText;
  final CorrespondenciaModel? correspondencia;

  _RowItem.header(this.headerText) : isHeader = true, correspondencia = null;

  _RowItem.item(this.correspondencia) : isHeader = false, headerText = null;
}
