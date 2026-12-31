import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:projeto_condomin/modules/notificacoes/services/notificacoes_service.dart';

import '../models/aviso_model.dart';

class AvisoService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User? get _user => _auth.currentUser;

  static DateTime _fimDoDia(DateTime data) {
    return DateTime(data.year, data.month, data.day, 23, 59, 59);
  }

  static bool avisoEstaAtivo(AvisoModel aviso) {
    if (aviso.expiracao == null) return true;
    return DateTime.now().isBefore(_fimDoDia(aviso.expiracao!));
  }

  static Stream<List<AvisoModel>> buscarAvisos() {
    final user = _user;
    if (user == null) return Stream.value([]);

    return _db.collection('users').doc(user.uid).get().asStream().asyncExpand((
      userDoc,
    ) {
      final cond = userDoc.data()?['cond'];
      if (cond == null) return Stream.value([]);

      return _db
          .collection('avisos')
          .where('cond', isEqualTo: cond)
          .orderBy('criadoEm', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => AvisoModel.fromFirestore(doc.data(), doc.id))
                .toList(),
          );
    });
  }

  static Stream<List<AvisoModel>> buscarAvisosContador() {
    final user = _user;
    if (user == null) return Stream.value([]);

    return _db.collection('users').doc(user.uid).get().asStream().asyncExpand((
      userDoc,
    ) {
      final cond = userDoc.data()?['cond'];
      if (cond == null) return Stream.value([]);

      return _db
          .collection('avisos')
          .where('cond', isEqualTo: cond)
          .snapshots()
          .map((snapshot) {
            final avisos = snapshot.docs
                .map((doc) => AvisoModel.fromFirestore(doc.data(), doc.id))
                .toList();

            return avisos.where(avisoEstaAtivo).toList();
          });
    });
  }

  static Future<void> criarAviso({
    required String titulo,
    required String descricao,
    DateTime? expiracao,
  }) async {
    final user = _user;
    if (user == null) return;

    final userDoc = await _db.collection('users').doc(user.uid).get();

    final data = userDoc.data();
    final role = data?['role'];
    final cond = data?['cond'];
    final nomeAutor = (data?['nome'] ?? 'Usuário').toString();

    if (role != 'sindico') {
      throw Exception('Apenas síndico pode criar avisos');
    }

    final expFinal = expiracao != null ? _fimDoDia(expiracao) : null;

    final avisoRef = await _db.collection('avisos').add({
      'titulo': titulo.trim(),
      'descricao': descricao.trim(),
      'autorId': user.uid,
      'autorNome': nomeAutor,
      'cond': cond,
      'expiracao': expFinal != null ? Timestamp.fromDate(expFinal) : null,
      'criadoEm': FieldValue.serverTimestamp(),
    });

    final usuariosSnap = await _db
        .collection('users')
        .where('cond', isEqualTo: cond)
        .get();

    for (final u in usuariosSnap.docs) {
      if (u.id == user.uid) continue;

      await NotificacoesService.adicionarParaUser(
        userId: u.id,
        titulo: 'Aviso',
        descricao: titulo.trim(),
        tipo: 'aviso',
        rota: '/avisos',
        refId: avisoRef.id,
      );
    }
  }

  static Future<void> atualizarAviso({
    required String avisoId,
    required String titulo,
    required String descricao,
    DateTime? expiracao,
  }) async {
    await _db.collection('avisos').doc(avisoId).update({
      'titulo': titulo.trim(),
      'descricao': descricao.trim(),
      'expiracao': expiracao == null
          ? null
          : Timestamp.fromDate(_fimDoDia(expiracao)),
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> excluirAviso(String avisoId) async {
    final user = _user;
    if (user == null) return;

    final userDoc = await _db.collection('users').doc(user.uid).get();
    final role = userDoc.data()?['role'];

    if (role != 'sindico') {
      throw Exception('Apenas síndico pode excluir avisos');
    }

    await _db.collection('avisos').doc(avisoId).delete();
  }

  static Future<void> registrarVisualizacao(String avisoId) async {
    final user = _user;
    if (user == null) return;

    final ref = _db
        .collection('avisos')
        .doc(avisoId)
        .collection('visualizacoes')
        .doc(user.uid);

    await ref.set({
      'userId': user.uid,
      'visualizadoEm': FieldValue.serverTimestamp(),
    });
  }
}
