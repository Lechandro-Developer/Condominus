import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:projeto_condomin/modules/relatorios/models/relatorio_models.dart';

class RelatoriosService {
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  RelatoriosService({FirebaseFirestore? db, FirebaseAuth? auth})
    : _db = db ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  Future<String> buscarCondUsuarioAtual() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return '';

    final doc = await _db.collection('users').doc(uid).get();
    return (doc.data()?['cond'] ?? '').toString();
  }

  Query<Map<String, dynamic>> _queryModulo({
    required String cond,
    required ModuloConfig modulo,
  }) {
    if (modulo.collection == 'achados_perdidos') {
      return _db
          .collection('condominios')
          .doc(cond)
          .collection('achados_perdidos');
    }

    return _db.collection(modulo.collection).where('cond', isEqualTo: cond);
  }

  Future<Map<DateTime, int>> dadosModulo({
    required String cond,
    required ModuloConfig modulo,
    required DateTime inicio,
    required DateTime fim,
    required bool porMes,
  }) async {
    final Map<DateTime, int> dados = {};

    final snap = await _queryModulo(cond: cond, modulo: modulo)
        .where('criadoEm', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
        .where('criadoEm', isLessThanOrEqualTo: Timestamp.fromDate(fim))
        .get();

    for (final doc in snap.docs) {
      final raw = doc.data();
      final criadoEm = raw['criadoEm'];
      if (criadoEm == null) continue;

      final d = (criadoEm as Timestamp).toDate();

      final chave = porMes
          ? DateTime(d.year, d.month)
          : DateTime(d.year, d.month, d.day);

      dados[chave] = (dados[chave] ?? 0) + 1;
    }

    return dados;
  }

  Future<int> contarDias({
    required String cond,
    required ModuloConfig modulo,
    required int dias,
  }) async {
    final inicio = DateTime.now().subtract(Duration(days: dias));

    final snap = await _queryModulo(cond: cond, modulo: modulo)
        .where('criadoEm', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
        .get();

    return snap.docs.length;
  }

  Future<int> contarTotal({
    required String cond,
    required ModuloConfig modulo,
  }) async {
    final snap = await _queryModulo(cond: cond, modulo: modulo).get();
    return snap.docs.length;
  }
}
