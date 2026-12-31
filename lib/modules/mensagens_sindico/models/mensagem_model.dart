import 'package:cloud_firestore/cloud_firestore.dart';

class MensagemModel {
  final String id;
  final String senderId;
  final String texto;
  final Timestamp createdAt;
  final String tipo;

  final String arquivoUrl;
  final String arquivoNome;
  final String arquivoMime;
  final int arquivoTamanho;

  MensagemModel({
    required this.id,
    required this.senderId,
    required this.texto,
    required this.createdAt,
    required this.tipo,
    required this.arquivoUrl,
    required this.arquivoNome,
    required this.arquivoMime,
    required this.arquivoTamanho,
  });

  bool get isSistema => tipo == 'sistema';
  bool get isImagem => tipo == 'imagem';
  bool get isArquivo => tipo == 'arquivo';

  factory MensagemModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return MensagemModel(
      id: doc.id,
      senderId: (data['senderId'] ?? '').toString(),
      texto: (data['texto'] ?? '').toString(),
      createdAt: (data['createdAt'] as Timestamp?) ?? Timestamp.now(),
      tipo: (data['tipo'] ?? 'texto').toString(),
      arquivoUrl: (data['arquivoUrl'] ?? '').toString(),
      arquivoNome: (data['arquivoNome'] ?? '').toString(),
      arquivoMime: (data['arquivoMime'] ?? '').toString(),
      arquivoTamanho: (data['arquivoTamanho'] ?? 0) is int
          ? (data['arquivoTamanho'] ?? 0) as int
          : int.tryParse('${data['arquivoTamanho']}') ?? 0,
    );
  }
}
