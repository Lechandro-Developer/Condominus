import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:projeto_condomin/modules/assembleias/models/assembleias_model.dart';
import 'package:projeto_condomin/modules/notificacoes/services/notificacoes_service.dart';

class AssembleiasService {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  // ignore: unused_element
  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static Future<Map<String, dynamic>> _dadosUsuarioAtual() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('Usuário não autenticado');
    }

    final doc = await _db.collection('users').doc(user.uid).get();
    final data = doc.data() ?? {};

    return {
      'id': user.uid,
      'nome': (data['nome'] ?? '').toString(),
      'role': (data['role'] ?? '').toString().trim().toLowerCase(),
      'cond': (data['cond'] ?? '').toString().trim(),
      'bloco': (data['bloco'] ?? '').toString(),
      'apartamento': (data['apartamento'] ?? '').toString(),
    };
  }

  static Future<void> criarAssembleia({
    required String titulo,
    required String tipo,
    required String descricao,
    required String local,
    required DateTime dataHora,
  }) async {
    final usuario = await _dadosUsuarioAtual();

    if (usuario['role'] != 'sindico') {
      throw Exception('Apenas síndicos podem criar assembleias');
    }

    final cond = usuario['cond'] as String;

    if (titulo.trim().isEmpty) {
      throw Exception('Informe o título');
    }

    if (dataHora.isBefore(DateTime.now().add(const Duration(hours: 2)))) {
      throw Exception(
        'A assembleia deve ser criada com pelo menos 2h de antecedência.',
      );
    }

    final diaOnly = DateTime(dataHora.year, dataHora.month, dataHora.day);

    final assembleiaRef = await _db.collection('assembleias').add({
      'titulo': titulo.trim(),
      'tipo': tipo,
      'descricao': descricao.trim(),
      'local': local.trim(),
      'status': 'agendada',
      'ocupandoAgenda': true,
      'cond': cond,
      'dataDia': Timestamp.fromDate(diaOnly),
      'dataAssembleia': Timestamp.fromDate(dataHora),
      'iniciadaEm': null,
      'encerradaEm': null,
      'resumoAta': '',
      'presencas': <Map<String, dynamic>>[],
      'criadoEm': FieldValue.serverTimestamp(),
    });

    final usuariosSnap = await _db
        .collection('users')
        .where('cond', isEqualTo: cond)
        .get();

    for (final u in usuariosSnap.docs) {
      if (u.id == usuario['id']) continue;

      final role = (u.data()['role'] ?? '').toString().trim().toLowerCase();
      if (role != 'morador') continue;

      await NotificacoesService.adicionarParaUser(
        userId: u.id,
        titulo: 'Assembleia agendada',
        descricao: titulo.trim(),
        tipo: 'assembleia',
        rota: '/assembleias',
        refId: assembleiaRef.id,
      );
    }
  }

  static Future<void> iniciarAssembleia({required String assembleiaId}) async {
    final usuario = await _dadosUsuarioAtual();

    if (usuario['role'] != 'sindico') {
      throw Exception('Apenas síndicos podem iniciar a assembleia');
    }

    final ref = _db.collection('assembleias').doc(assembleiaId);
    final snap = await ref.get();

    if (!snap.exists) {
      throw Exception('Assembleia não encontrada');
    }

    final data = snap.data() ?? {};
    final status = (data['status'] ?? '').toString().trim().toLowerCase();

    if (status == 'cancelada') {
      throw Exception('Essa assembleia foi cancelada');
    }

    if (status == 'encerrada') {
      throw Exception('Essa assembleia já foi encerrada');
    }

    await ref.update({
      'status': 'andamento',
      'iniciadaEm': FieldValue.serverTimestamp(),
    });

    final cond = (data['cond'] ?? '').toString().trim();
    final titulo = (data['titulo'] ?? 'Assembleia').toString();

    final usuariosSnap = await _db
        .collection('users')
        .where('cond', isEqualTo: cond)
        .get();

    for (final u in usuariosSnap.docs) {
      final role = (u.data()['role'] ?? '').toString().trim().toLowerCase();
      if (role != 'morador') continue;

      await NotificacoesService.adicionarParaUser(
        userId: u.id,
        titulo: 'Assembleia iniciada',
        descricao: '$titulo já está em andamento. Confirme sua presença.',
        tipo: 'assembleia',
        rota: '/assembleias',
        refId: assembleiaId,
      );
    }
  }

  static Future<void> encerrarAssembleia({required String assembleiaId}) async {
    final usuario = await _dadosUsuarioAtual();

    if (usuario['role'] != 'sindico') {
      throw Exception('Apenas síndicos podem encerrar a assembleia');
    }

    await _db.collection('assembleias').doc(assembleiaId).update({
      'status': 'encerrada',
      'encerradaEm': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> confirmarPresenca({required String assembleiaId}) async {
    final usuario = await _dadosUsuarioAtual();

    if (usuario['role'] != 'morador') {
      throw Exception('Apenas moradores podem confirmar presença');
    }

    final ref = _db.collection('assembleias').doc(assembleiaId);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);

      if (!snap.exists) {
        throw Exception('Assembleia não encontrada');
      }

      final data = snap.data() ?? {};
      final status = (data['status'] ?? '').toString().trim().toLowerCase();

      if (status != 'andamento' && status != 'encerrada') {
        throw Exception('A assembleia não está disponível para presença');
      }

      final presencasRaw = (data['presencas'] as List?) ?? [];
      final presencas = presencasRaw
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      final jaConfirmou = presencas.any(
        (e) => (e['userId'] ?? '').toString() == usuario['id'],
      );

      if (jaConfirmou) return;

      presencas.add({
        'userId': usuario['id'],
        'nome': usuario['nome'],
        'bloco': usuario['bloco'],
        'apartamento': usuario['apartamento'],
        'confirmadoEm': Timestamp.now(),
        'confirmadoPor': 'morador',
        'confirmadoPorId': usuario['id'],
      });

      tx.update(ref, {'presencas': presencas});
    });
  }

  static Future<void> salvarAta({
    required String assembleiaId,
    required String titulo,
    required String resumoAta,
  }) async {
    final usuario = await _dadosUsuarioAtual();

    if (usuario['role'] != 'sindico') {
      throw Exception('Apenas síndicos podem salvar a ata');
    }

    await _db.collection('assembleias').doc(assembleiaId).update({
      'titulo': titulo.trim(),
      'resumoAta': resumoAta.trim(),
    });
  }

  static Stream<AssembleiaModel?> streamPorId(String assembleiaId) {
    return _db
        .collection('assembleias')
        .doc(assembleiaId)
        .snapshots()
        .map((doc) => doc.exists ? AssembleiaModel.fromFirestore(doc) : null);
  }

  static Future<List<Map<String, dynamic>>> buscarMoradoresDoCondominio({
    String busca = '',
  }) async {
    final usuario = await _dadosUsuarioAtual();

    if (usuario['role'] != 'sindico') {
      throw Exception('Apenas síndicos podem buscar moradores');
    }

    final cond = usuario['cond'] as String;

    final snap = await _db
        .collection('users')
        .where('cond', isEqualTo: cond)
        .where('role', isEqualTo: 'morador')
        .get();

    final q = busca.trim().toLowerCase();

    final lista = snap.docs
        .map((d) {
          final m = d.data();
          return {
            'id': d.id,
            'nome': (m['nome'] ?? '').toString(),
            'bloco': (m['bloco'] ?? '').toString(),
            'apartamento': (m['apartamento'] ?? '').toString(),
          };
        })
        .where((m) {
          if (q.isEmpty) return true;

          return (m['nome'] as String).toLowerCase().contains(q) ||
              (m['bloco'] as String).toLowerCase().contains(q) ||
              (m['apartamento'] as String).toLowerCase().contains(q);
        })
        .toList();

    lista.sort((a, b) => (a['nome'] as String).compareTo(b['nome'] as String));
    return lista;
  }

  static Future<void> adicionarPresencaManual({
    required String assembleiaId,
    required String moradorId,
    required String nome,
    required String bloco,
    required String apartamento,
  }) async {
    final usuario = await _dadosUsuarioAtual();

    if (usuario['role'] != 'sindico') {
      throw Exception('Apenas síndicos podem adicionar presença manual');
    }

    final ref = _db.collection('assembleias').doc(assembleiaId);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);

      if (!snap.exists) {
        throw Exception('Assembleia não encontrada');
      }

      final data = snap.data() ?? {};
      final presencasRaw = (data['presencas'] as List?) ?? [];
      final presencas = presencasRaw
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      final jaExiste = presencas.any(
        (e) => (e['userId'] ?? '').toString() == moradorId,
      );

      if (jaExiste) {
        throw Exception('Esse morador já está na lista de presença');
      }

      presencas.add({
        'userId': moradorId,
        'nome': nome,
        'bloco': bloco,
        'apartamento': apartamento,
        'confirmadoEm': Timestamp.now(),
        'confirmadoPor': 'sindico',
        'confirmadoPorId': usuario['id'],
      });

      tx.update(ref, {'presencas': presencas});
    });
  }

  static Future<void> removerPresenca({
    required String assembleiaId,
    required String userId,
  }) async {
    final usuario = await _dadosUsuarioAtual();

    if (usuario['role'] != 'sindico') {
      throw Exception('Apenas síndicos podem remover presença');
    }

    final ref = _db.collection('assembleias').doc(assembleiaId);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);

      if (!snap.exists) {
        throw Exception('Assembleia não encontrada');
      }

      final data = snap.data() ?? {};
      final presencasRaw = (data['presencas'] as List?) ?? [];
      final presencas = presencasRaw
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      presencas.removeWhere((e) => (e['userId'] ?? '').toString() == userId);

      tx.update(ref, {'presencas': presencas});
    });
  }
}

