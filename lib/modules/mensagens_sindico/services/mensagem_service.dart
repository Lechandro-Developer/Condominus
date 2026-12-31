import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/mensagem_model.dart';

class MensagemService {
  final _fire = FirebaseFirestore.instance;

  Stream<List<MensagemModel>> mensagens(String chatId) {
    return _fire
        .collection('chats')
        .doc(chatId)
        .collection('mensagens')
        .orderBy('createdAt')
        .snapshots()
        .map((s) => s.docs.map((d) => MensagemModel.fromFirestore(d)).toList());
  }

  Future<void> enviarMensagem({
    required String chatId,
    required String senderId,
    String texto = '',
    String tipo = 'texto',
    String arquivoUrl = '',
    String arquivoNome = '',
    String arquivoMime = '',
    int arquivoTamanho = 0,
    String status = 'ativo',
  }) async {
    final t = texto.trim();

    final temConteudo =
        t.isNotEmpty ||
        tipo == 'imagem' ||
        tipo == 'arquivo' ||
        tipo == 'sistema';

    if (!temConteudo) return;

    final ref = _fire.collection('chats').doc(chatId);
    final chatSnap = await ref.get();

    if (!chatSnap.exists) {
      throw Exception('Chat não encontrado.');
    }

    final chatData = chatSnap.data() ?? {};
    final sindicoId = (chatData['sindicoId'] ?? '').toString().trim();
    final moradorId = (chatData['moradorId'] ?? '').toString().trim();

    final now = Timestamp.now();

    final preview = tipo == 'imagem'
        ? '📷 Imagem'
        : tipo == 'arquivo'
        ? '📎 ${arquivoNome.isEmpty ? 'Arquivo' : arquivoNome}'
        : t;

    await ref.collection('mensagens').add({
      'senderId': senderId,
      'texto': t,
      'tipo': tipo,
      'arquivoUrl': arquivoUrl,
      'arquivoNome': arquivoNome,
      'arquivoMime': arquivoMime,
      'arquivoTamanho': arquivoTamanho,
      'createdAt': now,
    });

    final updates = <String, dynamic>{
      'ultimaMensagem': preview,
      'ultimoSenderId': senderId,
      'updatedAt': now,
      'status': status,
    };

    if (senderId == sindicoId) {
      updates['naoLidasSindico'] = 0;
      updates['naoLidasMorador'] = FieldValue.increment(1);
    } else if (senderId == moradorId) {
      updates['naoLidasMorador'] = 0;
      updates['naoLidasSindico'] = FieldValue.increment(1);
    }

    await ref.update(updates);
  }

  Future<void> marcarComoLido({
    required String chatId,
    required String userId,
  }) async {
    final ref = _fire.collection('chats').doc(chatId);
    final snap = await ref.get();

    if (!snap.exists) return;

    final data = snap.data() ?? {};
    final sindicoId = (data['sindicoId'] ?? '').toString().trim();
    final moradorId = (data['moradorId'] ?? '').toString().trim();

    final now = Timestamp.now();

    if (userId == sindicoId) {
      await ref.update({'naoLidasSindico': 0, 'ultimoLidoSindicoEm': now});
    } else if (userId == moradorId) {
      await ref.update({'naoLidasMorador': 0, 'ultimoLidoMoradorEm': now});
    }
  }
}
