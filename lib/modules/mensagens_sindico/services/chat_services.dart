import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/services/mensagem_service.dart';

import '../models/chat_model.dart';

class ChatService {
  final _fire = FirebaseFirestore.instance;

  Stream<List<ChatModel>> chatsDoSindico(String sindicoId, String cond) {
    return _fire
        .collection('chats')
        .where('sindicoId', isEqualTo: sindicoId)
        .where('cond', isEqualTo: cond)
        .where('status', isEqualTo: 'ativo')
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => ChatModel.fromFirestore(d)).toList());
  }

  Future<void> enviarMensagem({
    required String chatId,
    required String senderId,
    required String texto,
    required String status,
  }) async {
    final mensagemService = MensagemService();

    await mensagemService.enviarMensagem(
      chatId: chatId,
      senderId: senderId,
      texto: texto,
      tipo: 'texto',
      status: status,
    );
  }

  Future<String> criarOuPegarChat({
    required String remetenteId,
    required String moradorId,
    required String moradorNome,
    required String apartamento,
    String? bloco,
    required String cond,
    required String status,
  }) async {
    final chatsRef = _fire.collection('chats');

    final query = await chatsRef
        .where('sindicoId', isEqualTo: remetenteId)
        .where('moradorId', isEqualTo: moradorId)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      final chatId = query.docs.first.id;

      await chatsRef.doc(chatId).update({
        'cond': cond,
        'moradorNome': moradorNome,
        'apartamento': apartamento,
        'bloco': bloco,
        'status': 'ativo',
        'updatedAt': Timestamp.now(),
      });

      return chatId;
    }

   final doc = await chatsRef.add({
      'cond': cond,
      'sindicoId': remetenteId,
      'moradorId': moradorId,
      'moradorNome': moradorNome,
      'apartamento': apartamento,
      'bloco': bloco,
      'ultimaMensagem': '',
      'ultimoSenderId': '',
      'naoLidasSindico': 0,
      'naoLidasMorador': 0,
      'createdAt': Timestamp.now(),
      'updatedAt': Timestamp.now(),
      'status': status,
    });

    return doc.id;
  }

  Future<void> encerrarChat({
    required String chatId,
    String encerradoPor = 'sindico',
  }) async {
    final ref = _fire.collection('chats').doc(chatId);

    final textoSistema = encerradoPor == 'sindico'
        ? 'Conversa encerrada pelo síndico.'
        : 'Conversa encerrada.';

   await ref.update({
      'status': 'encerrado',
      'updatedAt': Timestamp.now(),
      'ultimaMensagem': textoSistema,
      'ultimoSenderId': '',
      'naoLidasSindico': 0,
      'naoLidasMorador': 0,
      'encerradoEm': Timestamp.now(),
    });

    await ref.collection('mensagens').add({
      'texto': textoSistema,
      'tipo': 'sistema',
      'createdAt': Timestamp.now(),
    });
  }

  Future<void> reabrirChat(String chatId) async {
    await _fire.collection('chats').doc(chatId).update({
      'status': 'ativo',
      'updatedAt': Timestamp.now(),
    });
  }

  Stream<List<ChatModel>> chatsEncerradosUsuario({
    required String userId,
    required String cond,
    required bool isSindico,
  }) {
    Query query = _fire
        .collection('chats')
        .where('cond', isEqualTo: cond)
        .where('status', isEqualTo: 'encerrado');

    if (isSindico) {
      query = query.where('sindicoId', isEqualTo: userId);
    } else {
      query = query.where('moradorId', isEqualTo: userId);
    }

    return query
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => ChatModel.fromFirestore(d)).toList());
  }

  Future<String?> buscarSindicoIdPorCond(String cond) async {
    final snap = await _fire
        .collection('users')
        .where('cond', isEqualTo: cond)
        .where('role', isEqualTo: 'sindico')
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;
    return snap.docs.first.id;
  }

  Stream<ChatModel?> streamChatPorId(String chatId) {
    return _fire.collection('chats').doc(chatId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return ChatModel.fromFirestore(doc);
    });
  }
}
