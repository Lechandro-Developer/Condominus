import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/achados_perdidos/pages/achados_perdidos_page.dart';
import 'package:projeto_condomin/modules/advertencias/pages/advertencias_morador_page.dart';
import 'package:projeto_condomin/modules/assembleias/pages/assembleias_page.dart';
import 'package:projeto_condomin/modules/auth/permissoes.dart';
import 'package:projeto_condomin/modules/avisos/pages/avisos_page.dart';
import 'package:projeto_condomin/modules/correspondencias/pages/correspondencias_morador_page.dart';
import 'package:projeto_condomin/modules/documentos/pages/condominio/pastas_condominio_page.dart';
import 'package:projeto_condomin/modules/enquetes/pages/enquetes_page.dart';
import 'package:projeto_condomin/modules/financeiro/pages/financeiro_page.dart';
import 'package:projeto_condomin/modules/manutencoes/pages/manutencoes_sindico_page.dart';
import 'package:projeto_condomin/modules/reclamacoes/pages/morador/reclamacoes_morador_page.dart';
import 'package:projeto_condomin/modules/reservas/pages/reservas_page.dart';
import 'package:projeto_condomin/modules/visitantes/pages/visitantes_page.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/app_layout.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/responsive.dart';

class MoradorServicosPage extends StatefulWidget {
  final Map<String, dynamic>? permissoes;

  const MoradorServicosPage({super.key, this.permissoes});

  @override
  State<MoradorServicosPage> createState() => _MoradorServicosPageState();
}

class _MoradorServicosPageState extends State<MoradorServicosPage> {
  static const roxoApp = Color(0xFF5B2EFF);

  int _cols = 2;
  String nomeUsuario = '';
  String condUsuario = '';

  final _searchCtrl = TextEditingController();
  String _q = '';

  User? get user => FirebaseAuth.instance.currentUser;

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

      final cols = prefs['moradorCols'];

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
        'uiPrefs': {'moradorCols': _cols},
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
    final u = user;
    final permissoes = widget.permissoes;

    final int colsEffective = r.isTablet ? 3 : _cols;
    final bool isCompact = colsEffective >= 3;

    final items = <_GestaoItem>[
      if (temPermissao(permissoes, 'comunicacao.avisos'))
        _GestaoItem(
          section: 'Comunicação',
          icon: Icons.campaign_outlined,
          title: 'Avisos',
          subtitle: 'Comunicados do condomínio',
          accent: const Color(0xFFFF8A00),
          onTap: () => _push(AvisosPage()),
        ),
      if (temPermissao(permissoes, 'comunicacao.enquetes'))
        _GestaoItem(
          section: 'Comunicação',
          icon: Icons.how_to_vote_outlined,
          title: 'Enquetes',
          subtitle: 'Dê sua opinião ao síndico',
          accent: const Color(0xFF7C3AED),
          onTap: () => _push(EnquetesPage()),
        ),
      if (temPermissao(permissoes, 'comunicacao.assembleias'))
        _GestaoItem(
          section: 'Comunicação',
          icon: Icons.assured_workload_outlined,
          title: 'Assembleias',
          subtitle: 'Datas e pautas',
          accent: const Color(0xFF111827),
          onTap: () => _push(AssembleiasPage()),
        ),
      if (temPermissao(permissoes, 'comunicacao.achados_perdidos'))
        _GestaoItem(
          section: 'Comunicação',
          icon: Icons.search_off,
          title: 'Achados e Perdidos',
          subtitle: 'Itens Perdidos',
          accent: Colors.deepPurple,
          onTap: () => _push(const AchadosPerdidosPage()),
        ),
      if (temPermissao(permissoes, 'operacoes.reservas'))
        _GestaoItem(
          section: 'Operações',
          icon: Icons.calendar_month_outlined,
          title: 'Reservas',
          subtitle: 'Agende áreas e recursos',
          accent: roxoApp,
          onTap: () => _push(const ReservasPage()),
        ),
      if (temPermissao(permissoes, 'operacoes.manutencoes'))
        _GestaoItem(
          section: 'Operações',
          icon: Icons.build_outlined,
          title: 'Manutenções',
          subtitle: 'Acompanhe solicitações',
          accent: const Color(0xFF22C55E),
          onTap: () => _push(const ManutencoesSindicoPage()),
        ),
      if (temPermissao(permissoes, 'operacoes.reclamacoes'))
        _GestaoItem(
          section: 'Operações',
          icon: Icons.report_problem_outlined,
          title: 'Reclamações',
          subtitle: 'Envie e acompanhe status',
          accent: const Color(0xFFDC2626),
          onTap: () {
            if (u == null) return;
            _push(ReclamacoesMoradorPage(userId: u.uid, cond: condUsuario));
          },
        ),
      if (temPermissao(permissoes, 'operacoes.advertencias'))
        _GestaoItem(
          section: 'Operações',
          icon: Icons.gpp_maybe_outlined,
          title: 'Advertências',
          subtitle: 'Histórico e detalhes',
          accent: const Color(0xFFF59E0B),
          onTap: () {
            if (u == null) return;
            _push(AdvertenciasMoradorPage(userId: u.uid, cond: condUsuario));
          },
        ),
      if (temPermissao(permissoes, 'portaria.correspondencias'))
        _GestaoItem(
          section: 'Portaria',
          icon: Icons.mark_email_unread_outlined,
          title: 'Correspondências',
          subtitle: 'Recebimentos e pendências',
          accent: const Color(0xFF0EA5E9),
          onTap: () {
            if (u == null) return;
            _push(
              CorrespondenciasMoradorPage(userId: u.uid, cond: condUsuario),
            );
          },
        ),
      if (temPermissao(permissoes, 'portaria.visitantes'))
        _GestaoItem(
          section: 'Portaria',
          icon: Icons.key_outlined,
          title: 'Visitantes',
          subtitle: 'Convites e validações',
          accent: const Color(0xFF2563EB),
          onTap: () => _push(const VisitantesPage()),
        ),
      if (temPermissao(permissoes, 'administrativo.documentos'))
        _GestaoItem(
          section: 'Administrativo',
          icon: Icons.folder_copy_outlined,
          title: 'Documentos',
          subtitle: 'Arquivos do condomínio',
          accent: roxoApp,
          onTap: () => _push(const PastasDocumentosCondominioPage()),
        ),
      if (temPermissao(permissoes, 'administrativo.financeiro'))
        _GestaoItem(
          section: 'Administrativo',
          icon: Icons.attach_money_outlined,
          title: 'Financeiro do condomínio',
          subtitle: 'Lançamentos, receitas e despesas',
          accent: const Color.fromARGB(255, 56, 156, 38),
          onTap: () => _push(const FinanceiroPage()),
        ),
    ];

    final sectionsOrder = <String>[
      'Comunicação',
      'Operações',
      'Portaria',
      'Administrativo',
    ];

    final Map<String, List<_GestaoItem>> grouped = {
      for (final s in sectionsOrder) s: <_GestaoItem>[],
    };

    for (final it in items) {
      if (_matches(it)) grouped[it.section]?.add(it);
    }

    final hasAny = grouped.values.any((list) => list.isNotEmpty);

    final double extent = r
        .value(
          mobile: isCompact ? 148 : 160,
          tablet: 168,
          desktop: 170,
          wide: 170,
        )
        .toDouble();

    return Scaffold(
      backgroundColor: const Color(0xfff7f5fa),
      body: AppLayout(
        scroll: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _topHeader(r),
            SizedBox(height: r.gapMd),
            _search(r),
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
                        scale: Tween<double>(
                          begin: 0.98,
                          end: 1.0,
                        ).animate(anim),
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
      ),
    );
  }

  Widget _topHeader(R r) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Serviços',
                style: TextStyle(
                  fontSize: r.title,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: r.gapXs),
              Text(
                condUsuario.isEmpty ? 'Painel do morador' : condUsuario,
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
        if (!r.isTablet)
          InkWell(
            onTap: _toggleCols,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: roxoApp.withOpacity(0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: roxoApp.withOpacity(0.18)),
              ),
              child: Icon(
                _cols == 2 ? Icons.grid_view_rounded : Icons.grid_on_rounded,
                color: Colors.deepPurple,
              ),
            ),
          ),
      ],
    );
  }

  Widget _search(R r) {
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
