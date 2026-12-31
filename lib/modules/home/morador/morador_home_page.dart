import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/models/users_model.dart';
import 'package:projeto_condomin/modules/auth/permissoes.dart';
import 'package:projeto_condomin/modules/avisos/pages/avisos_page.dart';
import 'package:projeto_condomin/modules/correspondencias/pages/correspondencias_morador_page.dart';
import 'package:projeto_condomin/modules/documentos/pages/condominio/pastas_condominio_page.dart';
import 'package:projeto_condomin/modules/reservas/pages/criarReservas/criar_reservas_page.dart';
import 'package:projeto_condomin/modules/reservas/pages/reservas_page.dart';
import 'package:projeto_condomin/modules/visitantes/pages/criar/criar_visitante_page.dart';
import 'package:projeto_condomin/shared/widgets/formatadores/text_formatters.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/app_layout.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/responsive.dart';

class MoradorHomePage extends StatefulWidget {
  final Map<String, dynamic>? permissoes;

  const MoradorHomePage({super.key, this.permissoes});

  @override
  State<MoradorHomePage> createState() => _MoradorHomePageState();
}

class _MoradorHomePageState extends State<MoradorHomePage> {
  String nomeUsuario = '';
  String condUsuario = '';
  UsersModel? _morador;
  bool _loadingUser = true;

  User? get user => FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _buscarDadosUsuario();
  }

  Future<void> _buscarDadosUsuario() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(u.uid)
        .get();
    if (!doc.exists) return;

    final data = doc.data() ?? {};

    if (!mounted) return;
    setState(() {
      nomeUsuario = AppTextFormatters.primeiroNome(
        data['nome'] ?? '',
      ).toString();
      condUsuario = (data['cond'] ?? '').toString();

      _morador = UsersModel(
        id: u.uid,
        nome: (data['nome'] ?? '').toString(),
        role: (data['role'] ?? 'morador').toString(),
        cond: (data['cond'] ?? '').toString(),
        apartamento: (data['apartamento'] ?? '').toString(),
      );

      _loadingUser = false;
    });
  }

  void _push(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);
    final permissoes = widget.permissoes;

    final nome = nomeUsuario.trim().isEmpty ? 'Morador' : nomeUsuario.trim();
    final cond = condUsuario.trim().isEmpty ? '—' : condUsuario.trim();

    final quickActions = <Widget>[
      if (temPermissao(permissoes, 'portaria.visitantes'))
        Expanded(
          child: SizedBox(
            height: r.isMobile ? 98 : 110,
            child: _QuickActionButton(
              icon: Icons.person_add_alt_1_rounded,
              label: 'Criar visitante',
              onTap: () {
                if (_loadingUser ||
                    _morador == null ||
                    condUsuario.trim().isEmpty) {
                  return;
                }

                _push(
                  CriarVisitantePage(
                    cond: condUsuario,
                    usuarioLogado: _morador!,
                  ),
                );
              },
            ),
          ),
        ),
      if (temPermissao(permissoes, 'operacoes.reservas'))
        Expanded(
          child: SizedBox(
            height: r.isMobile ? 98 : 110,
            child: _QuickActionButton(
              icon: Icons.calendar_month_rounded,
              label: 'Criar reserva',
              onTap: () => _push(CriarReservaPage()),
            ),
          ),
        ),
    ];

    final acessoRapido = <Widget>[
      if (temPermissao(permissoes, 'comunicacao.avisos'))
        _AcessoCard(
          icon: Icons.campaign_outlined,
          title: 'Avisos',
          subtitle: 'Comunicados',
          color: Colors.orange,
          onTap: () => _push(AvisosPage()),
        ),
      if (temPermissao(permissoes, 'portaria.correspondencias'))
        _AcessoCard(
          icon: Icons.mark_email_unread_outlined,
          title: 'Correspondências',
          subtitle: 'Suas correspondências',
          color: Colors.blue,
          onTap: () {
            final m = _morador;
            if (m == null || condUsuario.trim().isEmpty) return;

            _push(CorrespondenciasMoradorPage(userId: m.id, cond: condUsuario));
          },
        ),
      if (temPermissao(permissoes, 'administrativo.documentos'))
        _AcessoCard(
          icon: Icons.folder_copy_outlined,
          title: 'Documentos',
          subtitle: 'Arquivos do condomínio',
          color: Colors.deepPurple,
          onTap: () => _push(const PastasDocumentosCondominioPage()),
        ),
      if (temPermissao(permissoes, 'operacoes.reservas'))
        _AcessoCard(
          icon: Icons.calendar_month_outlined,
          title: 'Reservas',
          subtitle: 'Áreas e recursos',
          color: Colors.green,
          onTap: () => _push(const ReservasPage()),
        ),
    ];

    return AppLayout(
      scroll: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Olá, $nome 👋',
            style: TextStyle(
              fontSize: r.value(mobile: 22, tablet: 24, desktop: 24, wide: 24),
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: r.gapXs),
          Text(
            cond,
            style: TextStyle(fontSize: r.body, color: Colors.black54),
          ),
          SizedBox(height: r.gapXl),

          if (quickActions.isNotEmpty) ...[
            Text(
              'Ações rápidas',
              style: TextStyle(fontSize: r.body, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: r.gapSm),
            Row(
              children: [
                for (int i = 0; i < quickActions.length; i++) ...[
                  quickActions[i],
                  if (i != quickActions.length - 1) SizedBox(width: r.gapMd),
                ],
              ],
            ),
            SizedBox(height: r.gapLg),
          ],

          if (acessoRapido.isNotEmpty) ...[
            Text(
              'Acesso rápido',
              style: TextStyle(fontSize: r.body, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: r.gapSm),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: r.value(
                mobile: 2,
                tablet: 3,
                desktop: 4,
                wide: 4,
              ),
              mainAxisSpacing: r.gapMd,
              crossAxisSpacing: r.gapMd,
              childAspectRatio: r.value(
                mobile: 1.18,
                tablet: 1.25,
                desktop: 1.30,
                wide: 1.30,
              ),
              children: acessoRapido,
            ),
            SizedBox(height: r.gapMd),
          ],

          Container(
            width: double.infinity,
            padding: EdgeInsets.all(
              r.value(mobile: 14, tablet: 16, desktop: 16, wide: 16),
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black.withOpacity(0.06)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.pages_rounded,
                  color: Colors.deepPurple.withOpacity(0.85),
                ),
                SizedBox(width: r.gapSm),
                Expanded(
                  child: Text(
                    'Aba “Serviços” mostra tudo que você pode acessar no app.',
                    style: TextStyle(color: Colors.grey[700], fontSize: r.body),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: r.gapXl),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: r.value(mobile: 10, tablet: 12, desktop: 12, wide: 12),
            vertical: r.value(mobile: 14, tablet: 16, desktop: 16, wide: 16),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.deepPurple, Colors.deepPurpleAccent],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.18),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: r.value(mobile: 42, tablet: 46, desktop: 46, wide: 46),
                height: r.value(mobile: 42, tablet: 46, desktop: 46, wide: 46),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: r.value(mobile: 22, tablet: 24, desktop: 24, wide: 24),
                ),
              ),
              SizedBox(height: r.gapSm),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: r.small,
                  height: 1.05,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AcessoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _AcessoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(
            r.value(mobile: 14, tablet: 16, desktop: 16, wide: 16),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: r.value(
                      mobile: 70,
                      tablet: 76,
                      desktop: 76,
                      wide: 76,
                    ),
                    height: r.value(
                      mobile: 50,
                      tablet: 54,
                      desktop: 54,
                      wide: 54,
                    ),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      icon,
                      color: color,
                      size: r.value(
                        mobile: 26,
                        tablet: 28,
                        desktop: 28,
                        wide: 28,
                      ),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: r.body),
              ),
              SizedBox(height: r.gapXs),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: TextStyle(color: Colors.grey[700], fontSize: r.small),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
