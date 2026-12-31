import 'package:cloud_firestore/cloud_firestore.dart';

class AvisoModel {
  final String id;
  final String titulo;
  final String descricao;
  final String autorNome;
  final String cond;
  final DateTime? expiracao;
  final DateTime criadoEm;

  const AvisoModel({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.autorNome,
    required this.cond,
    this.expiracao,
    required this.criadoEm,
  });

  factory AvisoModel.fromFirestore(Map<String, dynamic> data, String id) {
    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return null;
    }

    return AvisoModel(
      id: id,
      titulo: (data['titulo'] ?? '').toString(),
      descricao: (data['descricao'] ?? '').toString(),
      autorNome: (data['autorNome'] ?? 'Usuário').toString(),
      cond: (data['cond'] ?? '').toString(),
      expiracao: parseDate(data['expiracao']),
      criadoEm: parseDate(data['criadoEm']) ?? DateTime.now(),
    );
  }

  bool get ativo {
    if (expiracao == null) return true;

    final fimDoDia = DateTime(
      expiracao!.year,
      expiracao!.month,
      expiracao!.day,
      23,
      59,
      59,
    );

    return DateTime.now().isBefore(fimDoDia);
  }
}
