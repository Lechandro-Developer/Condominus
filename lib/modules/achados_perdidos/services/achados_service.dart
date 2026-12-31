import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../services/users_service.dart';
import '../models/achado_model.dart';

class AchadosService {
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> _refAchados(String cond) {
    return _db
        .collection('condominios')
        .doc(cond)
        .collection('achados_perdidos');
  }

  static Stream<List<AchadoModel>> streamAchados({
    required String cond,
    String? status, // null = todos
    String search = '',
  }) {
    final baseQuery = _refAchados(cond).orderBy('criadoEm', descending: true);

    return baseQuery.snapshots().map((snap) {
      var list = snap.docs.map((d) => AchadoModel.fromFirestore(d)).toList();

      // filtro por status (client-side pra evitar indexes/chatices)
      if (status != null && status.isNotEmpty && status != 'todos') {
        list = list.where((a) => a.status == status).toList();
      }

      // busca (client-side)
      final q = search.trim().toLowerCase();
      if (q.isNotEmpty) {
        list = list.where((a) {
          final hay = '${a.titulo} ${a.descricao} ${a.local}'.toLowerCase();
          return hay.contains(q);
        }).toList();
      }

      return list;
    });
  }

  static Future<void> criarAchado({
    required String cond,
    required String titulo,
    required String descricao,
    required String local,
    String? imagemUrl,
  }) async {
    final user = await UserService.buscarUsuarioAtual();
    if (user == null) throw Exception('Usuário não autenticado');

    await _refAchados(cond).add({
      'titulo': titulo.trim(),
      'descricao': descricao.trim(),
      'local': local.trim(),
      'status': 'encontrado',
      'imagemUrl': imagemUrl,
      'criadoPorUid': user.id,
      'criadoPorNome': user.nome,
      'criadoEm': FieldValue.serverTimestamp(),
      'entreguePara': null,
      'entregueEm': null,
    });
  }

  static Future<void> atualizarStatus({
    required String cond,
    required String achadoId,
    required String status, // encontrado | entregue | arquivado
    String? entreguePara,
  }) async {
    final data = <String, dynamic>{'status': status};

    if (status == 'entregue') {
      data['entreguePara'] = (entreguePara ?? '').trim().isEmpty
          ? null
          : entreguePara!.trim();
      data['entregueEm'] = FieldValue.serverTimestamp();
    } else {
      data['entreguePara'] = null;
      data['entregueEm'] = null;
    }

    await _refAchados(cond).doc(achadoId).update(data);
  }
}
