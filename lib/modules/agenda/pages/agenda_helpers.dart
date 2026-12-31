import 'package:flutter/material.dart';

Color corAgenda(String cor) {
  switch (cor) {
    case 'verde':
      return const Color(0xFF22C55E);
    case 'amarelo':
      return const Color(0xFFEAB308);
    case 'vermelho':
      return const Color(0xFFEF4444);
    case 'roxo':
      return const Color(0xFFA855F7);
    case 'azul':
    default:
      return const Color(0xFF3B82F6);
  }
}

IconData iconeTipoAgenda(String tipo) {
  switch (tipo) {
    case 'reuniao':
      return Icons.people;
    case 'vistoria':
      return Icons.search;
    case 'outro':
      return Icons.more_horiz;
    case 'tarefa':
    default:
      return Icons.check_box_outlined;
  }
}

bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}
