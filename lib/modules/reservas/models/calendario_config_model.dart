class CalendarioConfigModel {
  final String cond;
  final List<int> diasFimSemana;

  const CalendarioConfigModel({
    required this.cond,
    required this.diasFimSemana,
  });

  factory CalendarioConfigModel.fromMap(Map<String, dynamic> map) {
    final raw = map['diasFimSemana'];
    final dias = <int>[];

    if (raw is List) {
      for (final item in raw) {
        final n = int.tryParse(item.toString());
        if (n != null && n >= 1 && n <= 7) {
          dias.add(n);
        }
      }
    }

    return CalendarioConfigModel(
      cond: (map['cond'] ?? '').toString(),
      diasFimSemana: dias.isEmpty ? const [6, 7] : dias,
    );
  }

  Map<String, dynamic> toMap() {
    return {'cond': cond, 'diasFimSemana': diasFimSemana};
  }
}
