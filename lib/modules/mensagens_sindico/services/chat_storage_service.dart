import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as p;

class ChatUploadResult {
  final String url;
  final String nome;
  final int tamanho;
  final String tipoMime;
  final bool isImagem;

  ChatUploadResult({
    required this.url,
    required this.nome,
    required this.tamanho,
    required this.tipoMime,
    required this.isImagem,
  });
}

class ChatStorageService {
  final _storage = FirebaseStorage.instance;

  String _sanitizeFileName(String name) {
    return name.replaceAll(RegExp(r'[^\w\.\-]'), '_').replaceAll(' ', '_');
  }

  Future<ChatUploadResult> uploadArquivoChat({
    required String chatId,
    required File file,
    required String originalName,
    String? mimeType,
  }) async {
    final safeName = _sanitizeFileName(originalName);
    final fileName = '${DateTime.now().millisecondsSinceEpoch}_$safeName';

    final ref = _storage.ref().child('chats/$chatId/$fileName');

    await ref.putFile(file, SettableMetadata(contentType: mimeType));

    final url = await ref.getDownloadURL();
    final size = await file.length();

    final tipo = mimeType ?? _guessMime(originalName);
    final isImagem = tipo.startsWith('image/');

    return ChatUploadResult(
      url: url,
      nome: p.basename(originalName),
      tamanho: size,
      tipoMime: tipo,
      isImagem: isImagem,
    );
  }

  String _guessMime(String name) {
    final lower = name.toLowerCase();

    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.doc')) return 'application/msword';
    if (lower.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (lower.endsWith('.xls')) return 'application/vnd.ms-excel';
    if (lower.endsWith('.xlsx')) {
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    }
    if (lower.endsWith('.txt')) return 'text/plain';

    return 'application/octet-stream';
  }
}
