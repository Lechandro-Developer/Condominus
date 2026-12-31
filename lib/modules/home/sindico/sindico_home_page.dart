import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/auth/permissoes.dart';
import 'package:projeto_condomin/modules/avisos/models/aviso_model.dart';
import 'package:projeto_condomin/modules/avisos/pages/avisos_page.dart';
import 'package:projeto_condomin/modules/avisos/pages/criar_avisos_page.dart';
import 'package:projeto_condomin/modules/avisos/services/aviso_service.dart';
import 'package:projeto_condomin/modules/manutencoes/models/manutencao_model.dart';
import 'package:projeto_condomin/modules/manutencoes/pages/criar_manutencao.dart';
import 'package:projeto_condomin/modules/manutencoes/pages/manutencoes_sindico_page.dart';
import 'package:projeto_condomin/modules/manutencoes/services/manutencao_service.dart';
import 'package:projeto_condomin/modules/moradores/moradores_page.dart';
import 'package:projeto_condomin/modules/pendencias/pages/pendencias_page.dart';
import 'package:projeto_condomin/modules/pendencias/services/pendencias_service.dart';
import 'package:projeto_condomin/modules/reservas/pages/reservas_page.dart';
import 'package:projeto_condomin/modules/reservas/services/reserva_service.dart';
import 'package:projeto_condomin/modules/visitantes/pages/visitantes_page.dart';
import 'package:projeto_condomin/shared/widgets/formatadores/text_formatters.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/app_layout.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/responsive.dart';

class SindicoHomePage extends StatefulWidget {
  final Map<String, dynamic>? permissoes;

  const SindicoHomePage({super.key, this.permissoes});

  @override
  State<SindicoHomePage> createState() => _SindicoHomePageState();
}

class _SindicoHomePageState extends State<SindicoHomePage> {
  static const roxoApp = Color(0xFF5B2EFF);

  String nomeUsuario = '';
  String condUsuario = '';

  @override
  void initState() {
    super.initState();
    buscarDadosUsuario();
  }

  Future<void> buscarDadosUsuario() async {
    final usuarioLogado = FirebaseAuth.instance.currentUser;
    if (usuarioLogado == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(usuarioLogado.uid)
          .get();

      if (!mounted) return;

      if (doc.exists) {
        final data = doc.data() ?? <String, dynamic>{};
        setState(() {
          nomeUsuario = AppTextFormatters.primeiroNome(
            data['nome'] ?? '',
          ).toString();
          condUsuario = (data['cond'] ?? '').toString();
        });
      }
    } catch (_) {}
  }

  void _push(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);
    final permissoes = widget.permissoes;

    final nome = nomeUsuario.trim().isEmpty ? 'Síndico' : nomeUsuario.trim();
    final cond = condUsuario.trim().isEmpty ? '—' : condUsuario.trim();

    final quickActions = <_QuickActionData>[
      if (temPermissao(permissoes, 'comunicacao.avisos'))
        _QuickActionData(
          Icons.add_alert_rounded,
          'Criar aviso',
          () => _push(const CriarAvisoPage()),
        ),
      if (temPermissao(permissoes, 'operacoes.manutencoes'))
        _QuickActionData(
          Icons.build_circle_rounded,
          'Reparos',
          () => _push(const CriarManutencaoPage()),
        ),
      if (temPermissao(permissoes, 'portaria.moradores'))
        _QuickActionData(
          Icons.people_alt_rounded,
          'Moradores',
          () => _push(const MoradoresPage()),
        ),
      if (temPermissao(permissoes, 'portaria.visitantes'))
        _QuickActionData(
          Icons.vpn_key_rounded,
          'Visitantes',
          () => _push(const VisitantesPage()),
        ),
    ];

    final acessoRapido = <Widget>[
      _AcessoCard(
        icon: Icons.warning_amber_rounded,
        title: 'Pendências',
        subtitleWidget: StreamBuilder<int>(
          stream: PendenciasService().pendenciasDoDiaStreamPorUser(),
          builder: (context, snapshot) {
            final total = snapshot.data ?? 0;
            final texto = total == 0 ? 'Tudo em dia' : '$total hoje';
            return Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.grey[700], fontSize: r.small),
            );
          },
        ),
        color: Colors.blue,
        onTap: () => _push(const PendenciasPage()),
      ),
      if (temPermissao(permissoes, 'comunicacao.avisos'))
        _AcessoCard(
          icon: Icons.campaign_outlined,
          title: 'Avisos',
          subtitleWidget: StreamBuilder<List<AvisoModel>>(
            stream: AvisoService.buscarAvisosContador(),
            builder: (context, snapshot) {
              final total = snapshot.data?.length ?? 0;
              final texto = total == 0 ? 'Sem avisos' : '$total hoje';
              return Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[700], fontSize: r.small),
              );
            },
          ),
          color: Colors.orange,
          onTap: () => _push(AvisosPage()),
        ),
      if (temPermissao(permissoes, 'operacoes.manutencoes'))
        _AcessoCard(
          icon: Icons.build_outlined,
          title: 'Manutenções',
          subtitleWidget: StreamBuilder<List<ManutencaoModel>>(
            stream: ManutencaoService.contarManutencoes(),
            builder: (context, snapshot) {
              final total = snapshot.data?.length ?? 0;
              final texto = total == 0 ? 'Sem chamados' : '$total hoje';
              return Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[700], fontSize: r.small),
              );
            },
          ),
          color: Colors.redAccent,
          onTap: () => _push(const ManutencoesSindicoPage()),
        ),
      if (temPermissao(permissoes, 'operacoes.reservas'))
        _AcessoCard(
          icon: Icons.calendar_month_outlined,
          title: 'Reservas',
          subtitleWidget: StreamBuilder<int>(
            stream: ReservaService().quantidadeReservasDoDiaStreamPorUser(),
            builder: (context, snapshot) {
              final total = snapshot.data ?? 0;
              final texto = total == 0 ? 'Nenhuma hoje' : '$total hoje';
              return Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[700], fontSize: r.small),
              );
            },
          ),
          color: roxoApp,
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
            _QuickActionsSection(items: quickActions),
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
              crossAxisCount: r.gridCols,
              mainAxisSpacing: r.gapMd,
              crossAxisSpacing: r.gapMd,
              childAspectRatio: r.gridChildAspectRatio,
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
                    'Aba “Gestão” mostra tudo que você pode acessar no app.',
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

class _QuickActionsSection extends StatelessWidget {
  final List<_QuickActionData> items;

  const _QuickActionsSection({required this.items});

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    if (items.isEmpty) return const SizedBox.shrink();

    if (r.isMobile) {
      const h = 100.0;
      return SizedBox(
        height: h,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: items.length,
          separatorBuilder: (_, __) => SizedBox(width: r.gapMd),
          itemBuilder: (_, i) {
            return SizedBox(
              width: 100,
              child: _QuickActionButton(
                icon: items[i].icon,
                label: items[i].label,
                onTap: items[i].onTap,
                compact: true,
              ),
            );
          },
        ),
      );
    }

    return Row(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          Expanded(
            child: _QuickActionButton(
              icon: items[i].icon,
              label: items[i].label,
              onTap: items[i].onTap,
              compact: false,
            ),
          ),
          if (i != items.length - 1) SizedBox(width: r.gapMd),
        ],
      ],
    );
  }
}

class _QuickActionData {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  _QuickActionData(this.icon, this.label, this.onTap);
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool compact;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    final padH = compact ? 8.0 : 10.0;
    final padV = compact ? 10.0 : 12.0;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.deepPurple, Colors.deepPurpleAccent],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: compact ? 40 : 44,
                height: compact ? 40 : 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: compact ? 22 : 24),
              ),
              SizedBox(height: compact ? 8 : 10),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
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
  final Widget subtitleWidget;
  final Color color;
  final VoidCallback onTap;

  const _AcessoCard({
    required this.icon,
    required this.title,
    required this.subtitleWidget,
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
              Container(
                width: r.value(mobile: 62, tablet: 72, desktop: 72, wide: 72),
                height: r.value(mobile: 56, tablet: 62, desktop: 62, wide: 62),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: r.value(mobile: 28, tablet: 30, desktop: 30, wide: 30),
                ),
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: r.body),
              ),
              SizedBox(height: r.gapXs),
              subtitleWidget,
            ],
          ),
        ),
      ),
    );
  }
}
