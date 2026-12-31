import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:projeto_condomin/modules/notificacoes/services/notificacoes_service.dart';

import '../models/correspondencia_model.dart';

class CorrespondenciasService {
  final _db = FirebaseFirestore.instance;
  final _collection = 'correspondencias';

  Future<void> criarCorrespondencia(
    CorrespondenciaModel correspondencia,
  ) async {
    final docRef = await _db
        .collection(_collection)
        .add(correspondencia.toMap());

    await NotificacoesService.adicionarParaUser(
      userId: correspondencia.moradorId,
      titulo: 'Nova correspondência',
      descricao: correspondencia.descricao,
      tipo: 'correspondencia',
      refId: docRef.id,
      rota: '/correspondencias/detalhes',
    );
  }

  Future<void> marcarComoEntregue({
    required String id,
    required String userId,
    required String userNome,
  }) async {
    await _db.collection(_collection).doc(id).update({
      'status': 'entregue',
      'entreguePorId': userId,
      'entreguePorNome': userNome,
      'entregueEm': Timestamp.now(),
    });
  }

  Query<Map<String, dynamic>> _baseQuery({
    required String cond,
    String? status, // 'pendente' | 'entregue' | null (todas)
    String? moradorId,
  }) {
    Query<Map<String, dynamic>> q = _db
        .collection(_collection)
        .where('cond', isEqualTo: cond);

    if (moradorId != null && moradorId.trim().isNotEmpty) {
      q = q.where('moradorId', isEqualTo: moradorId);
    }

    if (status != null && status.trim().isNotEmpty && status != 'todas') {
      q = q.where('status', isEqualTo: status);
    }

    q = q.orderBy('criadoEm', descending: true);

    return q;
  }

  Future<QuerySnapshot<Map<String, dynamic>>> buscarPagina({
    required String cond,
    String? status,
    String? moradorId,
    required int limit,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    var q = _baseQuery(
      cond: cond,
      status: status,
      moradorId: moradorId,
    ).limit(limit);

    if (startAfter != null) {
      q = q.startAfterDocument(startAfter);
    }

    return q.get();
  }
}
