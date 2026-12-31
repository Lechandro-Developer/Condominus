import 'package:flutter/material.dart';

class DialogPeriodoAssembleia {
  static Future<String?> abrir(
    BuildContext context, {
    required Set<String> periodosOcupados, // ex: {'manha'} ou {'manha','tarde'}
  }) {
    final manhaOcupada = periodosOcupados.contains('manha');
    final tardeOcupada = periodosOcupados.contains('tarde');

    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.black.withOpacity(0.06)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Escolha o período',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                _PeriodoTile(
                  titulo: 'Manhã',
                  subtitulo: '08:00 – 12:00',
                  icon: Icons.wb_sunny_outlined,
                  enabled: !manhaOcupada,
                  onTap: () => Navigator.pop(context, 'manha'),
                ),
                const SizedBox(height: 10),
                _PeriodoTile(
                  titulo: 'Tarde',
                  subtitulo: '13:00 – 17:00',
                  icon: Icons.wb_twilight_outlined,
                  enabled: !tardeOcupada,
                  onTap: () => Navigator.pop(context, 'tarde'),
                ),

                if (manhaOcupada && tardeOcupada) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Esse dia já está com os dois períodos reservados.',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PeriodoTile extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _PeriodoTile({
    required this.titulo,
    required this.subtitulo,
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: enabled ? onTap : null,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
          ),
          child: Row(
            children: [
              Icon(icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitulo,
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              Icon(
                enabled
                    ? Icons.chevron_right_rounded
                    : Icons.lock_outline_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
