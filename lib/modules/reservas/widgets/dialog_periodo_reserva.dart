import 'package:flutter/material.dart';

class DialogPeriodoReserva {
  static Future<Map<String, String>?> abrir(
    BuildContext context, {
    required List<Map<String, String>> periodosDisponiveis,
    required Set<String> periodosOcupados,
  }) {
    final int total = periodosDisponiveis.length;
    final int ocupados = periodosDisponiveis
        .where((p) => periodosOcupados.contains((p['inicio'] ?? '').trim()))
        .length;
    final int livres = total - ocupados;

    String resumo;
    if (total == 0) {
      resumo = 'Nenhum período configurado para este recurso.';
    } else if (ocupados == 0) {
      resumo = 'Todos os horários deste dia estão livres.';
    } else if (livres == 0) {
      resumo = 'Esse dia já está com todos os períodos reservados.';
    } else {
      resumo =
          'Esse dia já possui reserva. Estão liberados apenas $livres horário${livres == 1 ? '' : 's'}.';
    }

    return showModalBottomSheet<Map<String, String>>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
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
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ocupados == 0
                        ? Colors.green.withOpacity(0.08)
                        : livres == 0
                        ? Colors.red.withOpacity(0.08)
                        : Colors.orange.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: ocupados == 0
                          ? Colors.green.withOpacity(0.18)
                          : livres == 0
                          ? Colors.red.withOpacity(0.18)
                          : Colors.orange.withOpacity(0.18),
                    ),
                  ),
                  child: Text(
                    resumo,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: ocupados == 0
                          ? Colors.green.shade700
                          : livres == 0
                          ? Colors.red.shade700
                          : Colors.orange.shade800,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ...periodosDisponiveis.map((p) {
                  final ini = (p['inicio'] ?? '').trim();
                  final fim = (p['fim'] ?? '').trim();
                  final ocupado = periodosOcupados.contains(ini);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _PeriodoTile(
                      titulo: 'Período $ini → $fim',
                      subtitulo: ocupado
                          ? 'Já reservado'
                          : 'Disponível para reservar',
                      icon: Icons.access_time_rounded,
                      enabled: !ocupado,
                      onTap: () => Navigator.pop(context, p),
                    ),
                  );
                }),

                if (livres == 0 && total > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Nenhum horário está liberado neste dia.',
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
