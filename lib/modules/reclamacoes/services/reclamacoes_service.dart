import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:projeto_condomin/modules/notificacoes/services/notificacoes_service.dart';

import '../../../models/users_model.dart';
import '../models/reclamacao_model.dart';
import '../models/tipo_reclamacao_model.dart';

class ReclamacoesService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> criarTipoReclamacao({
    required String titulo,
    required UsersModel sindico,
  }) async {
    final tituloLimpo = titulo.trim();
    final tituloLower = tituloLimpo.toLowerCase();

    if (tituloLimpo.isEmpty) {
      throw Exception('Informe o nome do tipo.');
    }

    final snap = await _firestore
        .collection('tipos_reclamacoes')
        .where('cond', isEqualTo: sindico.cond)
        .get();

    for (final doc in snap.docs) {
      final existente = (doc['titulo'] ?? '').toString().trim().toLowerCase();

      if (existente == tituloLower) {
        throw Exception('Tipo já existe');
      }
    }

    await _firestore.collection('tipos_reclamacoes').add({
      'titulo': tituloLimpo,
      'tituloLower': tituloLower,
      'cond': sindico.cond,
      'ativo': true,
      'criadoEm': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<ReclamacaoModel>> listarReclamacoesPorMorador({
    required String moradorId,
    required String cond,
    bool onlyAtivas = true,
  }) {
    Query<Map<String, dynamic>> query = _firestore
        .collection('reclamacoes')
        .where('cond', isEqualTo: cond)
        .where('moradorId', isEqualTo: moradorId);

    if (onlyAtivas) {
      query = query.where('ativo', isEqualTo: true);
    }

    return query
        .orderBy('criadoEm', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => ReclamacaoModel.fromFirestore(d)).toList(),
        );
  }

  Stream<List<ReclamacaoModel>> listarReclamacoesSindico({
    required String cond,
    String? status,
  }) {
    Query query = _firestore
        .collection('reclamacoes')
        .where('cond', isEqualTo: cond)
        .where('ativo', isEqualTo: true);

    if (status != null) {
      query = query.where('status', isEqualTo: status);
    }

    return query
        .orderBy('criadoEm', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => ReclamacaoModel.fromFirestore(d)).toList(),
        );
  }

  Stream<List<TipoReclamacaoModel>> listarTiposPorCond(String cond) {
    return _firestore
        .collection('tipos_reclamacoes')
        .where('cond', isEqualTo: cond)
        .where('ativo', isEqualTo: true)
        .orderBy('criadoEm', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => TipoReclamacaoModel.fromFirestore(d))
              .toList(),
        );
  }

  Future<void> atualizarTipoReclamacao({
    required String tipoId,
    required String novoTitulo,
    required UsersModel sindico,
  }) async {
    final tituloLimpo = novoTitulo.trim();
    final tituloLower = tituloLimpo.toLowerCase();

    if (tituloLimpo.isEmpty) {
      throw Exception('Informe o nome do tipo.');
    }

    final snap = await _firestore
        .collection('tipos_reclamacoes')
        .where('cond', isEqualTo: sindico.cond)
        .get();

    for (final doc in snap.docs) {
      if (doc.id == tipoId) continue;

      final existente = (doc['titulo'] ?? '').toString().trim().toLowerCase();

      if (existente == tituloLower) {
        throw Exception('Já existe um tipo com esse nome');
      }
    }

    await _firestore.collection('tipos_reclamacoes').doc(tipoId).update({
      'titulo': tituloLimpo,
      'tituloLower': tituloLower,
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
  }

  Future<void> excluirTipoReclamacao(String tipoId) async {
    await _firestore.collection('tipos_reclamacoes').doc(tipoId).update({
      'ativo': false,
      'excluidoEm': FieldValue.serverTimestamp(),
    });
  }

  Future<void> criarReclamacao({
    required UsersModel morador,
    required TipoReclamacaoModel tipo,
    required String descricao,
    String? tipoLivre,
    String? horario,
    String? local,
    String? recorrencia,
  }) async {
    final descricaoLimpa = descricao.trim();
    final horarioLimpo = (horario ?? '').trim();
    final localLimpo = (local ?? '').trim();
    final recorrenciaLimpa = (recorrencia ?? '').trim();

    final isOutroTipo = tipo.titulo.trim().toLowerCase() == 'outros';
    final tipoLivreTratado = isOutroTipo ? (tipoLivre ?? '').trim() : '';

    if (descricaoLimpa.isEmpty) {
      throw Exception('Preencha a descrição da reclamação.');
    }

    if (localLimpo.isEmpty) {
      throw Exception('Informe o local da reclamação.');
    }

    if (horarioLimpo.isEmpty) {
      throw Exception('Informe o horário da reclamação.');
    }

    if (recorrenciaLimpa.isEmpty) {
      throw Exception('Informe a recorrência.');
    }

    if (isOutroTipo && tipoLivreTratado.isEmpty) {
      throw Exception('Digite qual é o tipo da reclamação em "Outros".');
    }

    final docRef = await _firestore.collection('reclamacoes').add({
      'moradorId': morador.id,
      'moradorNome': morador.nome,
      'apartamento': morador.apartamento,
      'bloco': morador.bloco,
      'tipoId': tipo.id,
      'tipoTitulo': tipo.titulo,
      'tipoLivre': isOutroTipo ? tipoLivreTratado : null,
      'isOutroTipo': isOutroTipo,
      'descricao': descricaoLimpa,
      'horario': horarioLimpo,
      'local': localLimpo,
      'recorrencia': recorrenciaLimpa,
      'status': 'aberta',
      'cond': morador.cond,
      'ativo': true,
      'criadoEm': FieldValue.serverTimestamp(),
    });

    final sindicosSnap = await FirebaseFirestore.instance
        .collection('users')
        .where('cond', isEqualTo: morador.cond)
        .where('role', isEqualTo: 'sindico')
        .get();

    if (sindicosSnap.docs.isEmpty) return;

    final tituloNotif = isOutroTipo && tipoLivreTratado.isNotEmpty
        ? 'Nova reclamação: $tipoLivreTratado'
        : 'Nova reclamação: ${tipo.titulo}';

    for (final sindico in sindicosSnap.docs) {
      await NotificacoesService.adicionarParaUser(
        userId: sindico.id,
        titulo: tituloNotif,
        descricao: '${morador.nome} - Ap ${morador.apartamento}',
        tipo: 'reclamacao',
        refId: docRef.id,
        rota: '/reclamacoes/detalhes',
      );
    }
  }

  Future<void> atualizarStatus({
    required String reclamacaoId,
    required String status,
  }) async {
    await _firestore.collection('reclamacoes').doc(reclamacaoId).update({
      'status': status,
      'statusAtualizadoEm': FieldValue.serverTimestamp(),
    });
  }

  Future<void> criarTiposPadraoReclamacao({required UsersModel sindico}) async {
    final padroes = [
      'Barulho',
      'Garagem / vagas',
      'Animais',
      'Limpeza',
      'Áreas comuns',
      'Manutenção',
      'Segurança',
      'Portaria',
      'Correspondências',
      'Outros',
    ];

    final snap = await _firestore
        .collection('tipos_reclamacoes')
        .where('cond', isEqualTo: sindico.cond)
        .get();

    final Map<String, QueryDocumentSnapshot> existentes = {};

    for (final doc in snap.docs) {
      final titulo = (doc['titulo'] ?? '').toString().trim().toLowerCase();
      existentes[titulo] = doc;
    }

    for (final titulo in padroes) {
      final key = titulo.toLowerCase();

      if (existentes.containsKey(key)) {
        final doc = existentes[key]!;

        if (doc['ativo'] == false) {
          await doc.reference.update({
            'ativo': true,
            'reativadoEm': FieldValue.serverTimestamp(),
          });
        }
      } else {
        await _firestore.collection('tipos_reclamacoes').add({
          'titulo': titulo,
          'tituloLower': key,
          'cond': sindico.cond,
          'ativo': true,
          'criadoEm': FieldValue.serverTimestamp(),
        });
      }
    }
  }
}
