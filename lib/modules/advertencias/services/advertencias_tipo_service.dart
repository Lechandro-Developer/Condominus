import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OcorrenciasTiposService {
  static final _db = FirebaseFirestore.instance;
  static final _col = _db.collection('ocorrencias_tipos');

  static Future<String?> _condUsuarioAtual() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    final doc = await _db.collection('users').doc(uid).get();
    return doc.data()?['cond']?.toString();
  }

  static Future<void> criarTipo({required String nome, double? valor}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('Usuário não autenticado');

    final cond = await _condUsuarioAtual();
    if (cond == null) throw Exception('Condomínio não encontrado');

    final nomeLimpo = nome.trim();
    if (nomeLimpo.isEmpty) {
      throw Exception('Informe o nome do tipo.');
    }

    final existente = await _col
        .where('cond', isEqualTo: cond)
        .where('nome', isEqualTo: nomeLimpo)
        .get();

    if (existente.docs.isNotEmpty) {
      throw Exception('Esse tipo já existe.');
    }

    await _col.add({
      'cond': cond,
      'nome': nomeLimpo,
      'valor': valor,
      'ativo': true,
      'criadoPorId': uid,
      'criadoEm': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> atualizarTipo({
    required String tipoId,
    required String nome,
    double? valor,
    required bool ativo,
  }) async {
    await _col.doc(tipoId).update({
      'nome': nome.trim(),
      'valor': valor,
      'ativo': ativo,
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> deletarTipo(String tipoId) async {
    await _col.doc(tipoId).delete();
  }

  static Future<void> importarTiposDeReclamacoes() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('Usuário não autenticado');

    final cond = await _condUsuarioAtual();
    if (cond == null) throw Exception('Condomínio não encontrado');

    final reclamacoesSnap = await _db
        .collection('tipos_reclamacoes')
        .where('cond', isEqualTo: cond)
        .where('ativo', isEqualTo: true)
        .get();

    if (reclamacoesSnap.docs.isEmpty) {
      throw Exception('Nenhum tipo de reclamação encontrado.');
    }

    final ocorrenciasSnap = await _col.where('cond', isEqualTo: cond).get();

    final nomesExistentes = ocorrenciasSnap.docs
        .map((d) => (d.data()['nome'] ?? '').toString().trim().toLowerCase())
        .toSet();

    final batch = _db.batch();
    int adicionados = 0;

    for (final doc in reclamacoesSnap.docs) {
      final data = doc.data();
      final titulo = (data['titulo'] ?? '').toString().trim();

      if (titulo.isEmpty) continue;

      final key = titulo.toLowerCase();
      if (nomesExistentes.contains(key)) continue;

      final novoRef = _col.doc();
      batch.set(novoRef, {
        'cond': cond,
        'nome': titulo,
        'valor': null,
        'ativo': true,
        'criadoPorId': uid,
        'origemTipoReclamacaoId': doc.id,
        'origemNome': titulo,
        'criadoEm': FieldValue.serverTimestamp(),
      });

      adicionados++;
    }

    if (adicionados == 0) {
      throw Exception('Todos os tipos de reclamação já foram importados.');
    }

    await batch.commit();
  }
}
