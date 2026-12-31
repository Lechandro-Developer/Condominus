import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PendenciasService {
  static final _db = FirebaseFirestore.instance;

  // =========================
  // API PRINCIPAL
  // =========================

  /// Total de pendências do DIA (default: hoje) do condomínio.
  /// Soma:
  /// - reclamações abertas
  /// - manutenções abertas
  /// - avisos vencendo hoje
  /// - assembleias hoje
  /// - reservas do dia
  Stream<int> pendenciasDoDiaStream({required String cond, DateTime? dia}) {
    if (cond.trim().isEmpty) return const Stream.empty();

    final d = dia ?? DateTime.now();
    final start = _startOfDay(d);
    final end = _endOfDayExclusive(d);

    final reservas$ = _qtdReservasDoDia(cond: cond, start: start, end: end);
    final avisos$ = _qtdAvisosVencendoNoDia(cond: cond, start: start, end: end);
    final assembleias$ = _qtdAssembleiasNoDia(
      cond: cond,
      start: start,
      end: end,
    );
    final reclamacoes$ = _qtdReclamacoesAbertas(cond: cond);
    final manutencao$ = _qtdManutencoesAbertas(cond: cond);

    return _combineCounts([
      reservas$,
      avisos$,
      assembleias$,
      reclamacoes$,
      manutencao$,
    ]);
  }

  Stream<int> pendenciasDoDiaStreamPorUser({DateTime? dia}) async* {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      yield 0;
      return;
    }

    final userDoc = await _db.collection('users').doc(user.uid).get();
    final cond = userDoc.data()?['cond']?.toString() ?? '';
    if (cond.trim().isEmpty) {
      yield 0;
      return;
    }

    yield* pendenciasDoDiaStream(cond: cond, dia: dia);
  }

  // =========================
  // ===STREAMS DE CONTAGEM===
  // =========================

  /// reservas: coleção "reservas" com campo Timestamp "data" e campo "cond"
  Stream<int> _qtdReservasDoDia({
    required String cond,
    required DateTime start,
    required DateTime end,
  }) {
    return _db
        .collection('reservas')
        .where('cond', isEqualTo: cond)
        .where('data', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('data', isLessThan: Timestamp.fromDate(end))
        .snapshots()
        .map((s) => s.docs.length);
  }

  /// avisos: coleção "avisos" com campo Timestamp "expiracao" e campo "cond"
  Stream<int> _qtdAvisosVencendoNoDia({
    required String cond,
    required DateTime start,
    required DateTime end,
  }) {
    return _db
        .collection('avisos')
        .where('cond', isEqualTo: cond)
        .where('expiracao', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('expiracao', isLessThan: Timestamp.fromDate(end))
        .snapshots()
        .map((s) => s.docs.length);
  }

  /// assembleias: coleção "assembleias" com campo Timestamp "dataAssembleia" e campo "cond"
  Stream<int> _qtdAssembleiasNoDia({
    required String cond,
    required DateTime start,
    required DateTime end,
  }) {
    final q = _db
        .collection('assembleias')
        .where('cond', isEqualTo: cond)
        .where(
          'dataAssembleia',
          isGreaterThanOrEqualTo: Timestamp.fromDate(start),
        )
        .where('dataAssembleia', isLessThan: Timestamp.fromDate(end))
        .where('status', isEqualTo: 'agendada');

    return q.snapshots().map((s) => s.docs.length);
  }

  Stream<int> _qtdReclamacoesAbertas({required String cond}) {
    Query<Map<String, dynamic>> q = _db
        .collection('reclamacoes')
        .where('cond', isEqualTo: cond);

    q = q.where('status', isEqualTo: 'aberta');

    return q.snapshots().map((s) => s.docs.length);
  }

  Stream<int> _qtdManutencoesAbertas({required String cond}) {
    Query<Map<String, dynamic>> q = _db
        .collection('manutencao') // <-- CONFERE O NOME DA COLEÇÃO
        .where('cond', isEqualTo: cond);

    // Se você tem status:
    q = q.where('status', isEqualTo: 'Em andamento');

    return q.snapshots().map((s) => s.docs.length);
  }

  // =========================
  // COMBINADOR (SEM RXDART)
  // =========================

  Stream<int> _combineCounts(List<Stream<int>> streams) {
    final controller = StreamController<int>.broadcast();
    final subs = <StreamSubscription<int>>[];
    final latest = List<int?>.filled(streams.length, null);

    void emit() {
      if (latest.any((v) => v == null)) return;
      final total = latest.fold<int>(0, (sum, v) => sum + (v ?? 0));
      controller.add(total);
    }

    for (int i = 0; i < streams.length; i++) {
      subs.add(
        streams[i].listen((value) {
          latest[i] = value;
          emit();
        }, onError: controller.addError),
      );
    }

    controller.onCancel = () async {
      for (final s in subs) {
        await s.cancel();
      }
      await controller.close();
    };

    return controller.stream;
  }

  // =========================
  // DATA HELPERS
  // =========================

  DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _endOfDayExclusive(DateTime d) =>
      _startOfDay(d).add(const Duration(days: 1));

  Stream<int> debugReservasHojeStream({required String cond, DateTime? dia}) =>
      _qtdReservasDoDia(
        cond: cond,
        start: _startOfDay(dia ?? DateTime.now()),
        end: _endOfDayExclusive(dia ?? DateTime.now()),
      );

  Stream<int> debugAvisosVencendoStream({
    required String cond,
    DateTime? dia,
  }) => _qtdAvisosVencendoNoDia(
    cond: cond,
    start: _startOfDay(dia ?? DateTime.now()),
    end: _endOfDayExclusive(dia ?? DateTime.now()),
  );

  Stream<int> debugAssembleiasHojeStream({
    required String cond,
    DateTime? dia,
  }) => _qtdAssembleiasNoDia(
    cond: cond,
    start: _startOfDay(dia ?? DateTime.now()),
    end: _endOfDayExclusive(dia ?? DateTime.now()),
  );

  Stream<int> debugReclamacoesAbertasStream({required String cond}) =>
      _qtdReclamacoesAbertas(cond: cond);

  Stream<int> debugManutencoesAbertasStream({required String cond}) =>
      _qtdManutencoesAbertas(cond: cond);
}
