import 'package:cloud_firestore/cloud_firestore.dart';

class CorrespondenciaModel {
  final String id;
  final String moradorId;
  final String moradorNome;
  final String? apartamento;
  final String? bloco;
  final String cond;
  final String descricao;
  final String status; // pendente | entregue
  final Timestamp criadoEm;
  final String? entreguePorId;
  final String? entreguePorNome;
  final Timestamp? entregueEm;

  CorrespondenciaModel({
    required this.id,
    required this.moradorId,
    required this.moradorNome,
    this.apartamento,
    this.bloco,
    required this.cond,
    required this.descricao,
    required this.status,
    required this.criadoEm,
    this.entreguePorId,
    this.entreguePorNome,
    this.entregueEm,
  });

  factory CorrespondenciaModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>? ?? {});

    return CorrespondenciaModel(
      id: doc.id,
      moradorId: (data['moradorId'] ?? '').toString(),
      moradorNome: (data['moradorNome'] ?? 'Morador').toString(),
      apartamento: data['apartamento']?.toString(),
      bloco: data['bloco']?.toString(),
      cond: (data['cond'] ?? '').toString(),
      descricao: (data['descricao'] ?? '').toString(),
      status: (data['status'] ?? 'pendente').toString(),
      criadoEm: (data['criadoEm'] is Timestamp)
          ? data['criadoEm'] as Timestamp
          : Timestamp.now(),
      entreguePorId: data['entreguePorId']?.toString(),
      entreguePorNome: data['entreguePorNome']?.toString(),
      entregueEm: data['entregueEm'] is Timestamp ? data['entregueEm'] : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'moradorId': moradorId,
      'moradorNome': moradorNome,
      'apartamento': apartamento,
      'bloco': (bloco ?? '').trim().isEmpty ? null : bloco,
      'cond': cond,
      'descricao': descricao,
      'status': status,
      'criadoEm': criadoEm,
      'entreguePorId': entreguePorId,
      'entreguePorNome': entreguePorNome,
      'entregueEm': entregueEm,
    };
  }
}
