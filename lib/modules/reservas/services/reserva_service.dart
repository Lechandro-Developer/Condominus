import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/recurso_model.dart';
import '../models/reserva_model.dart';

class ReservaService {
  final _collection = FirebaseFirestore.instance.collection('reservas');
  final _users = FirebaseFirestore.instance.collection('users');
  final _recursos = FirebaseFirestore.instance.collection('recursos_reserva');

  static const String statusAtiva = 'ativa';
  static const String statusCancelada = 'cancelada';
  static const String statusExpirada = 'expirada';
  static const String statusConcluida = 'concluida';

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _endOfDayExclusive(DateTime d) =>
      _startOfDay(d).add(const Duration(days: 1));

  Query<Map<String, dynamic>> _queryAtivasBase() {
    return _collection.where('status', isEqualTo: statusAtiva);
  }

  Future<RecursoModel?> obterRecurso(String recursoId) async {
    final doc = await _recursos.doc(recursoId).get();
    if (!doc.exists) return null;
    return RecursoModel.fromFirestore(doc);
  }

  Stream<int> quantidadeReservasDoDiaStream({
    required String cond,
    DateTime? dia,
  }) {
    if (cond.trim().isEmpty) return Stream.value(0);

    final d = dia ?? DateTime.now();
    final start = _startOfDay(d);
    final end = _endOfDayExclusive(d);

    return _queryAtivasBase()
        .where('cond', isEqualTo: cond)
        .where('data', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('data', isLessThan: Timestamp.fromDate(end))
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  Stream<int> quantidadeReservasDoDiaStreamPorUser({DateTime? dia}) async* {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      yield 0;
      return;
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final cond = userDoc.data()?['cond']?.toString() ?? '';
    if (cond.trim().isEmpty) {
      yield 0;
      return;
    }

    yield* quantidadeReservasDoDiaStream(cond: cond, dia: dia);
  }

  Future<bool> moradorJaReservouNoDia({
    required String cond,
    required String recursoId,
    required String moradorId,
    required DateTime diaDateOnly,
  }) async {
    if (moradorId.trim().isEmpty) return false;

    final start = _startOfDay(diaDateOnly);
    final end = _endOfDayExclusive(diaDateOnly);

    final snap = await _queryAtivasBase()
        .where('cond', isEqualTo: cond)
        .where('recursoId', isEqualTo: recursoId)
        .where('moradorId', isEqualTo: moradorId)
        .where('data', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('data', isLessThan: Timestamp.fromDate(end))
        .limit(1)
        .get();

    return snap.docs.isNotEmpty;
  }

  Future<void> criarReserva(ReservaModel reserva) async {
    final data = reserva.toMap();
    data['status'] = statusAtiva;

    data['valorTotalComMulta'] =
        reserva.valorTotalComMulta ??
        reserva.valorTotal ??
        reserva.valor ??
        0.0;

    await _collection.add(data);
  }

  Future<void> cancelarReserva({
    required String id,
    String? motivoCancelamento,
    String? canceladaPorId,
    String? canceladaPorNome,
    String? canceladaPorTipo,
  }) async {
    final doc = await _collection.doc(id).get();
    if (!doc.exists) {
      throw Exception('Reserva não encontrada.');
    }

    final reserva = ReservaModel.fromMap(doc.data()!, doc.id);
    final recurso = await obterRecurso(reserva.recursoId);

    final agora = DateTime.now();
    final horasMinimas = recurso?.horasMinimasCancelamentoSemMulta ?? 24;
    final prazoLimite = reserva.data.subtract(Duration(hours: horasMinimas));
    final foraPrazo = agora.isAfter(prazoLimite);

    final aplicaMulta =
        (recurso?.aplicarMultaPorCancelamentoForaPrazo ?? false) && foraPrazo;

    final totalOriginal = (reserva.valorTotal ?? reserva.valor ?? 0).toDouble();

    final valorMulta = aplicaMulta
        ? ((recurso?.valorMultaCancelamento ?? 0) > 0
              ? (recurso!.valorMultaCancelamento ?? 0).toDouble()
              : totalOriginal)
        : 0.0;

    final valorTotalComMulta = totalOriginal + valorMulta;

    await _collection.doc(id).update({
      'status': statusCancelada,
      'canceladaEm': FieldValue.serverTimestamp(),
      'canceladaPorId': canceladaPorId,
      'canceladaPorNome': canceladaPorNome,
      'canceladaPorTipo': canceladaPorTipo,
      'motivoCancelamento': (motivoCancelamento ?? '').trim(),
      'cancelamentoForaPrazo': foraPrazo,
      'prazoLimiteCancelamento': Timestamp.fromDate(prazoLimite),
      'geraMultaCancelamento': aplicaMulta,
      'valorMultaCancelamento': valorMulta,
      'valorTotalComMulta': valorTotalComMulta,
    });
  }

  Future<ReservaModel> _enriquecerReserva(ReservaModel reserva) async {
    final blocoAtual = (reserva.bloco ?? '').trim();
    final apartamentoAtual = (reserva.apartamento ?? '').trim();

    if (blocoAtual.isNotEmpty && apartamentoAtual.isNotEmpty) {
      return reserva;
    }

    if (reserva.moradorId.trim().isEmpty) return reserva;

    try {
      final userDoc = await _users.doc(reserva.moradorId).get();
      final data = userDoc.data();
      if (data == null) return reserva;

      final blocoUser = data['bloco']?.toString().trim();
      final apartamentoUser = data['apartamento']?.toString().trim();

      return reserva.copyWith(
        bloco: blocoAtual.isNotEmpty ? blocoAtual : blocoUser,
        apartamento: apartamentoAtual.isNotEmpty
            ? apartamentoAtual
            : apartamentoUser,
      );
    } catch (_) {
      return reserva;
    }
  }

  Future<List<ReservaModel>> _enriquecerLista(
    List<ReservaModel> reservas,
  ) async {
    return Future.wait(reservas.map(_enriquecerReserva));
  }

  Stream<List<ReservaModel>> listarReservasPorCond(String cond) {
    return _collection
        .where('cond', isEqualTo: cond)
        .orderBy('data', descending: false)
        .snapshots()
        .asyncMap((snap) async {
          final lista = snap.docs
              .map((d) => ReservaModel.fromMap(d.data(), d.id))
              .toList();

          return _enriquecerLista(lista);
        });
  }

  Stream<List<ReservaModel>> listarReservasDoMorador({
    required String cond,
    required String moradorId,
  }) {
    return _collection
        .where('cond', isEqualTo: cond)
        .where('moradorId', isEqualTo: moradorId)
        .orderBy('data', descending: false)
        .snapshots()
        .asyncMap((snap) async {
          final lista = snap.docs
              .map((d) => ReservaModel.fromMap(d.data(), d.id))
              .toList();

          return _enriquecerLista(lista);
        });
  }

  Future<bool> existeConflitoNoDia({
    required String cond,
    required String recursoId,
    required DateTime diaDateOnly,
  }) async {
    final start = _startOfDay(diaDateOnly);
    final end = _endOfDayExclusive(diaDateOnly);

    final snap = await _queryAtivasBase()
        .where('cond', isEqualTo: cond)
        .where('recursoId', isEqualTo: recursoId)
        .where('data', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('data', isLessThan: Timestamp.fromDate(end))
        .limit(1)
        .get();

    return snap.docs.isNotEmpty;
  }

  Future<bool> existeConflitoPeriodo({
    required String cond,
    required String recursoId,
    required DateTime diaDateOnly,
    required String periodoInicio,
  }) async {
    final start = _startOfDay(diaDateOnly);
    final end = _endOfDayExclusive(diaDateOnly);

    final snap = await _queryAtivasBase()
        .where('cond', isEqualTo: cond)
        .where('recursoId', isEqualTo: recursoId)
        .where('periodoInicio', isEqualTo: periodoInicio)
        .where('data', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('data', isLessThan: Timestamp.fromDate(end))
        .limit(1)
        .get();

    return snap.docs.isNotEmpty;
  }

  Future<Map<DateTime, Set<String>>> carregarOcupadosDoMes({
    required String cond,
    required String recursoId,
    required DateTime mes,
    required bool diaTodo,
  }) async {
    final start = DateTime(mes.year, mes.month, 1);
    final end = DateTime(mes.year, mes.month + 1, 1);

    final snap = await _queryAtivasBase()
        .where('cond', isEqualTo: cond)
        .where('recursoId', isEqualTo: recursoId)
        .where('data', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('data', isLessThan: Timestamp.fromDate(end))
        .get();

    final map = <DateTime, Set<String>>{};

    for (final doc in snap.docs) {
      final data = doc.data();
      final dt = (data['data'] as Timestamp).toDate();
      final key = _dateOnly(dt);

      map.putIfAbsent(key, () => <String>{});

      final tipo = (data['tipo'] ?? '').toString().trim();
      final ini = (data['periodoInicio'] ?? '').toString().trim();

      if (diaTodo || tipo == 'dia') {
        map[key]!.add('dia');
      } else {
        if (ini.isNotEmpty) {
          map[key]!.add(ini);
        }
      }
    }

    return map;
  }

  Future<Set<String>> carregarOcupadosDoDia({
    required String cond,
    required String recursoId,
    required DateTime diaDateOnly,
    required bool diaTodo,
  }) async {
    final start = _startOfDay(diaDateOnly);
    final end = _endOfDayExclusive(diaDateOnly);

    final snap = await _queryAtivasBase()
        .where('cond', isEqualTo: cond)
        .where('recursoId', isEqualTo: recursoId)
        .where('data', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('data', isLessThan: Timestamp.fromDate(end))
        .get();

    final set = <String>{};

    for (final doc in snap.docs) {
      final data = doc.data();
      final tipo = (data['tipo'] ?? '').toString().trim();
      final ini = (data['periodoInicio'] ?? '').toString().trim();

      if (diaTodo || tipo == 'dia') {
        set.add('dia');
      } else {
        if (ini.isNotEmpty) {
          set.add(ini);
        }
      }
    }

    return set;
  }
}
