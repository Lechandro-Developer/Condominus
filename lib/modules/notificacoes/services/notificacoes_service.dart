import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/notificacao_model.dart';

class NotificacoesService {
  static final _db = FirebaseFirestore.instance;

  // ✅ Apenas para a PAGE (Stream)
  static const int kMaxNotificacoesNaTela = 5;

  // ✅ Retenção no Firestore (histórico)
  static const int kMaxNotificacoesNoBanco = 20;

  // ✅ Quantas apaga por vez quando passar do limite
  static const int kDeleteWhenOver = 10;

  static String? _uidAtual() => FirebaseAuth.instance.currentUser?.uid;

  static CollectionReference<Map<String, dynamic>> _col(String uid) {
    return _db.collection('users').doc(uid).collection('notificacoes');
  }

  // ✅ Stream da page: só 5 notificações
  static Stream<List<NotificacaoModel>> streamUltimas() {
    final uid = _uidAtual();
    if (uid == null) return const Stream.empty();

    return _col(uid)
        .orderBy('criadoEm', descending: true)
        .limit(kMaxNotificacoesNaTela)
        .snapshots()
        .map((s) => s.docs.map(NotificacaoModel.fromFirestore).toList());
  }

  // ✅ BADGE = apenas as novas ainda NÃO vistas
  static Stream<int> streamBadgeNovas() {
    final uid = _uidAtual();
    if (uid == null) return Stream.value(0);

    return _col(
      uid,
    ).where('vista', isEqualTo: false).snapshots().map((s) => s.size);
  }

  // ✅ Ao abrir a page: marca como vista=true (zera badge), mas NÃO marca como lida
  static Future<void> marcarTodasComoVistaAoAbrir() async {
    final uid = _uidAtual();
    if (uid == null) return;

    final snap = await _col(
      uid,
    ).where('vista', isEqualTo: false).limit(50).get();
    if (snap.docs.isEmpty) return;

    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.update(d.reference, {'vista': true});
    }
    await batch.commit();
  }

  // ✅ Clicou: vira lida (e também vista=true por garantia)
  static Future<void> marcarComoLida(String notificacaoId) async {
    final uid = _uidAtual();
    if (uid == null) return;

    await _col(uid).doc(notificacaoId).update({
      'vista': true,
      'lida': true,
      'lidaEm': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> marcarTodasComoLidas() async {
    final uid = _uidAtual();
    if (uid == null) return;

    final snap = await _col(uid).where('lida', isEqualTo: false).get();
    if (snap.docs.isEmpty) return;

    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.update(d.reference, {'vista': true, 'lida': true});
    }
    await batch.commit();
  }

  static Future<void> adicionarParaUser({
    required String userId,
    required String titulo,
    required String descricao,
    required String tipo,
    String? rota,
    String? refId,
  }) async {
    await _col(userId).add({
      'titulo': titulo,
      'descricao': descricao,
      'tipo': tipo,
      'vista': false,
      'lida': false,
      'criadoEm': Timestamp.now(),
      if (rota != null) 'rota': rota,
      if (refId != null) 'refId': refId,
    });

    await _limparAntigasSePassouDoLimite(userId);
  }

  // ✅ Limpeza baseada no limite do BANCO (não no limite da tela)
  static Future<void> _limparAntigasSePassouDoLimite(String userId) async {
    final snap = await _col(userId)
        .orderBy('criadoEm', descending: true)
        .limit(kMaxNotificacoesNoBanco + 1)
        .get();

    if (snap.docs.length <= kMaxNotificacoesNoBanco) return;

    final int excedente = snap.docs.length - kMaxNotificacoesNoBanco;
    final int qtdApagar = kDeleteWhenOver.clamp(1, excedente);

    // pega as mais antigas
    final paraApagar = snap.docs.reversed.take(qtdApagar).toList();

    final batch = _db.batch();
    for (final d in paraApagar) {
      batch.delete(d.reference);
    }
    await batch.commit();
  }

  static Future<void> remover(String notificacaoId) async {
    final uid = _uidAtual();
    if (uid == null) return;

    await _col(uid).doc(notificacaoId).delete();
  }

  static Future<void> limparTodas() async {
    final uid = _uidAtual();
    if (uid == null) return;

    // Paginação simples pra não estourar limite de batch
    while (true) {
      final snap = await _col(uid).limit(300).get();
      if (snap.docs.isEmpty) break;

      final batch = _db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
  }

}
