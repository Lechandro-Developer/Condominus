import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:projeto_condomin/modules/enquetes/models/enquete_model.dart';
import 'package:projeto_condomin/modules/enquetes/models/voto_model.dart';
import 'package:projeto_condomin/modules/notificacoes/services/notificacoes_service.dart';

class EnqueteService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final user = FirebaseAuth.instance.currentUser;
  
  EnqueteModel _fromDoc(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>? ?? {});

    final criadoRaw = data['criadoEm'];
    final criadoEm = (criadoRaw is Timestamp)
        ? criadoRaw.toDate()
        : DateTime.now();

    final expRaw = data['expiracao'];
    final expiracao = (expRaw is Timestamp) ? expRaw.toDate() : null;

    final rawOpcoes = (data['opcoes'] is List)
        ? (data['opcoes'] as List)
        : const [];

    final opcoes = rawOpcoes.map((o) {
      final m = (o is Map<String, dynamic>) ? o : <String, dynamic>{};
      return OpcaoEnquete(
        id: (m['id'] ?? '').toString(),
        texto: (m['texto'] ?? '').toString(),
        votos: (m['votos'] is int)
            ? (m['votos'] as int)
            : int.tryParse('${m['votos']}') ?? 0,
      );
    }).toList();

    return EnqueteModel(
      id: doc.id,
      cond: (data['cond'] ?? '').toString(),
      titulo: (data['titulo'] ?? '').toString(),
      descricao: (data['descricao'] ?? '').toString(),
      criadoEm: criadoEm,
      expiracao: expiracao,
      opcoes: opcoes,
    );
  }

  Stream<EnqueteModel> streamEnquete(String enqueteId) {
    return _firestore
        .collection('enquetes')
        .doc(enqueteId)
        .snapshots()
        .map(_fromDoc);
  }

  Future<Voto?> getVotoUsuario(String enqueteId, String userId) async {
    final doc = await _firestore
        .collection('enquetes')
        .doc(enqueteId)
        .collection('votos')
        .doc(userId)
        .get();

    if (!doc.exists) return null;

    final data = doc.data() ?? {};
    return Voto(
      userId: userId,
      enqueteId: enqueteId,
      opcaoId: (data['opcaoId'] ?? '').toString(),
    );
  }

  Future<void> criarEnquete(EnqueteModel enquete) async {
    final exp = enquete.expiracao;
    if (exp == null) {
      throw Exception('Expiração obrigatória.');
    }

    final now = DateTime.now();
    final hoje = DateTime(now.year, now.month, now.day);
    final min = hoje.add(const Duration(days: 1));
    final expDay = DateTime(exp.year, exp.month, exp.day);

    if (expDay.isBefore(min)) {
      throw Exception('A expiração deve ser no mínimo amanhã.');
    }

    final opcoesValidas = enquete.opcoes
        .where((o) => o.texto.trim().isNotEmpty)
        .toList();
    if (opcoesValidas.isEmpty) {
      throw Exception('Informe pelo menos uma opção.');
    }
    if (opcoesValidas.any((o) => o.id.trim().isEmpty)) {
      throw Exception('Opção com ID inválido.');
    }

    final enqueteRef = await _firestore.collection('enquetes').add({
      'cond': enquete.cond,
      'titulo': enquete.titulo.trim(),
      'descricao': enquete.descricao.trim(),
      'criadoEm': Timestamp.fromDate(enquete.criadoEm),
      'expiracao': Timestamp.fromDate(expDay),
      'opcoes': opcoesValidas
          .map((o) => {'id': o.id, 'texto': o.texto.trim(), 'votos': o.votos})
          .toList(),
    });

    final usuariosSnap = await _firestore
        .collection('users')
        .where('cond', isEqualTo: enquete.cond)
        .get();

    for (final u in usuariosSnap.docs) {

    if (u.id == user?.uid) continue;

      await NotificacoesService.adicionarParaUser(
        userId: u.id,
        titulo: 'Nova Enquete',
        descricao: enquete.titulo,
        tipo: 'enquete',
        rota: '/enquetes',
        refId: enqueteRef.id,
      );
    }
  }

  Stream<List<EnqueteModel>> obterEnquetes(String cond) {
    return _firestore
        .collection('enquetes')
        .where('cond', isEqualTo: cond)
        .snapshots()
        .map((s) => s.docs.map(_fromDoc).toList());
  }

  Future<void> votar(
    String enqueteId,
    String novaOpcaoId,
    String userId,
  ) async {
    final enqueteRef = _firestore.collection('enquetes').doc(enqueteId);
    final votoRef = enqueteRef.collection('votos').doc(userId);

    await _firestore.runTransaction((transaction) async {
      final enqueteSnap = await transaction.get(enqueteRef);
      final votoSnap = await transaction.get(votoRef);

      final List opcoes = List.from(
        (enqueteSnap.data()?['opcoes'] ?? []) as List,
      );

      String? opcaoAntiga;
      if (votoSnap.exists) {
        opcaoAntiga = (votoSnap.data()?['opcaoId'] ?? '').toString();
      }

      if (opcaoAntiga != null && opcaoAntiga.isNotEmpty) {
        final indexAntigo = opcoes.indexWhere((o) => o['id'] == opcaoAntiga);
        if (indexAntigo != -1) {
          opcoes[indexAntigo]['votos'] =
              (opcoes[indexAntigo]['votos'] ?? 0) - 1;
        }
      }

      final indexNovo = opcoes.indexWhere((o) => o['id'] == novaOpcaoId);
      if (indexNovo != -1) {
        opcoes[indexNovo]['votos'] = (opcoes[indexNovo]['votos'] ?? 0) + 1;
      }

      transaction.update(enqueteRef, {'opcoes': opcoes});

      transaction.set(votoRef, {
        'opcaoId': novaOpcaoId,
        'userId': userId,
        'atualizadoEm': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> removerVoto(String enqueteId, String userId) async {
    final enqueteRef = _firestore.collection('enquetes').doc(enqueteId);
    final votoRef = enqueteRef.collection('votos').doc(userId);

    await _firestore.runTransaction((tx) async {
      final enqueteSnap = await tx.get(enqueteRef);
      final votoSnap = await tx.get(votoRef);

      if (!enqueteSnap.exists) throw Exception('Enquete não encontrada.');
      if (!votoSnap.exists) return;

      final dataVoto = votoSnap.data() ?? {};
      final opcaoAntiga = (dataVoto['opcaoId'] ?? '').toString();
      if (opcaoAntiga.trim().isEmpty) {
        tx.delete(votoRef);
        return;
      }

      final List opcoes = List.from(
        (enqueteSnap.data()?['opcoes'] ?? []) as List,
      );

      final indexAntigo = opcoes.indexWhere((o) => o['id'] == opcaoAntiga);
      if (indexAntigo != -1) {
        final atual = (opcoes[indexAntigo]['votos'] ?? 0);
        final atualInt = (atual is int) ? atual : int.tryParse('$atual') ?? 0;
        opcoes[indexAntigo]['votos'] = (atualInt - 1).clamp(0, 1 << 30);
      }

      tx.update(enqueteRef, {'opcoes': opcoes});
      tx.delete(votoRef);
    });
  }

  Future<void> atualizarEnquete({
    required String enqueteId,
    required String titulo,
    required String descricao,
    required DateTime expiracao,
    required List<Map<String, dynamic>> opcoes,
  }) async {
    final ref = _firestore.collection('enquetes').doc(enqueteId);

    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Enquete não encontrada.');

      final data = (snap.data() ?? {});
      final List opcoesAtual = List.from(data['opcoes'] ?? []);

      final Map<String, int> votosPorId = {};
      for (final o in opcoesAtual) {
        final m = Map<String, dynamic>.from(o as Map);
        final id = (m['id'] ?? '').toString();
        final votosRaw = m['votos'];
        final votos = (votosRaw is int)
            ? votosRaw
            : int.tryParse('$votosRaw') ?? 0;
        if (id.isNotEmpty) votosPorId[id] = votos;
      }

      if (opcoes.length < 2) {
        throw Exception('A enquete deve ter no mínimo 2 opções.');
      }

      final ids = <String>{};
      final opcoesNovas = <Map<String, dynamic>>[];

      for (final o in opcoes) {
        final id = (o['id'] ?? '').toString().trim();
        final texto = (o['texto'] ?? '').toString().trim();

        if (id.isEmpty) throw Exception('Opção sem id.');
        if (texto.isEmpty) throw Exception('Nenhuma opção pode ficar vazia.');
        if (ids.contains(id)) throw Exception('Ids de opções duplicados.');
        ids.add(id);

        opcoesNovas.add({
          'id': id,
          'texto': texto,

          'votos': votosPorId[id] ?? 0,
        });
      }

      tx.set(ref, {
        'titulo': titulo,
        'descricao': descricao,
        'expiracao': Timestamp.fromDate(expiracao),
        'opcoes': opcoesNovas,
      }, SetOptions(merge: true));
    });
  }
}
