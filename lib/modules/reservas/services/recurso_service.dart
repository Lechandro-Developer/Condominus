import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/recurso_model.dart';

class RecursoService {
  final _collection = FirebaseFirestore.instance.collection('recursos_reserva');

  Stream<List<RecursoModel>> listarRecursos() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Stream.empty();

    final userDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);

    return userDoc.snapshots().asyncExpand((snapshot) {
      final cond = snapshot.data()?['cond'] ?? '';
      if (cond.isEmpty) return const Stream.empty();

      return _collection
          .where('cond', isEqualTo: cond)
          .orderBy('nome')
          .snapshots()
          .map(
            (snap) =>
                snap.docs.map((d) => RecursoModel.fromFirestore(d)).toList(),
          );
    });
  }

  Future<void> criarRecurso({
    required String nome,
    String? descricao,
    required bool diaTodo,
    required List<Map<String, String>> periodos,
    double? valor,
    double? valorDiaUtil,
    double? valorFimSemanaFeriado,
    List<AdicionalRecursoModel> adicionais = const [],
    bool exigirAceiteContrato = false,
    String? contratoReservaTexto,
    String? contratoReservaVersao,
    int horasMinimasCancelamentoSemMulta = 24,
    bool aplicarMultaPorCancelamentoForaPrazo = false,
    double? valorMultaCancelamento,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Usuário não autenticado');

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final cond = userDoc.data()?['cond'] ?? '';
    if (cond.isEmpty) throw Exception('Usuário sem condomínio');

    _validarPeriodos(diaTodo: diaTodo, periodos: periodos);
    _validarValores(
      valor: valor,
      valorDiaUtil: valorDiaUtil,
      valorFimSemanaFeriado: valorFimSemanaFeriado,
      valorMultaCancelamento: valorMultaCancelamento,
      adicionais: adicionais,
    );
    _validarContrato(
      exigirAceiteContrato: exigirAceiteContrato,
      contratoReservaTexto: contratoReservaTexto,
    );
    _validarCancelamento(
      horasMinimasCancelamentoSemMulta: horasMinimasCancelamentoSemMulta,
    );

    final periodosFinal = diaTodo ? _periodoDiaTodo() : periodos;

    await _collection.add({
      'nome': nome.trim(),
      'descricao': (descricao ?? '').trim(),
      'cond': cond,
      'diaTodo': diaTodo,
      'periodos': periodosFinal,
      'criadoEm': FieldValue.serverTimestamp(),
      if (valor != null) 'valor': valor,
      if (valorDiaUtil != null) 'valorDiaUtil': valorDiaUtil,
      if (valorFimSemanaFeriado != null)
        'valorFimSemanaFeriado': valorFimSemanaFeriado,
      'adicionais': adicionais.map((e) => e.toMap()).toList(),
      'exigirAceiteContrato': exigirAceiteContrato,
      'contratoReservaTexto': (contratoReservaTexto ?? '').trim(),
      'contratoReservaVersao': (contratoReservaVersao ?? 'v1').trim().isEmpty
          ? 'v1'
          : (contratoReservaVersao ?? 'v1').trim(),
      'horasMinimasCancelamentoSemMulta': horasMinimasCancelamentoSemMulta,
      'aplicarMultaPorCancelamentoForaPrazo':
          aplicarMultaPorCancelamentoForaPrazo,
      if (valorMultaCancelamento != null)
        'valorMultaCancelamento': valorMultaCancelamento,
    });
  }

  Future<void> atualizarRecurso({
    required String id,
    required String nome,
    required String descricao,
    required bool diaTodo,
    required List<Map<String, String>> periodos,
    double? valor,
    double? valorDiaUtil,
    double? valorFimSemanaFeriado,
    List<AdicionalRecursoModel> adicionais = const [],
    bool exigirAceiteContrato = false,
    String? contratoReservaTexto,
    String? contratoReservaVersao,
    int horasMinimasCancelamentoSemMulta = 24,
    bool aplicarMultaPorCancelamentoForaPrazo = false,
    double? valorMultaCancelamento,
  }) async {
    _validarPeriodos(diaTodo: diaTodo, periodos: periodos);
    _validarValores(
      valor: valor,
      valorDiaUtil: valorDiaUtil,
      valorFimSemanaFeriado: valorFimSemanaFeriado,
      valorMultaCancelamento: valorMultaCancelamento,
      adicionais: adicionais,
    );
    _validarContrato(
      exigirAceiteContrato: exigirAceiteContrato,
      contratoReservaTexto: contratoReservaTexto,
    );
    _validarCancelamento(
      horasMinimasCancelamentoSemMulta: horasMinimasCancelamentoSemMulta,
    );

    final periodosFinal = diaTodo ? _periodoDiaTodo() : periodos;

    await _collection.doc(id).update({
      'nome': nome.trim(),
      'descricao': descricao.trim(),
      'diaTodo': diaTodo,
      'periodos': periodosFinal,
      'atualizadoEm': FieldValue.serverTimestamp(),
      if (valor != null) 'valor': valor else 'valor': FieldValue.delete(),
      if (valorDiaUtil != null)
        'valorDiaUtil': valorDiaUtil
      else
        'valorDiaUtil': FieldValue.delete(),
      if (valorFimSemanaFeriado != null)
        'valorFimSemanaFeriado': valorFimSemanaFeriado
      else
        'valorFimSemanaFeriado': FieldValue.delete(),
      'adicionais': adicionais.map((e) => e.toMap()).toList(),
      'exigirAceiteContrato': exigirAceiteContrato,
      'contratoReservaTexto': (contratoReservaTexto ?? '').trim(),
      'contratoReservaVersao': (contratoReservaVersao ?? 'v1').trim().isEmpty
          ? 'v1'
          : (contratoReservaVersao ?? 'v1').trim(),
      'horasMinimasCancelamentoSemMulta': horasMinimasCancelamentoSemMulta,
      'aplicarMultaPorCancelamentoForaPrazo':
          aplicarMultaPorCancelamentoForaPrazo,
      if (valorMultaCancelamento != null)
        'valorMultaCancelamento': valorMultaCancelamento
      else
        'valorMultaCancelamento': FieldValue.delete(),
    });
  }

  Future<void> excluirRecurso(String id) async {
    await _collection.doc(id).delete();
  }

  Future<bool> isFeriado({required String cond, required DateTime data}) async {
    try {
      final inicio = DateTime(data.year, data.month, data.day);
      final fim = inicio.add(const Duration(days: 1));

      final snap = await FirebaseFirestore.instance
          .collection('feriados')
          .where('cond', isEqualTo: cond)
          .where('data', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
          .where('data', isLessThan: Timestamp.fromDate(fim))
          .limit(1)
          .get();

      return snap.docs.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  List<Map<String, String>> _periodoDiaTodo() => const [
    {'inicio': '00:00', 'fim': '23:59'},
  ];

  void _validarValores({
    double? valor,
    double? valorDiaUtil,
    double? valorFimSemanaFeriado,
    double? valorMultaCancelamento,
    required List<AdicionalRecursoModel> adicionais,
  }) {
    if (valor != null && valor < 0) {
      throw Exception('Valor da reserva inválido.');
    }

    if (valorDiaUtil != null && valorDiaUtil < 0) {
      throw Exception('Valor de segunda a sexta inválido.');
    }

    if (valorFimSemanaFeriado != null && valorFimSemanaFeriado < 0) {
      throw Exception('Valor de sábado/domingo/feriado inválido.');
    }

    if (valorMultaCancelamento != null && valorMultaCancelamento < 0) {
      throw Exception('Valor da multa inválido.');
    }

    for (final item in adicionais) {
      if (item.nome.trim().isEmpty) {
        throw Exception('Todo adicional precisa ter nome.');
      }
      if (item.valor < 0) {
        throw Exception('O valor do adicional "${item.nome}" é inválido.');
      }
    }
  }

  void _validarContrato({
    required bool exigirAceiteContrato,
    required String? contratoReservaTexto,
  }) {
    if (exigirAceiteContrato && (contratoReservaTexto ?? '').trim().isEmpty) {
      throw Exception('Informe os termos do contrato da reserva.');
    }
  }

  void _validarCancelamento({required int horasMinimasCancelamentoSemMulta}) {
    if (horasMinimasCancelamentoSemMulta < 0) {
      throw Exception('Prazo de cancelamento inválido.');
    }
  }

  void _validarPeriodos({
    required bool diaTodo,
    required List<Map<String, String>> periodos,
  }) {
    if (diaTodo) return;

    if (periodos.isEmpty) {
      throw Exception('Adicione pelo menos 1 período.');
    }

    for (final p in periodos) {
      final ini = p['inicio'];
      final fim = p['fim'];

      if (ini == null || fim == null || ini.isEmpty || fim.isEmpty) {
        throw Exception('Período inválido: informe início e fim.');
      }

      final iniMin = _hhmmToMinutes(ini);
      final fimMin = _hhmmToMinutes(fim);

      if (iniMin >= fimMin) {
        throw Exception('Período inválido: início deve ser antes do fim.');
      }
    }

    final sorted = [...periodos]
      ..sort(
        (a, b) => _hhmmToMinutes(
          a['inicio']!,
        ).compareTo(_hhmmToMinutes(b['inicio']!)),
      );

    for (int i = 0; i < sorted.length - 1; i++) {
      final fimAtual = _hhmmToMinutes(sorted[i]['fim']!);
      final iniProximo = _hhmmToMinutes(sorted[i + 1]['inicio']!);

      if (fimAtual > iniProximo) {
        throw Exception('Os períodos não podem se sobrepor.');
      }
    }
  }

  int _hhmmToMinutes(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) throw Exception('Horário inválido: $hhmm');

    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);

    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      throw Exception('Horário inválido: $hhmm');
    }

    return h * 60 + m;
  }
}
