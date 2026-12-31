import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

typedef OcupadosLoader =
    Future<Map<DateTime, Set<String>>> Function(DateTime mes);

class DialogCalendarioReservas extends StatefulWidget {
  final OcupadosLoader carregarOcupadosDoMes;
  final DateTime? initialFocusedDay;
  final bool diaTodo;
  final List<String> iniciosPeriodos;
  final bool modoFeriados;

  const DialogCalendarioReservas({
    super.key,
    required this.carregarOcupadosDoMes,
    required this.diaTodo,
    required this.iniciosPeriodos,
    this.initialFocusedDay,
    this.modoFeriados = false,
  });

  static Future<dynamic> abrir(
    BuildContext context, {
    required OcupadosLoader carregarOcupadosDoMes,
    required bool diaTodo,
    required List<String> iniciosPeriodos,
    DateTime? initialFocusedDay,
    bool modoFeriados = false,
  }) {
    return showDialog(
      context: context,
      builder: (_) => DialogCalendarioReservas(
        carregarOcupadosDoMes: carregarOcupadosDoMes,
        diaTodo: diaTodo,
        iniciosPeriodos: iniciosPeriodos,
        initialFocusedDay: initialFocusedDay,
        modoFeriados: modoFeriados,
      ),
    );
  }

  @override
  State<DialogCalendarioReservas> createState() =>
      _DialogCalendarioReservasState();
}

class _DialogCalendarioReservasState extends State<DialogCalendarioReservas> {
  DateTime _focusedDay = DateTime.now();
  final Set<DateTime> _selectedDays = {};

  Map<DateTime, Set<String>> _ocupados = {};
  bool _loading = true;
  bool _primeiroCarregamento = true;

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  DateTime get _hoje => _dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();

    final initial = widget.initialFocusedDay ?? DateTime.now();

    _focusedDay = _dateOnly(initial).isBefore(_hoje)
        ? _hoje
        : _dateOnly(initial);

    _carregarMes(_focusedDay, inicial: true);
  }

  Future<void> _carregarMes(DateTime dayInMonth, {bool inicial = false}) async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      if (inicial) _primeiroCarregamento = true;
    });

    final mes = DateTime(dayInMonth.year, dayInMonth.month, 1);
    final map = await widget.carregarOcupadosDoMes(mes);

    if (!mounted) return;

    setState(() {
      _ocupados = {for (final e in map.entries) _dateOnly(e.key): e.value};

      if (widget.modoFeriados) {
        _selectedDays.clear();
        _selectedDays.addAll(_ocupados.keys);
      }

      _loading = false;
      _primeiroCarregamento = false;
    });
  }

  Set<String> _setDia(DateTime day) => _ocupados[_dateOnly(day)] ?? {};

  bool _diaValidoMinimo(DateTime day) => !_dateOnly(day).isBefore(_hoje);

  bool _diaTemReservaDiaInteiro(DateTime day) {
    final set = _setDia(day);
    return set.contains('dia');
  }

  bool _diaTemReservaParcial(DateTime day) {
    if (widget.diaTodo) return false;

    final set = _setDia(day);
    if (set.isEmpty) return false;
    if (set.contains('dia')) return false;

    return set.any((e) => widget.iniciosPeriodos.contains(e));
  }

  bool _diaLotado(DateTime day) {
    final set = _setDia(day);

    if (widget.diaTodo) return set.contains('dia');

    if (set.contains('dia')) return true;
    if (widget.iniciosPeriodos.isEmpty) return false;

    return widget.iniciosPeriodos.every(set.contains);
  }

  int _qtdDisponiveis(DateTime day) {
    if (widget.diaTodo) {
      return _diaLotado(day) ? 0 : 1;
    }

    final set = _setDia(day);
    if (set.contains('dia')) return 0;

    final ocupados = widget.iniciosPeriodos.where(set.contains).length;
    final disponiveis = widget.iniciosPeriodos.length - ocupados;
    return disponiveis < 0 ? 0 : disponiveis;
  }

  bool _isSelecionado(DateTime day) {
    final d = _dateOnly(day);
    return _selectedDays.any((e) => isSameDay(e, d));
  }

  void _toggleDia(DateTime day) {
    final d = _dateOnly(day);

    setState(() {
      if (_isSelecionado(d)) {
        _selectedDays.removeWhere((e) => isSameDay(e, d));
      } else {
        _selectedDays.add(d);
      }
    });
  }

  Widget _buildDayCell(
    DateTime day, {
    bool selected = false,
    bool outside = false,
  }) {
    final bloqueado = _diaLotado(day);
    final parcial = _diaTemReservaParcial(day);
    final bloqueioDiaTodo = _diaTemReservaDiaInteiro(day);
    final disponiveis = _qtdDisponiveis(day);

    Color? bg;
    Color border = Colors.transparent;
    Color textColor = outside ? Colors.grey.shade400 : Colors.black87;
    String? badge;

    if (selected) {
      bg = Colors.deepPurple;
      textColor = Colors.white;
      border = Colors.deepPurple;
    } else if (bloqueioDiaTodo || bloqueado) {
      bg = Colors.red.withOpacity(0.14);
      border = Colors.red.withOpacity(0.22);
      textColor = Colors.red.shade700;
      badge = widget.diaTodo || bloqueioDiaTodo ? 'Bloqueado' : 'Lotado';
    } else if (parcial) {
      bg = Colors.orange.withOpacity(0.14);
      border = Colors.orange.withOpacity(0.22);
      textColor = Colors.orange.shade800;
      badge = '$disponiveis livre${disponiveis == 1 ? '' : 's'}';
    }

    return Container(
      margin: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Stack(
        children: [
          Center(
            child: Text(
              '${day.day}',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          if (badge != null && !selected)
            Positioned(
              right: 2,
              left: 2,
              bottom: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                decoration: BoxDecoration(
                  color: bloqueado || bloqueioDiaTodo
                      ? Colors.red.withOpacity(0.16)
                      : Colors.orange.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  badge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 7.2,
                    fontWeight: FontWeight.w800,
                    color: bloqueado || bloqueioDiaTodo
                        ? Colors.red.shade700
                        : Colors.orange.shade800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _legendaItem({required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color.withOpacity(0.18),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color.withOpacity(0.24)),
          ),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade800,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarioConteudo(BoxConstraints constraints) {
    final media = MediaQuery.of(context);
    final alturaTela = media.size.height;
    final larguraTela = media.size.width;
    final isTelaPequena = alturaTela < 760 || larguraTela < 380;

    final rowHeight = isTelaPequena ? 34.0 : 38.0;
    final daysOfWeekHeight = isTelaPequena ? 18.0 : 22.0;
    final headerPadding = isTelaPequena ? 4.0 : 6.0;
    final alturaCalendario = widget.modoFeriados
        ? (isTelaPequena ? 286.0 : 320.0)
        : (isTelaPequena ? 276.0 : 306.0);

    final maxAlturaDialogo = alturaTela * 0.78;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: constraints.maxWidth,
        maxHeight: maxAlturaDialogo,
      ),
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: alturaCalendario,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: _loading,
                      child: Opacity(
                        opacity: _loading && !_primeiroCarregamento ? 0.72 : 1,
                        child: TableCalendar(
                          firstDay: _hoje,
                          lastDay: _hoje.add(const Duration(days: 365)),
                          focusedDay: _focusedDay,
                          locale: 'pt_BR',
                          rowHeight: rowHeight,
                          daysOfWeekHeight: daysOfWeekHeight,
                          headerStyle: HeaderStyle(
                            formatButtonVisible: false,
                            titleCentered: true,
                            headerPadding: EdgeInsets.symmetric(
                              vertical: headerPadding,
                            ),
                            titleTextStyle: TextStyle(
                              fontSize: isTelaPequena ? 13.5 : 15,
                              fontWeight: FontWeight.w700,
                            ),
                            leftChevronMargin: EdgeInsets.zero,
                            rightChevronMargin: EdgeInsets.zero,
                            leftChevronPadding: const EdgeInsets.all(6),
                            rightChevronPadding: const EdgeInsets.all(6),
                          ),
                          daysOfWeekStyle: DaysOfWeekStyle(
                            weekdayStyle: TextStyle(
                              fontSize: isTelaPequena ? 11 : 12,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                            weekendStyle: TextStyle(
                              fontSize: isTelaPequena ? 11 : 12,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          calendarStyle: const CalendarStyle(
                            outsideDaysVisible: true,
                            cellMargin: EdgeInsets.zero,
                            cellPadding: EdgeInsets.zero,
                          ),
                          selectedDayPredicate: _isSelecionado,
                          enabledDayPredicate: (day) {
                            if (widget.modoFeriados) return true;
                            return _diaValidoMinimo(day) && !_diaLotado(day);
                          },
                          onPageChanged: (focusedDay) {
                            final novoFoco = _dateOnly(focusedDay);

                            setState(() {
                              _focusedDay = novoFoco;
                            });

                            _carregarMes(novoFoco);
                          },
                          onDaySelected: (selectedDay, focusedDay) {
                            final d = _dateOnly(selectedDay);

                            if (widget.modoFeriados) {
                              _toggleDia(d);
                              setState(() {
                                _focusedDay = _dateOnly(focusedDay);
                              });
                              return;
                            }

                            if (!_diaValidoMinimo(d) || _diaLotado(d)) return;

                            setState(() {
                              _selectedDays.clear();
                              _selectedDays.add(d);
                              _focusedDay = d;
                            });

                            Navigator.pop(context, d);
                          },
                          calendarBuilders: CalendarBuilders(
                            defaultBuilder: (context, day, focusedDay) {
                              return _buildDayCell(day);
                            },
                            todayBuilder: (context, day, focusedDay) {
                              return _buildDayCell(day);
                            },
                            outsideBuilder: (context, day, focusedDay) {
                              return _buildDayCell(day, outside: true);
                            },
                            selectedBuilder: (context, day, focusedDay) {
                              return _buildDayCell(day, selected: true);
                            },
                            disabledBuilder: (context, day, focusedDay) {
                              return _buildDayCell(day);
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_primeiroCarregamento && _loading)
                    const Positioned.fill(
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (!_primeiroCarregamento && _loading)
                    Positioned.fill(
                      child: Container(
                        color: Colors.white.withOpacity(0.35),
                        alignment: Alignment.center,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.black.withOpacity(0.06),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Carregando mês...',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (!widget.modoFeriados) ...[
              SizedBox(height: isTelaPequena ? 6 : 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    _legendaItem(
                      color: Colors.red,
                      label: 'Dia bloqueado / lotado',
                    ),
                    if (!widget.diaTodo)
                      _legendaItem(
                        color: Colors.orange,
                        label: 'Reserva parcial',
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isTelaPequena = media.size.height < 760 || media.size.width < 380;

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return AlertDialog(
            insetPadding: EdgeInsets.symmetric(
              horizontal: isTelaPequena ? 10 : 16,
              vertical: isTelaPequena ? 12 : 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Text(
              widget.modoFeriados ? 'Selecionar feriados' : 'Selecionar data',
              style: TextStyle(
                fontSize: isTelaPequena ? 16 : 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            titlePadding: EdgeInsets.fromLTRB(
              isTelaPequena ? 14 : 20,
              isTelaPequena ? 14 : 18,
              isTelaPequena ? 14 : 20,
              8,
            ),
            contentPadding: EdgeInsets.fromLTRB(
              isTelaPequena ? 12 : 16,
              4,
              isTelaPequena ? 12 : 16,
              8,
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: _buildCalendarioConteudo(constraints),
            ),
            actionsPadding: EdgeInsets.fromLTRB(
              12,
              0,
              12,
              isTelaPequena ? 8 : 12,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, null),
                child: const Text('Cancelar'),
              ),
              if (widget.modoFeriados)
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context, _selectedDays.toList());
                  },
                  child: const Text('Salvar'),
                ),
            ],
          );
        },
      ),
    );
  }
}
