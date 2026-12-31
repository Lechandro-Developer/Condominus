import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<TimeOfDay?> showTimePicker5Min(BuildContext context, TimeOfDay initial) {
  final initialHour = initial.hour;
  final initialMinuteIndex = ((initial.minute ~/ 5).clamp(0, 11));

  int selectedHour = initialHour;
  int selectedMinute = initialMinuteIndex * 5;

  final hourController = FixedExtentScrollController(initialItem: initialHour);
  final minuteController = FixedExtentScrollController(
    initialItem: initialMinuteIndex,
  );

  String fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  return showModalBottomSheet<TimeOfDay>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: false,
    builder: (_) {
      return SafeArea(
        child: StatefulBuilder(
          builder: (context, setModalState) {
            final current = TimeOfDay(
              hour: selectedHour,
              minute: selectedMinute,
            );

            void setHour(int h) {
              selectedHour = h;
              HapticFeedback.selectionClick();
              setModalState(() {});
            }

            void setMinuteIndex(int i) {
              selectedMinute = i * 5;
              HapticFeedback.selectionClick();
              setModalState(() {});
            }

            Widget wheelFadeMask({required Widget child}) {
              // dá aquele “fade” no topo/baixo igual iOS
              return ShaderMask(
                shaderCallback: (rect) {
                  return const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black,
                      Colors.black,
                      Colors.transparent,
                    ],
                    stops: [0.0, 0.18, 0.82, 1.0],
                  ).createShader(rect);
                },
                blendMode: BlendMode.dstIn,
                child: child,
              );
            }

            return Container(
              height: 380,
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.14),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Grab handle
                  Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Header
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.deepPurple.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.access_time_rounded,
                          color: Colors.deepPurple,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Selecionar horário',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Minutos em passos de 5',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.black54,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          fmt(current),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Labels
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Hora',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.black.withOpacity(0.55),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Min',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.black.withOpacity(0.55),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Expanded(
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Faixa de seleção (igual iOS)
                        Container(
                          height: 56,
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.deepPurple.withOpacity(0.14),
                            ),
                          ),
                        ),

                        Row(
                          children: [
                            // HORAS
                            Expanded(
                              child: wheelFadeMask(
                                child: ListWheelScrollView.useDelegate(
                                  controller: hourController,
                                  itemExtent: 56,
                                  physics: const FixedExtentScrollPhysics(),
                                  useMagnifier: true,
                                  magnification: 1.18,
                                  overAndUnderCenterOpacity: 0.35,
                                  onSelectedItemChanged: setHour,
                                  childDelegate: ListWheelChildBuilderDelegate(
                                    childCount: 24,
                                    builder: (context, i) {
                                      final isSelected = i == selectedHour;
                                      return Center(
                                        child: Text(
                                          i.toString().padLeft(2, '0'),
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: isSelected
                                                ? FontWeight.w900
                                                : FontWeight.w700,
                                            color: isSelected
                                                ? Colors.deepPurple
                                                : Colors.black45,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),

                            // MINUTOS (5 em 5)
                            Expanded(
                              child: wheelFadeMask(
                                child: ListWheelScrollView.useDelegate(
                                  controller: minuteController,
                                  itemExtent: 56,
                                  physics: const FixedExtentScrollPhysics(),
                                  useMagnifier: true,
                                  magnification: 1.18,
                                  overAndUnderCenterOpacity: 0.35,
                                  onSelectedItemChanged: setMinuteIndex,
                                  childDelegate: ListWheelChildBuilderDelegate(
                                    childCount: 12, // 00..55
                                    builder: (context, i) {
                                      final value = i * 5;
                                      final isSelected =
                                          value == selectedMinute;
                                      return Center(
                                        child: Text(
                                          value.toString().padLeft(2, '0'),
                                          style: TextStyle(
                                            fontSize: 22,
                                            fontWeight: isSelected
                                                ? FontWeight.w900
                                                : FontWeight.w700,
                                            color: isSelected
                                                ? Colors.deepPurple
                                                : Colors.black45,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Actions
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            side: BorderSide(
                              color: Colors.black.withOpacity(0.10),
                            ),
                          ),
                          child: const Text(
                            'Cancelar',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(
                              context,
                              TimeOfDay(
                                hour: selectedHour,
                                minute: selectedMinute,
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Confirmar',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      );
    },
  );
}
