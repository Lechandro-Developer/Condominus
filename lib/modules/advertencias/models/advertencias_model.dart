import 'package:cloud_firestore/cloud_firestore.dart';

class OcorrenciasModel {
  final String ocorrenciaId;
  final String tipo;
  final String descricao;
  final String apartamento;
  final String? bloco;
  final String moradorNome;
  final String userId;
  final String? cond;
  final String? status;
  final double? valor;
  final DateTime criadoEm;

  OcorrenciasModel({
    required this.ocorrenciaId,
    required this.tipo,
    required this.descricao,
    required this.apartamento,
    this.bloco,
    required this.moradorNome,
    required this.userId,
    this.cond,
    this.status,
    this.valor,
    required this.criadoEm,
  });

  factory OcorrenciasModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return OcorrenciasModel(
      ocorrenciaId: doc.id,
      tipo: (data['tipoNome'] ?? data['tipo'] ?? '').toString(),
      descricao: (data['descricao'] ?? '').toString(),
      apartamento: (data['apartamento'] ?? '').toString(),
      bloco: data['bloco']?.toString(),
      moradorNome: (data['moradorNome'] ?? '').toString(),
      userId: (data['userId'] ?? '').toString(),
      cond: data['cond']?.toString(),
      status: data['status']?.toString(),
      valor: (data['valor'] as num?)?.toDouble(),
      criadoEm: (data['criadoEm'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'tipo': tipo,
      'descricao': descricao,
      'apartamento': apartamento,
      'moradorNome': moradorNome,
      'userId': userId,
      'criadoEm': FieldValue.serverTimestamp(),
    };

    if (bloco != null && bloco!.trim().isNotEmpty) {
      map['bloco'] = bloco!.trim();
    }

    if (cond != null && cond!.trim().isNotEmpty) {
      map['cond'] = cond!.trim();
    }

    if (status != null && status!.trim().isNotEmpty) {
      map['status'] = status!.trim();
    }

    if (valor != null) {
      map['valor'] = valor;
    }

    return map;
  }

  OcorrenciasModel copyWith({
    String? ocorrenciaId,
    String? tipo,
    String? descricao,
    String? apartamento,
    String? bloco,
    String? moradorNome,
    String? userId,
    String? cond,
    String? status,
    double? valor,
    DateTime? criadoEm,
  }) {
    return OcorrenciasModel(
      ocorrenciaId: ocorrenciaId ?? this.ocorrenciaId,
      tipo: tipo ?? this.tipo,
      descricao: descricao ?? this.descricao,
      apartamento: apartamento ?? this.apartamento,
      bloco: bloco ?? this.bloco,
      moradorNome: moradorNome ?? this.moradorNome,
      userId: userId ?? this.userId,
      cond: cond ?? this.cond,
      status: status ?? this.status,
      valor: valor ?? this.valor,
      criadoEm: criadoEm ?? this.criadoEm,
    );
  }
}
