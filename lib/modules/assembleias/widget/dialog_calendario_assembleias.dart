import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

/// Ex:
/// {
///   2026-02-03: {'manha'},
///   2026-02-10: {'manha','tarde'}
/// }
typedef PeriodosOcupadosLoader =
    Future<Map<DateTime, Set<String>>> Function(DateTime mes);

class DialogCalendarioAssembleias extends StatefulWidget {
  final PeriodosOcupadosLoader carregarPeriodosDoMes;
  final DateTime? initialFocusedDay;

  const DialogCalendarioAssembleias({
    super.key,
    required this.carregarPeriodosDoMes,
    this.initialFocusedDay,
  });

  static Future<DateTime?> abrir(
    BuildContext context, {
    required PeriodosOcupadosLoader carregarPeriodosDoMes,
    DateTime? initialFocusedDay,
  }) {
    return showDialog<DateTime>(
      context: context,
      builder: (_) => DialogCalendarioAssembleias(
        carregarPeriodosDoMes: carregarPeriodosDoMes,
        initialFocusedDay: initialFocusedDay,
      ),
    );
  }

  @override
  State<DialogCalendarioAssembleias> createState() =>
      _DialogCalendarioAssembleiasState();
}

class _DialogCalendarioAssembleiasState
    extends State<DialogCalendarioAssembleias> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  Map<DateTime, Set<String>> _ocupados = {};
  bool _loading = true;

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime get _amanha =>
      _dateOnly(DateTime.now().add(const Duration(days: 1)));

  @override
  void initState() {
    super.initState();
    // se initialFocusedDay for hoje/passado, começa em amanhã
    final initial = widget.initialFocusedDay ?? DateTime.now();
    _focusedDay = _dateOnly(initial).isBefore(_amanha) ? _amanha : initial;
    _carregarMes(_focusedDay);
  }

  Future<void> _carregarMes(DateTime dayInMonth) async {
    setState(() => _loading = true);

    final mes = DateTime(dayInMonth.year, dayInMonth.month, 1);
    final map = await widget.carregarPeriodosDoMes(mes);

    setState(() {
      // normaliza as chaves para dateOnly
      _ocupados = {for (final e in map.entries) _dateOnly(e.key): e.value};
      _loading = false;
    });
  }

  Set<String> _periodosDoDia(DateTime day) => _ocupados[_dateOnly(day)] ?? {};

  bool _diaTemAlgo(DateTime day) => _periodosDoDia(day).isNotEmpty;

  bool _diaLotado(DateTime day) {
    final set = _periodosDoDia(day);
    return set.contains('manha') && set.contains('tarde');
  }

  bool _diaValidoMinimo(DateTime day) {
    return !_dateOnly(day).isBefore(_amanha); // ✅ no mínimo amanhã
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Selecionar data'),
      content: SizedBox(
        width: double.maxFinite,
        child: _loading
            ? const Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: CircularProgressIndicator()),
              )
            : TableCalendar(
                // ✅ a partir de amanhã
                firstDay: _amanha,
                lastDay: _amanha.add(const Duration(days: 365)),
                focusedDay: _focusedDay,
                locale: 'pt_BR',
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                ),
                selectedDayPredicate: (day) =>
                    _selectedDay != null && isSameDay(_selectedDay, day),

                /// ✅ BLOQUEIA:
                /// - hoje/passado
                /// - dia lotado (manha+tarde)
                enabledDayPredicate: (day) =>
                    _diaValidoMinimo(day) && !_diaLotado(day),

                onPageChanged: (focusedDay) {
                  _focusedDay = focusedDay;
                  _carregarMes(focusedDay);
                },
                onDaySelected: (selectedDay, focusedDay) {
                  if (!_diaValidoMinimo(selectedDay) ||
                      _diaLotado(selectedDay)) {
                    return;
                  }

                  setState(() {
                    _selectedDay = selectedDay;
                    _focusedDay = focusedDay;
                  });

                  Navigator.of(context).pop(_dateOnly(selectedDay));
                },

                /// ✅ Marca dias que têm alguma assembleia
                /// - bolinha laranja: tem 1 período ocupado
                /// - bolinha vermelha: dia lotado (2 períodos)
                calendarBuilders: CalendarBuilders(
                  defaultBuilder: (context, day, focusedDay) {
                    final tem = _diaTemAlgo(day);
                    final lotado = _diaLotado(day);

                    return Container(
                      margin: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: tem ? Colors.orange.withOpacity(0.10) : null,
                        borderRadius: BorderRadius.circular(12),
                        border: tem
                            ? Border.all(
                                color: (lotado ? Colors.red : Colors.orange)
                                    .withOpacity(0.25),
                              )
                            : null,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Text('${day.day}'),
                          if (tem)
                            Positioned(
                              bottom: 6,
                              child: Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: lotado ? Colors.red : Colors.orange,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },

                  /// Dia desabilitado:
                  /// - hoje/passado (não deve aparecer por causa do firstDay)
                  /// - ou dia lotado
                  disabledBuilder: (context, day, focusedDay) {
                    final lotado = _diaLotado(day);

                    return Opacity(
                      opacity: 0.50,
                      child: Container(
                        margin: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: lotado ? Colors.red.withOpacity(0.10) : null,
                          borderRadius: BorderRadius.circular(12),
                          border: lotado
                              ? Border.all(color: Colors.red.withOpacity(0.25))
                              : null,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Text('${day.day}'),
                            if (lotado)
                              Positioned(
                                bottom: 6,
                                child: Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
