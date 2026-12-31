import 'package:cloud_firestore/cloud_firestore.dart';

class ChatModel {
  final String id;
  final String sindicoId;
  final String moradorId;
  final String moradorNome;
  final String? bloco;
  final String apartamento;
  final String ultimaMensagem;
  final DateTime updatedAt;
  final String status;
  final String? ultimoSenderId;
  final int naoLidasSindico;
  final int naoLidasMorador;

  ChatModel({
    required this.id,
    required this.sindicoId,
    required this.moradorId,
    required this.moradorNome,
    required this.apartamento,
    required this.ultimaMensagem,
    required this.updatedAt,
    required this.status,
    this.bloco,
    this.ultimoSenderId,
    required this.naoLidasSindico,
    required this.naoLidasMorador,
  });

  factory ChatModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    final updatedAtTs = data['updatedAt'] as Timestamp?;
    final createdAtTs = data['createdAt'] as Timestamp?;
    final criadoEmTs = data['criadoEm'] as Timestamp?;

    return ChatModel(
      id: doc.id,
      sindicoId: (data['sindicoId'] ?? '').toString(),
      moradorId: (data['moradorId'] ?? '').toString(),
      moradorNome: (data['moradorNome'] ?? 'Usuário').toString(),
      bloco: data['bloco']?.toString(),
      apartamento: (data['apartamento'] ?? '').toString(),
      ultimaMensagem: (data['ultimaMensagem'] ?? '').toString(),
      updatedAt:
          updatedAtTs?.toDate() ??
          createdAtTs?.toDate() ??
          criadoEmTs?.toDate() ??
          DateTime.now(),
      status: (data['status'] ?? 'ativo').toString(),
      ultimoSenderId: data['ultimoSenderId']?.toString(),
      naoLidasSindico: (data['naoLidasSindico'] as num?)?.toInt() ?? 0,
      naoLidasMorador: (data['naoLidasMorador'] as num?)?.toInt() ?? 0,
    );
  }
}
