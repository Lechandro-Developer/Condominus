import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:projeto_condomin/modules/advertencias/models/advertencias_model.dart';

class OcorrenciaService {
  static final _db = FirebaseFirestore.instance;
  static final _ocorrencias = _db.collection('ocorrencias');
  static final _users = _db.collection('users');

  static Future<OcorrenciasModel> _enriquecerOcorrencia(
    OcorrenciasModel ocorrencia,
  ) async {
    final blocoAtual = (ocorrencia.bloco ?? '').trim();
    if (blocoAtual.isNotEmpty) return ocorrencia;
    if (ocorrencia.userId.trim().isEmpty) return ocorrencia;

    try {
      final userDoc = await _users.doc(ocorrencia.userId).get();
      final data = userDoc.data();
      if (data == null) return ocorrencia;

      final blocoUser = data['bloco']?.toString().trim();
      final apartamentoUser = data['apartamento']?.toString().trim();

      return ocorrencia.copyWith(
        bloco: blocoAtual.isNotEmpty ? blocoAtual : blocoUser,
        apartamento: ocorrencia.apartamento.trim().isNotEmpty
            ? ocorrencia.apartamento
            : (apartamentoUser ?? ''),
      );
    } catch (_) {
      return ocorrencia;
    }
  }

  static Future<List<OcorrenciasModel>> _enriquecerLista(
    List<OcorrenciasModel> lista,
  ) async {
    return Future.wait(lista.map(_enriquecerOcorrencia));
  }

  static Stream<List<OcorrenciasModel>> buscarOcorrenciasPorCond(String cond) {
    return _ocorrencias
        .where('cond', isEqualTo: cond)
        .orderBy('criadoEm', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final lista = snapshot.docs
              .map((doc) => OcorrenciasModel.fromFirestore(doc))
              .toList();

          return _enriquecerLista(lista);
        });
  }
}
