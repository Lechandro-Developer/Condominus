import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../models/visitante_model.dart';

class VisitantesService {
  final _col = FirebaseFirestore.instance.collection('visitantes');

  String _gerarCodigo() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    final part = List.generate(
      6,
      (_) => chars[rnd.nextInt(chars.length)],
    ).join();
    return 'VST-$part';
  }

  Future<void> criarConvite({
    required String criadoPorId,
    required String cond,
    required String tipo,
    required String nome,
    String? cpf,
    String? placa,
    String? observacao,
    String? apartamento,
    String? bloco,
    required String moradorId,
    required String moradorNome,
    required String criadoPorRole,
    required String criadoPorNome,
    required DateTime validoDe,
    required DateTime validoAte,
  }) async {
    if (nome.trim().isEmpty) throw Exception('Informe o nome.');

    final t = tipo.trim().toLowerCase();
    if (t != 'visitante' && t != 'prestador') {
      throw Exception('Tipo inválido.');
    }

    final cpfLimpo = (cpf ?? '').trim();
    if (t == 'prestador' && cpfLimpo.isEmpty) {
      throw Exception('CPF é obrigatório para prestador.');
    }

    if (!validoAte.isAfter(validoDe)) {
      throw Exception('Validade final deve ser após a inicial.');
    }

    final dia = DateFormat('yyyy-MM-dd').format(validoDe);

    final data = <String, dynamic>{
      'criadoPorId': criadoPorId.trim(),
      'cond': cond.trim(),
      'tipo': t,
      'status': 'ativo',
      'nome': nome.trim(),
      'cpf': cpfLimpo.isEmpty ? null : cpfLimpo,
      'placa': (placa ?? '').trim(),
      'observacao': (observacao ?? '').trim(),
      'apartamento': (apartamento ?? '').trim(),
      'moradorId': moradorId.trim(),
      'moradorNome': moradorNome.trim(),
      'criadoPorRole': criadoPorRole.trim().toLowerCase(),
      'criadoPorNome': criadoPorNome.trim(),
      'dia': dia,
      'validoDe': Timestamp.fromDate(validoDe),
      'validoAte': Timestamp.fromDate(validoAte),
      'codigo': _gerarCodigo(),
      'entradaEm': null,
      'usadoEm': null,
      'canceladoEm': null,
      'expiradoEm': null,
      'ultimoAcessoEm': null,
      'criadoEm': FieldValue.serverTimestamp(),
    };

    final blocoLimpo = (bloco ?? '').trim();
    if (blocoLimpo.isNotEmpty) {
      data['bloco'] = blocoLimpo;
    }

    await _col.add(data);
  }

  Stream<List<VisitanteModel>> listarPorCond({
    required String cond,
    String? status,
    String? tipo,
  }) {
    Query<Map<String, dynamic>> q = _col.where('cond', isEqualTo: cond);

    if (status != null && status.trim().isNotEmpty) {
      q = q.where('status', isEqualTo: status.trim().toLowerCase());
    }
    if (tipo != null && tipo.trim().isNotEmpty) {
      q = q.where('tipo', isEqualTo: tipo.trim().toLowerCase());
    }

    return q
        .orderBy('dia', descending: true)
        .orderBy('validoDe', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => VisitanteModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  Stream<List<VisitanteModel>> listarDoMorador({
    required String cond,
    required String moradorId,
    String? status,
    String? tipo,
  }) {
    Query<Map<String, dynamic>> q = _col
        .where('cond', isEqualTo: cond)
        .where('moradorId', isEqualTo: moradorId);

    if (status != null && status.trim().isNotEmpty) {
      q = q.where('status', isEqualTo: status.trim().toLowerCase());
    }
    if (tipo != null && tipo.trim().isNotEmpty) {
      q = q.where('tipo', isEqualTo: tipo.trim().toLowerCase());
    }

    return q
        .orderBy('dia', descending: true)
        .orderBy('validoDe', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => VisitanteModel.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  Future<VisitanteModel?> buscarPorCodigo({
    required String cond,
    required String codigo,
  }) async {
    final cod = codigo.trim();
    if (cod.isEmpty) return null;

    final snap = await _col
        .where('cond', isEqualTo: cond)
        .where('codigo', isEqualTo: cod)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;
    final d = snap.docs.first;
    return VisitanteModel.fromMap(d.data(), d.id);
  }

  Future<void> atualizarStatus({
    required String id,
    required String status,
  }) async {
    await _col.doc(id).update({'status': status.trim().toLowerCase()});
  }

  Future<void> expirarSePassou({
    required String cond,
    required String id,
  }) async {
    final ref = _col.doc(id);

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;

      final data = snap.data() as Map<String, dynamic>;

      final docCond = (data['cond'] ?? '').toString().trim();
      if (docCond != cond.trim()) return;

      final status = (data['status'] ?? '').toString().trim().toLowerCase();
      if (status != 'ativo') return;

      final ts = data['validoAte'];
      if (ts is! Timestamp) return;

      final ate = ts.toDate().toLocal();
      final agora = DateTime.now().toLocal();

      if (agora.isAfter(ate)) {
        tx.update(ref, {
          'status': 'expirado',
          'expiradoEm': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> cancelarVisitante({
    required String cond,
    required String visitanteId,
  }) async {
    final ref = _col.doc(visitanteId);

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Convite não encontrado.');

      final data = snap.data() as Map<String, dynamic>;
      final docCond = (data['cond'] ?? '').toString().trim();
      if (docCond != cond.trim()) {
        throw Exception('Convite não pertence a este condomínio.');
      }

      final statusAtual = (data['status'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      if (statusAtual == 'usado') {
        throw Exception('Não é possível cancelar: convite já foi usado.');
      }
      if (statusAtual == 'cancelado') {
        throw Exception('Este convite já está cancelado.');
      }
      if (statusAtual == 'expirado') {
        throw Exception('Não é possível cancelar: convite expirado.');
      }
      if (statusAtual != 'ativo') {
        throw Exception('Só é possível cancelar convites ativos.');
      }

      tx.update(ref, {
        'status': 'cancelado',
        'canceladoEm': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> registrarEntrada({
    required String cond,
    required String id,
  }) async {
    final ref = _col.doc(id);

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw Exception('Convite não encontrado.');

      final data = snap.data() as Map<String, dynamic>;

      final docCond = (data['cond'] ?? '').toString().trim();
      if (docCond != cond.trim()) {
        throw Exception('Convite não pertence a este condomínio.');
      }

      final tipo = (data['tipo'] ?? '').toString().trim().toLowerCase();
      final status = (data['status'] ?? '').toString().trim().toLowerCase();

      if (status != 'ativo') {
        throw Exception('Convite não está ativo (status: $status).');
      }

      final entradaJaExiste = data['entradaEm'] is Timestamp;

      if (tipo != 'prestador') {
        tx.update(ref, {
          'status': 'usado',
          'entradaEm': entradaJaExiste
              ? data['entradaEm']
              : FieldValue.serverTimestamp(),
          'usadoEm': FieldValue.serverTimestamp(),
          'ultimoAcessoEm': FieldValue.serverTimestamp(),
        });
        return;
      }

      tx.update(ref, {
        'entradaEm': entradaJaExiste
            ? data['entradaEm']
            : FieldValue.serverTimestamp(),
        'ultimoAcessoEm': FieldValue.serverTimestamp(),
      });
    });
  }
}
