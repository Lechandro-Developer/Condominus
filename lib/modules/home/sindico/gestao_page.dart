import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/achados_perdidos/pages/achados_perdidos_page.dart';
import 'package:projeto_condomin/modules/advertencias/pages/advertencias_page.dart';
import 'package:projeto_condomin/modules/agenda/pages/agenda_sindico_page.dart';
import 'package:projeto_condomin/modules/assembleias/pages/assembleias_page.dart';
import 'package:projeto_condomin/modules/avisos/pages/avisos_page.dart';
import 'package:projeto_condomin/modules/correspondencias/pages/correspondencias_sindico_page.dart';
import 'package:projeto_condomin/modules/documentos/pages/condominio/pastas_condominio_page.dart';
import 'package:projeto_condomin/modules/enquetes/pages/enquetes_page.dart';
import 'package:projeto_condomin/modules/financeiro/pages/financeiro_page.dart';
import 'package:projeto_condomin/modules/manutencoes/pages/manutencoes_sindico_page.dart';
import 'package:projeto_condomin/modules/moradores/moradores_page.dart';
import 'package:projeto_condomin/modules/reclamacoes/pages/sindico/reclamacoes_sindico_page.dart';
import 'package:projeto_condomin/modules/relatorios/pages/relatorios_sindico_page.dart';
import 'package:projeto_condomin/modules/reservas/pages/reservas_page.dart';
import 'package:projeto_condomin/modules/visitantes/pages/visitantes_page.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/app_layout.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/responsive.dart';

class GestaoPage extends StatefulWidget {
  final Map<String, dynamic>? permissoes;

  const GestaoPage({super.key, this.permissoes});

  @override
  State<GestaoPage> createState() => _GestaoPageState();
}

class _GestaoPageState extends State<GestaoPage> {
  static const roxoApp = Color(0xFF5B2EFF);

  int _cols = 2;

  String nomeUsuario = '';
  String condUsuario = '';

  final _searchCtrl = TextEditingController();
  String _q = '';

  User? get user => FirebaseAuth.instance.currentUser;

  bool temPermissao(String path) {
    final permissoes = widget.permissoes;

    if (permissoes == null) return false;

    dynamic atual = permissoes;

    for (final parte in path.split('.')) {
      if (atual is Map<String, dynamic>) {
        atual = atual[parte];
      } else {
        return false;
      }
    }

    return atual == true;
  }

  @override
  void initState() {
    super.initState();

    _buscarDadosUsuario();

    _searchCtrl.addListener(() {
      setState(() => _q = _searchCtrl.text.trim().toLowerCase());
    });
  }

  Future<void> _buscarDadosUsuario() async {
    final u = user;
    if (u == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(u.uid)
          .get();
      if (!doc.exists) return;

      final data = doc.data() ?? <String, dynamic>{};

      final prefsRaw = data['uiPrefs'];
      final prefs = (prefsRaw is Map)
          ? prefsRaw.cast<String, dynamic>()
          : <String, dynamic>{};

      final cols = prefs['gestaoCols'];

      if (!mounted) return;
      setState(() {
        nomeUsuario = (data['nome'] ?? '').toString();
        condUsuario = (data['cond'] ?? '').toString();
        _cols = (cols is int && (cols == 2 || cols == 3)) ? cols : 2;
      });
    } catch (_) {}
  }

  Future<void> _toggleCols() async {
    setState(() => _cols = (_cols == 2) ? 3 : 2);

    final u = user;
    if (u == null) return;

    try {
      await FirebaseFirestore.instance.collection('users').doc(u.uid).set({
        'uiPrefs': {'gestaoCols': _cols},
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _push(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  bool _matches(_GestaoItem it) {
    if (_q.isEmpty) return true;
    final t = it.title.toLowerCase();
    final s = it.subtitle.toLowerCase();
    final sec = it.section.toLowerCase();
    return t.contains(_q) || s.contains(_q) || sec.contains(_q);
  }

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    final items = <_GestaoItem>[
      // COMUNICAÇÃO
      if (temPermissao('comunicacao.avisos'))
        _GestaoItem(
          section: 'Comunicação',
          icon: Icons.campaign_outlined,
          title: 'Avisos',
          subtitle: 'Comunicados do condomínio',
          accent: const Color(0xFFFF8A00),
          onTap: () => _push(AvisosPage()),
        ),

      if (temPermissao('comunicacao.enquetes'))
        _GestaoItem(
          section: 'Comunicação',
          icon: Icons.quiz_outlined,
          title: 'Enquetes',
          subtitle: 'Vote em pautas do condomínio',
          accent: const Color(0xFF7C3AED),
          onTap: () => _push(EnquetesPage()),
        ),

      if (temPermissao('comunicacao.assembleias'))
        _GestaoItem(
          section: 'Comunicação',
          icon: Icons.search,
          title: 'Assembleias',
          subtitle: 'Datas, pautas e atas',
          accent: const Color(0xFF111827),
          onTap: () => _push(AssembleiasPage()),
        ),

      if (temPermissao('comunicacao.achados_perdidos'))
        _GestaoItem(
          section: 'Comunicação',
          icon: Icons.search_off,
          title: 'Achados e Perdidos',
          subtitle: 'Itens Perdidos',
          accent: Colors.deepPurple,
          onTap: () => _push(const AchadosPerdidosPage()),
        ),

      // OPERAÇÕES
      if (temPermissao('operacoes.manutencoes'))
        _GestaoItem(
          section: 'Operações',
          icon: Icons.build_outlined,
          title: 'Manutenções',
          subtitle: 'Gerencie solicitações',
          accent: const Color(0xFFEF4444),
          onTap: () => _push(const ManutencoesSindicoPage()),
        ),

      if (temPermissao('operacoes.reclamacoes'))
        _GestaoItem(
          section: 'Operações',
          icon: Icons.warning_amber_outlined,
          title: 'Reclamações',
          subtitle: 'Acompanhe e responda',
          accent: const Color(0xFFDC2626),
          onTap: () => _push(ReclamacoesSindicoPage()),
        ),

      if (temPermissao('operacoes.advertencias'))
        _GestaoItem(
          section: 'Operações',
          icon: Icons.report_outlined,
          title: 'Advertências',
          subtitle: 'Ocorrências e histórico',
          accent: const Color(0xFFF59E0B),
          onTap: () => _push(OcorrenciasPage()),
        ),

      if (temPermissao('operacoes.reservas'))
        _GestaoItem(
          section: 'Operações',
          icon: Icons.calendar_month_outlined,
          title: 'Reservas',
          subtitle: 'Áreas e recursos',
          accent: roxoApp,
          onTap: () => _push(const ReservasPage()),
        ),

      // PORTARIA
      if (temPermissao('portaria.moradores'))
        _GestaoItem(
          section: 'Pessoas & Portaria',
          icon: Icons.people_alt_outlined,
          title: 'Moradores',
          subtitle: 'Cadastro e listagem',
          accent: const Color(0xFF22C55E),
          onTap: () => _push(const MoradoresPage()),
        ),

      if (temPermissao('portaria.visitantes'))
        _GestaoItem(
          section: 'Pessoas & Portaria',
          icon: Icons.key_outlined,
          title: 'Visitantes',
          subtitle: 'Convites e validações',
          accent: const Color(0xFF2563EB),
          onTap: () => _push(const VisitantesPage()),
        ),

      if (temPermissao('portaria.correspondencias'))
        _GestaoItem(
          section: 'Pessoas & Portaria',
          icon: Icons.mark_email_unread_outlined,
          title: 'Correspondências',
          subtitle: 'Registros e pendências',
          accent: const Color(0xFF0EA5E9),
          onTap: () => _push(const CorrespondenciasSindicoPage()),
        ),

      // ADMIN
      if (temPermissao('administrativo.relatorios'))
        _GestaoItem(
          section: 'Administrativo',
          icon: Icons.analytics_outlined,
          title: 'Relatórios',
          subtitle: 'Visão geral do condomínio',
          accent: const Color(0xFF4B5563),
          onTap: () => _push(RelatoriosSindicoPage()),
        ),

      if (temPermissao('administrativo.documentos'))
        _GestaoItem(
          section: 'Administrativo',
          icon: Icons.folder_copy_outlined,
          title: 'Documentos',
          subtitle: 'Arquivos e pastas',
          accent: roxoApp,
          onTap: () => _push(const PastasDocumentosCondominioPage()),
        ),
      if (temPermissao('administrativo.financeiro'))
        _GestaoItem(
          section: 'Administrativo',
          icon: Icons.attach_money_outlined,
          title: 'Financeiro do condomínio',
          subtitle: 'Lançamentos, receitas e despesas',
          accent: const Color.fromARGB(255, 56, 156, 38),
          onTap: () => _push(const FinanceiroPage()),
        ),
      if (temPermissao('administrativo.agenda'))
        _GestaoItem(
          section: 'Administrativo',
          icon: Icons.calendar_today_outlined,
          title: 'Agenda',
          subtitle: 'Agenda de tarefas e eventos do síndico',
          accent: Colors.orange,
          onTap: () => _push(const AgendaSindicoPage()),
        ),
    ];

    final sectionsOrder = <String>[
      'Comunicação',
      'Operações',
      'Pessoas & Portaria',
      'Administrativo',
    ];

    final Map<String, List<_GestaoItem>> grouped = {
      for (final s in sectionsOrder) s: <_GestaoItem>[],
    };

    for (final it in items) {
      if (_matches(it)) {
        grouped[it.section]?.add(it);
      }
    }

    final hasAny = grouped.values.any((list) => list.isNotEmpty);

    // Em tablets, 3 colunas costuma ficar perfeito.
    final int colsEffective = r.isTablet ? 3 : _cols;
    final bool isCompact = colsEffective >= 3;

    final double extent = r
        .value(
          mobile: isCompact ? 148 : 160,
          tablet: 168,
          desktop: 170,
          wide: 170,
        )
        .toDouble();

    return AppLayout(
      scroll: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _topHeader(context, r),
          SizedBox(height: r.gapMd),
          _search(context, r),
          SizedBox(height: r.gapLg),

          if (!hasAny)
            Padding(
              padding: EdgeInsets.only(top: r.gapSm),
              child: Text(
                'Nenhuma opção encontrada.',
                style: TextStyle(color: Colors.grey[700], fontSize: r.body),
              ),
            )
          else
            ...sectionsOrder.expand((sec) {
              final list = grouped[sec] ?? const <_GestaoItem>[];
              if (list.isEmpty) return const <Widget>[];

              final gridKey = ValueKey('grid-$sec-$colsEffective-$_q');

              return <Widget>[
                _SectionHeader(title: sec),
                SizedBox(height: r.gapSm),

                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, anim) {
                    final fade = FadeTransition(opacity: anim, child: child);
                    return ScaleTransition(
                      scale: Tween<double>(begin: 0.98, end: 1.0).animate(anim),
                      child: fade,
                    );
                  },
                  child: GridView.builder(
                    key: gridKey,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: list.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: colsEffective,
                      mainAxisSpacing: r.gapMd,
                      crossAxisSpacing: r.gapMd,
                      mainAxisExtent: extent,
                    ),
                    itemBuilder: (context, i) =>
                        _GestaoCard(item: list[i], isCompact: isCompact),
                  ),
                ),

                SizedBox(height: r.gapXl),
              ];
            }),
        ],
      ),
    );
  }

  Widget _topHeader(BuildContext context, R r) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Gestão',
                style: TextStyle(
                  fontSize: r.title,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: r.gapXs),
              Text(
                condUsuario.isEmpty ? 'Painel do síndico' : condUsuario,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.black.withOpacity(0.55),
                  fontSize: r.body,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: _toggleCols,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: r.value(mobile: 44, tablet: 46, desktop: 46, wide: 46),
            height: r.value(mobile: 44, tablet: 46, desktop: 46, wide: 46),
            decoration: BoxDecoration(
              color: roxoApp.withOpacity(0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: roxoApp.withOpacity(0.18)),
            ),
            child: Icon(
              _cols == 2 ? Icons.grid_view_rounded : Icons.grid_on_rounded,
              color: Colors.deepPurple,
              size: r.value(mobile: 22, tablet: 24, desktop: 24, wide: 24),
            ),
          ),
        ),
      ],
    );
  }

  Widget _search(BuildContext context, R r) {
    return TextField(
      controller: _searchCtrl,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Buscar serviços...',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _q.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  _searchCtrl.clear();
                  FocusScope.of(context).unfocus();
                },
              ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black.withOpacity(0.06)),
        ),
      ),
      style: TextStyle(fontSize: r.body),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  static const roxoApp = Color(0xFF5B2EFF);

  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: roxoApp,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        SizedBox(width: r.gapSm),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: r.body, fontWeight: FontWeight.w900),
          ),
        ),
        Container(height: 1, width: 70, color: Colors.black.withOpacity(0.08)),
      ],
    );
  }
}

class _GestaoItem {
  final String section;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  final Color accent;
  final String? badge;

  _GestaoItem({
    required this.section,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.accent,
    // ignore: unused_element_parameter
    this.badge,
  });
}

class _GestaoCard extends StatelessWidget {
  static const roxoApp = Color(0xFF5B2EFF);

  final _GestaoItem item;
  final bool isCompact;

  const _GestaoCard({required this.item, required this.isCompact});

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    final padding = r.value(
      mobile: isCompact ? 12.0 : 14.0,
      tablet: 16.0,
      desktop: 16.0,
      wide: 16.0,
    );
    final iconBox = r.value(
      mobile: isCompact ? 40.0 : 46.0,
      tablet: 48.0,
      desktop: 48.0,
      wide: 48.0,
    );
    final iconSize = r.value(
      mobile: isCompact ? 22.0 : 24.0,
      tablet: 26.0,
      desktop: 26.0,
      wide: 26.0,
    );

    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: iconBox,
                      height: iconBox,
                      decoration: BoxDecoration(
                        color: item.accent.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: item.accent.withOpacity(0.18),
                        ),
                      ),
                      child: Icon(
                        item.icon,
                        color: item.accent,
                        size: iconSize,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: r.value(
                        mobile: isCompact ? 18 : 22,
                        tablet: 22,
                        desktop: 22,
                        wide: 22,
                      ),
                      color: Colors.black.withOpacity(0.35),
                    ),
                  ],
                ),
                SizedBox(height: r.gapSm),

                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: r.body,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: r.gapXs),

                Expanded(
                  child: Text(
                    item.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      height: 1.15,
                      fontSize: r.small,
                      color: Colors.black.withOpacity(0.55),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),

                SizedBox(height: r.gapSm),
                Container(
                  height: 6,
                  width: isCompact ? 34 : 44,
                  decoration: BoxDecoration(
                    color: roxoApp.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ],
            ),

            if ((item.badge ?? '').trim().isNotEmpty)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: roxoApp,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item.badge!.trim(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
