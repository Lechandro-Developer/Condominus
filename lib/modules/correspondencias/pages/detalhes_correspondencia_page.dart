import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/models/users_model.dart';
import 'package:projeto_condomin/modules/correspondencias/models/correspondencia_model.dart';
import 'package:projeto_condomin/modules/correspondencias/services/correspondencia_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class DetalhesCorrespondenciaPage extends StatelessWidget {
  final CorrespondenciaModel correspondencia;
  final UsersModel usuarioLogado;

  const DetalhesCorrespondenciaPage({
    super.key,
    required this.correspondencia,
    required this.usuarioLogado,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = CorrespondenciasService();

    final isPorteiro = usuarioLogado.role == 'porteiro';
    final isSindico = usuarioLogado.role == 'sindico';

    final statusText = _formatStatus(correspondencia.status);
    final statusColor = _statusColor(correspondencia.status);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: const AppBarPadrao(
        titulo: 'Detalhes',
        titleWidget: Text('Detalhes'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAnimations.fadeSlide(
                index: 0,
                beginOffset: const Offset(0, 0.10),
                child: _HeroHeader(
                  title: 'Correspondência',
                  subtitle: [
                    correspondencia.moradorNome,
                    if ((correspondencia.bloco ?? '').trim().isNotEmpty)
                      'Bloco ${correspondencia.bloco}',
                    if ((correspondencia.apartamento ?? '').trim().isNotEmpty)
                      'Apto ${correspondencia.apartamento}',
                  ].join(' • '),
                  statusText: statusText,
                  statusColor: statusColor,
                ),
              ),
              const SizedBox(height: 14),

              AppAnimations.fadeSlide(
                index: 1,
                child: _SectionCard(
                  title: 'Informações',
                  icon: Icons.info_outline,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _InfoRow(
                        icon: Icons.person_outline,
                        label: 'Morador',
                        value: correspondencia.moradorNome,
                      ),
                      const SizedBox(height: 10),
                      if ((correspondencia.bloco ?? '').trim().isNotEmpty) ...[
                        _InfoRow(
                          icon: Icons.apartment_outlined,
                          label: 'Bloco',
                          value: correspondencia.bloco!,
                        ),
                        const SizedBox(height: 10),
                      ],
                      _InfoRow(
                        icon: Icons.apartment_outlined,
                        label: 'Apartamento',
                        value: correspondencia.apartamento ?? '-',
                      ),

                      const SizedBox(height: 10),
                      _InfoRow(
                        icon: Icons.calendar_today_outlined,
                        label: 'Criada em',
                        value: _formatarData(correspondencia.criadoEm),
                      ),

                      if (correspondencia.status == 'entregue' &&
                          correspondencia.entreguePorNome != null) ...[
                        const SizedBox(height: 10),
                        _InfoRow(
                          icon: Icons.verified_user_outlined,
                          label: 'Entregue por',
                          value: correspondencia.entreguePorNome!,
                        ),
                        if (correspondencia.entregueEm != null) ...[
                          const SizedBox(height: 10),
                          _InfoRow(
                            icon: Icons.schedule_outlined,
                            label: 'Entregue em',
                            value: _formatarData(correspondencia.entregueEm!),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              AppAnimations.fadeSlide(
                index: 2,
                child: _SectionCard(
                  title: 'Descrição',
                  icon: Icons.description_outlined,
                  child: Text(
                    (correspondencia.descricao.trim().isEmpty)
                        ? 'Sem descrição.'
                        : correspondencia.descricao,
                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.35),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              if (usuarioLogado.role != 'morador')
                AppAnimations.fadeSlide(
                  index: 3,
                  child: _SectionCard(
                    title: 'Ações',
                    icon: Icons.flash_on_outlined,
                    child: Column(
                      children: [
                        if (correspondencia.status != 'pendente') ...[
                          const _InfoBanner(
                            icon: Icons.check_circle_outline,
                            text:
                                'Essa correspondência já foi marcada como entregue.',
                          ),
                        ] else if (!isPorteiro && !isSindico) ...[
                          const _InfoBanner(
                            icon: Icons.lock_outline,
                            text:
                                'Somente porteiro ou síndico pode marcar como entregue.',
                          ),
                        ] else ...[
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.verified_rounded),
                              label: const Text('Marcar como entregue'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepPurple,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                  horizontal: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () async {
                                final ok = await _confirmarDialog(context);
                                if (!ok) return;

                                try {
                                  await service.marcarComoEntregue(
                                    id: correspondencia.id,
                                    userId: usuarioLogado.id,
                                    userNome: usuarioLogado.nome,
                                  );

                                  if (!context.mounted) return;
                                  Navigator.pop(context, true);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Marcado como entregue!'),
                                    ),
                                  );
                                } catch (e) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Não foi possível atualizar: $e',
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _confirmarDialog(BuildContext context) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirmar entrega'),
        content: const Text(
          'Confirmar que a correspondência foi entregue ao morador?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pendente':
        return Colors.orange;
      case 'entregue':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'pendente':
        return 'Pendente';
      case 'entregue':
        return 'Entregue';
      default:
        return 'Indefinido';
    }
  }
}

class _HeroHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String statusText;
  final Color statusColor;

  const _HeroHeader({
    required this.title,
    required this.subtitle,
    required this.statusText,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _StatusPill(text: statusText, color: statusColor),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 18,
                color: Colors.grey.shade700,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  subtitle,
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ),
            ],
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Colors.grey.shade700),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(color: Colors.grey.shade700, fontSize: 12.5);
    final valueStyle = const TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 14.5,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade700),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: labelStyle),
              const SizedBox(height: 2),
              Text(value, style: valueStyle),
            ],
          ),
        ),
      ],
    );
  }
}

String _formatarData(Timestamp timestamp) {
  final date = timestamp.toDate();
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year} '
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}

class _InfoBanner extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoBanner({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.grey.shade700),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Colors.grey.shade800, height: 1.2),
            ),
          ),
        ],
      ),
    );
  }
}
