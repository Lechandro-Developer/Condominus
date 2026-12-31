import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/assembleias/pages/assembleias_page.dart';
import 'package:projeto_condomin/modules/avisos/pages/avisos_page.dart';
import 'package:projeto_condomin/modules/manutencoes/pages/manutencoes_sindico_page.dart';
import 'package:projeto_condomin/modules/reclamacoes/pages/sindico/reclamacoes_sindico_page.dart';
import 'package:projeto_condomin/modules/reservas/pages/reservas_page.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../services/pendencias_service.dart';

class PendenciasPage extends StatefulWidget {
  const PendenciasPage({super.key});

  @override
  State<PendenciasPage> createState() => _PendenciasPageState();
}

class _PendenciasPageState extends State<PendenciasPage> {
  String? _cond;
  bool _carregando = true;

  final _service = PendenciasService();

  @override
  void initState() {
    super.initState();
    _carregarCond();
  }

  Future<void> _carregarCond() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _carregando = false);
      return;
    }

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final cond = doc.data()?['cond']?.toString();

    if (!mounted) return;
    setState(() {
      _cond = cond;
      _carregando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_cond == null || _cond!.trim().isEmpty) {
      return Scaffold(
        appBar: const AppBarPadrao(titleWidget: Text('Pendências')),
        body: Center(
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F7FB),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.black.withOpacity(0.06)),
            ),
            child: const Text(
              'Não foi possível identificar o condomínio do usuário.',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      );
    }

    final cond = _cond!.trim();

    return Scaffold(
      appBar: const AppBarPadrao(titleWidget: Text('Pendências')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
          children: [
            AppAnimations.fadeSlide(index: 0, child: _heroTotal(cond)),
            const SizedBox(height: 14),
            AppAnimations.fadeSlide(index: 1, child: _listaPendencias(cond)),
          ],
        ),
      ),
    );
  }

  Widget _heroTotal(String cond) {
    return StreamBuilder<int>(
      stream: _service.pendenciasDoDiaStream(cond: cond),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _HeroCard(
            title: 'Pendências de hoje',
            subtitle: 'Não foi possível carregar.',
            value: '--',
            icon: Icons.assignment_late_outlined,
            color: Colors.deepPurple,
          );
        }

        final total = snapshot.data;

        if (total == null) {
          return _HeroCard(
            title: 'Pendências de hoje',
            subtitle: 'Carregando…',
            value: '…',
            icon: Icons.assignment_late_outlined,
            color: Colors.deepPurple,
          );
        }

        return _HeroCard(
          title: 'Pendências de hoje',
          subtitle: total == 0
              ? 'Nenhuma pendência para hoje 🎉'
              : 'Toque para abrir os itens e resolver.',
          value: '$total',
          icon: Icons.assignment_late_outlined,
          color: Colors.deepPurple,
        );
      },
    );
  }

  Widget _listaPendencias(String cond) {
    return Column(
      children: [
        _PendenciaItem(
          index: 0,
          icon: Icons.report_problem_outlined,
          color: Colors.red,
          titulo: 'Reclamações abertas',
          stream: _service.debugReclamacoesAbertasStream(cond: cond),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ReclamacoesSindicoPage()),
          ),
        ),
        const SizedBox(height: 10),
        _PendenciaItem(
          index: 1,
          icon: Icons.handyman_outlined,
          color: Colors.orange,
          titulo: 'Manutenções em andamento',
          stream: _service.debugManutencoesAbertasStream(cond: cond),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ManutencoesSindicoPage()),
          ),
        ),
        const SizedBox(height: 10),
        _PendenciaItem(
          index: 2,
          icon: Icons.campaign_outlined,
          color: Colors.blue,
          titulo: 'Avisos vencendo hoje',
          stream: _service.debugAvisosVencendoStream(cond: cond),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AvisosPage()),
          ),
        ),
        const SizedBox(height: 10),
        _PendenciaItem(
          index: 3,
          icon: Icons.groups_2_outlined,
          color: Colors.deepPurple,
          titulo: 'Assembleias hoje',
          stream: _service.debugAssembleiasHojeStream(cond: cond),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AssembleiasPage()),
          ),
        ),
        const SizedBox(height: 10),
        _PendenciaItem(
          index: 4,
          icon: Icons.calendar_month_outlined,
          color: Colors.green,
          titulo: 'Reservas de hoje',
          stream: _service.debugReservasHojeStream(cond: cond),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ReservasPage()),
          ),
        ),
      ],
    );
  }
}

/// =========================================================
/// UI COMPONENTS
/// =========================================================

class _HeroCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String value;
  final IconData icon;
  final Color color;

  const _HeroCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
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
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withOpacity(0.18)),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.black.withOpacity(0.6),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _PendenciaItem extends StatelessWidget {
  final int index;
  final IconData icon;
  final Color color;
  final String titulo;
  final Stream<int> stream;
  final VoidCallback onTap;

  const _PendenciaItem({
    required this.index,
    required this.icon,
    required this.color,
    required this.titulo,
    required this.stream,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: stream,
      builder: (context, snapshot) {
        final total = snapshot.data ?? 0;

        if (!snapshot.hasData) {
          return AppAnimations.fadeSlide(
            index: index,
            child: _tile(context, loading: true, total: 0),
          );
        }

        if (total == 0) return const SizedBox();

        return AppAnimations.fadeSlide(
          index: index,
          child: _tile(context, loading: false, total: total),
        );
      },
    );
  }

  Widget _tile(
    BuildContext context, {
    required bool loading,
    required int total,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: loading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withOpacity(0.18)),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                titulo,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14.5,
                ),
              ),
            ),
            if (loading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F7FB),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.black.withOpacity(0.06)),
                ),
                child: Text(
                  '$total',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.black.withOpacity(0.45),
            ),
          ],
        ),
      ),
    );
  }
}
