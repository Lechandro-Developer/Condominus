import 'package:cloud_firestore/cloud_firestore.dart';

class ReclamacaoModel {
  final String id;
  final String moradorId;
  final String moradorNome;
  final String? apartamento;
  final String? bloco;

  final String tipoId;
  final String tipoTitulo;
  final String? tipoLivre;
  final bool isOutroTipo;

  final String descricao;
  final String? horario;
  final String? local;
  final String? recorrencia;

  final String status;
  final String cond;
  final bool ativo;
  final Timestamp? criadoEm;

  ReclamacaoModel({
    required this.id,
    required this.moradorId,
    required this.moradorNome,
    this.apartamento,
    this.bloco,
    required this.tipoId,
    required this.tipoTitulo,
    this.tipoLivre,
    this.isOutroTipo = false,
    required this.descricao,
    this.horario,
    this.local,
    this.recorrencia,
    required this.status,
    required this.cond,
    this.ativo = true,
    this.criadoEm,
  });

  factory ReclamacaoModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>? ?? {});

    return ReclamacaoModel(
      id: doc.id,
      moradorId: (data['moradorId'] ?? '').toString(),
      moradorNome: (data['moradorNome'] ?? '').toString(),
      apartamento: data['apartamento']?.toString(),
      bloco: data['bloco']?.toString(),
      tipoId: (data['tipoId'] ?? '').toString(),
      tipoTitulo: (data['tipoTitulo'] ?? '').toString(),
      tipoLivre: data['tipoLivre']?.toString(),
      isOutroTipo: data['isOutroTipo'] ?? false,
      descricao: (data['descricao'] ?? '').toString(),
      horario: data['horario']?.toString(),
      local: data['local']?.toString(),
      recorrencia: data['recorrencia']?.toString(),
      status: (data['status'] ?? 'aberta').toString(),
      cond: (data['cond'] ?? '').toString(),
      ativo: data['ativo'] ?? true,
      criadoEm: data['criadoEm'] as Timestamp?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'moradorId': moradorId,
      'moradorNome': moradorNome,
      'apartamento': apartamento,
      'bloco': bloco,
      'tipoId': tipoId,
      'tipoTitulo': tipoTitulo,
      'tipoLivre': tipoLivre,
      'isOutroTipo': isOutroTipo,
      'descricao': descricao,
      'horario': horario,
      'local': local,
      'recorrencia': recorrencia,
      'status': status,
      'cond': cond,
      'ativo': ativo,
      'criadoEm': FieldValue.serverTimestamp(),
    };
  }

  String get tipoExibicao {
    if (isOutroTipo && (tipoLivre?.trim().isNotEmpty ?? false)) {
      return tipoLivre!.trim();
    }
    return tipoTitulo;
  }
}
