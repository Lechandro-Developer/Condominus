import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  final bool isNovo;

  const StatusBadge({super.key, required this.status, this.isNovo = false});

  Color _bg() {
    switch (status) {
      case 'encontrado':
        return Colors.amber.withOpacity(0.18);
      case 'entregue':
        return Colors.green.withOpacity(0.16);
      case 'arquivado':
        return Colors.grey.withOpacity(0.16);
      default:
        return Colors.grey.withOpacity(0.16);
    }
  }

  Color _fg() {
    switch (status) {
      case 'encontrado':
        return Colors.amber[900]!;
      case 'entregue':
        return Colors.green[800]!;
      case 'arquivado':
        return Colors.grey[800]!;
      default:
        return Colors.grey[800]!;
    }
  }

  String _label() {
    switch (status) {
      case 'encontrado':
        return 'PERDIDO';
      case 'entregue':
        return 'ENTREGUE';
      case 'arquivado':
        return 'ARQUIVADO';
      default:
        return status.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = _fg();
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _bg(),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: fg.withOpacity(0.25)),
          ),
          child: Text(
            _label(),
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w800,
              fontSize: 12,
              letterSpacing: 0.6,
            ),
          ),
        ),
        if (isNovo)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.deepPurple.withOpacity(0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.deepPurple.withOpacity(0.25)),
            ),
            child: const Text(
              'NOVO',
              style: TextStyle(
                color: Colors.deepPurple,
                fontWeight: FontWeight.w800,
                fontSize: 12,
                letterSpacing: 0.6,
              ),
            ),
          ),
      ],
    );
  }
}
