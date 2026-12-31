import 'dart:async';

import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/achados_perdidos/pages/criar_achado_page.dart';
import 'package:projeto_condomin/modules/achados_perdidos/pages/detalhes_achado_page.dart';

import '../../../services/users_service.dart';
import '../../../shared/widgets/app_animations.dart';
import '../../../shared/widgets/app_bar_padrao.dart';
import '../models/achado_model.dart';
import '../services/achados_service.dart';
import '../widgets/achado_card.dart';

class AchadosPerdidosPage extends StatefulWidget {
  const AchadosPerdidosPage({super.key});

  @override
  State<AchadosPerdidosPage> createState() => _AchadosPerdidosPageState();
}

class _AchadosPerdidosPageState extends State<AchadosPerdidosPage> {
  bool _loading = true;

  String _cond = '';
  String _role = 'morador';

  String _filtro = 'todos'; // todos | encontrado | entregue | arquivado
  final TextEditingController _buscaCtrl = TextEditingController();
  String _busca = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _init();
    _buscaCtrl.addListener(_onBuscaChanged);
  }

  Future<void> _init() async {
    setState(() => _loading = true);

    final user = await UserService.buscarUsuarioAtual();
    if (!mounted) return;

    if (user == null) {
      setState(() {
        _cond = '';
        _role = 'morador';
        _loading = false;
      });
      return;
    }

    setState(() {
      _cond = user.cond;
      _role = user.role;
      _loading = false;
    });
  }

  void _onBuscaChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() => _busca = _buscaCtrl.text.trim());
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _buscaCtrl.dispose();
    super.dispose();
  }

  bool get _podeGerenciar => _role == 'sindico' || _role == 'porteiro';

  int _crossAxisCount(double width) {
    if (width >= 1100) return 3;
    if (width >= 700) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBarPadrao(titulo: 'Achados e Perdidos'),
      floatingActionButton: _podeGerenciar
          ? FloatingActionButton.extended(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CriarAchadoPage(cond: _cond),
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Registrar item',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            )
          : null,
      body: AppAnimations.fadeSlide(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : (_cond.isEmpty
                    ? _erro('Usuário sem condomínio vinculado.')
                    : Column(
                        children: [
                          _buildHeader(context),
                          Expanded(
                            child: StreamBuilder<List<AchadoModel>>(
                              stream: AchadosService.streamAchados(
                                cond: _cond,
                                status: _filtro == 'todos' ? null : _filtro,
                                search: _busca,
                              ),
                              builder: (context, snap) {
                                if (snap.hasError) {
                                  return _erro(
                                    'Erro ao carregar achados e perdidos.',
                                  );
                                }

                                if (!snap.hasData) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                }

                                final items = snap.data!;
                                if (items.isEmpty) {
                                  return _emptyState();
                                }

                                return LayoutBuilder(
                                  builder: (context, c) {
                                    final count = _crossAxisCount(c.maxWidth);
                                    final itemHeight = count == 1
                                        ? 310.0
                                        : (count == 2 ? 330.0 : 340.0);

                                    return Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        12,
                                        16,
                                        16,
                                      ),
                                      child: GridView.builder(
                                        itemCount: items.length,
                                        gridDelegate:
                                            SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: count,
                                              crossAxisSpacing: 14,
                                              mainAxisSpacing: 14,
                                              mainAxisExtent: itemHeight,
                                            ),
                                        itemBuilder: (context, i) {
                                          final it = items[i];
                                          return AchadoCard(
                                            item: it,
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      DetalhesAchadoPage(
                                                        cond: _cond,
                                                        item: it,
                                                        podeGerenciar:
                                                            _podeGerenciar,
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
                              },
                            ),
                          ),
                        ],
                      )),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.deepPurple.withOpacity(0.10),
            Colors.deepPurple.withOpacity(0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.deepPurple.withOpacity(0.10)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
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
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.deepPurple.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.inventory_2_rounded,
                  color: Colors.deepPurple,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Controle de Achados e Perdidos',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: Colors.black.withOpacity(0.85),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Busque itens e filtre por status',
                      style: TextStyle(
                        color: Colors.black.withOpacity(0.60),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _buscaCtrl,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar por item, local ou descrição',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _buscaCtrl.text.trim().isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _buscaCtrl.clear();
                        setState(() => _busca = '');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: Colors.deepPurple,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFiltroChip(
                  value: 'todos',
                  label: 'Todos',
                  icon: Icons.grid_view_rounded,
                ),
                _buildFiltroChip(
                  value: 'encontrado',
                  label: 'Perdidos',
                  icon: Icons.search_rounded,
                ),
                _buildFiltroChip(
                  value: 'entregue',
                  label: 'Devolvidos',
                  icon: Icons.verified_rounded,
                ),
                _buildFiltroChip(
                  value: 'arquivado',
                  label: 'Arquivados',
                  icon: Icons.archive_rounded,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltroChip({
    required String value,
    required String label,
    required IconData icon,
  }) {
    final ativo = _filtro == value;

    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => setState(() => _filtro = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: ativo ? Colors.deepPurple : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: ativo ? Colors.deepPurple : Colors.black.withOpacity(0.08),
            ),
            boxShadow: ativo
                ? [
                    BoxShadow(
                      color: Colors.deepPurple.withOpacity(0.20),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: ativo ? Colors.white : Colors.deepPurple,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: ativo ? Colors.white : Colors.black.withOpacity(0.78),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 50,
              color: Colors.deepPurple.withOpacity(0.35),
            ),
            const SizedBox(height: 10),
            const Text(
              'Nenhum item encontrado',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'Tente alterar os filtros ou fazer outra busca.',
              style: TextStyle(
                color: Colors.black.withOpacity(0.65),
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _erro(String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          msg,
          style: TextStyle(
            color: Colors.black.withOpacity(0.70),
            fontWeight: FontWeight.w700,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
