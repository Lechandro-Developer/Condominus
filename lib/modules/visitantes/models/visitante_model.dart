import 'package:cloud_firestore/cloud_firestore.dart';

class VisitanteModel {
  final String? criadoPorId;
  final String id;
  final String cond;
  final String tipo; // visitante | prestador
  final String status; // ativo | usado | cancelado | expirado
  final String nome;
  final String? cpf;
  final String placa;
  final String observacao;
  final String? apartamento;
  final String? bloco;
  final String moradorId;
  final String moradorNome;

  final String? criadoPorRole; // morador | sindico | porteiro
  final String? criadoPorNome;

  final DateTime validoDe;
  final DateTime validoAte;
  final String codigo;

  final DateTime? entradaEm;
  final DateTime? usadoEm;
  final DateTime? canceladoEm;
  final DateTime? criadoEm;

  VisitanteModel({
    this.criadoPorId,
    required this.id,
    required this.cond,
    required this.tipo,
    required this.status,
    required this.nome,
    required this.cpf,
    required this.placa,
    required this.observacao,
    required this.apartamento,
    required this.bloco,
    required this.moradorId,
    required this.moradorNome,
    required this.validoDe,
    required this.validoAte,
    required this.codigo,
    required this.entradaEm,
    required this.usadoEm,
    required this.canceladoEm,
    required this.criadoEm,
    this.criadoPorRole,
    this.criadoPorNome,
  });

  static String _str(dynamic v) => (v ?? '').toString().trim();

  static String? _nullableStr(dynamic v) {
    final s = (v ?? '').toString().trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return s;
  }

  static DateTime _tsToDate(dynamic ts, {DateTime? fallback}) {
    if (ts is Timestamp) return ts.toDate();
    return fallback ?? DateTime.now();
  }

  static String? _nullableCpf(dynamic v) {
    if (v == null) return null;
    final s = v.toString().trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return null;
    return s;
  }

  static DateTime? _nullableDate(dynamic ts) {
    if (ts is Timestamp) return ts.toDate();
    return null;
  }

  factory VisitanteModel.fromMap(Map<String, dynamic> map, String id) {
    final cpf = _nullableCpf(map['cpf']) ?? _nullableCpf(map['documento']);

    final tipo = _str(map['tipo']).isEmpty ? 'visitante' : _str(map['tipo']);
    final status = _str(map['status']).isEmpty ? 'ativo' : _str(map['status']);

    return VisitanteModel(
      criadoPorId: _nullableStr(map['criadoPorId']),
      id: id,
      cond: _str(map['cond']),
      tipo: tipo.toLowerCase(),
      status: status.toLowerCase(),
      nome: _str(map['nome']),
      cpf: cpf,
      placa: _str(map['placa']),
      observacao: _str(map['observacao']),
      apartamento: _nullableStr(map['apartamento']),
      bloco: _nullableStr(map['bloco']),
      moradorId: _str(map['moradorId']),
      moradorNome: _str(map['moradorNome']),
      criadoPorRole: _nullableStr(map['criadoPorRole'])?.toLowerCase(),
      criadoPorNome: _nullableStr(map['criadoPorNome']),
      validoDe: _tsToDate(map['validoDe']),
      validoAte: _tsToDate(map['validoAte']),
      codigo: _str(map['codigo']),
      entradaEm:
          _nullableDate(map['entradaEm']) ?? _nullableDate(map['usadoEm']),
      usadoEm: _nullableDate(map['usadoEm']),
      canceladoEm: _nullableDate(map['canceladoEm']),
      criadoEm: _nullableDate(map['criadoEm']),
    );
  }

  Map<String, dynamic> toMap() {
    final cpfLimpo = (cpf ?? '').trim();
    final apLimpo = (apartamento ?? '').trim();
    final blocoLimpo = (bloco ?? '').trim();

    return {
      'criadoPorId': (criadoPorId ?? '').trim().isEmpty
          ? null
          : criadoPorId!.trim(),
      'cond': cond.trim(),
      'tipo': tipo.trim().toLowerCase(),
      'status': status.trim().toLowerCase(),
      'nome': nome.trim(),
      'cpf': cpfLimpo.isEmpty ? null : cpfLimpo,
      'placa': placa.trim(),
      'observacao': observacao.trim(),
      'apartamento': apLimpo.isEmpty ? null : apLimpo,
      'bloco': blocoLimpo.isEmpty ? null : blocoLimpo,
      'moradorId': moradorId.trim(),
      'moradorNome': moradorNome.trim(),
      'criadoPorRole': (criadoPorRole ?? '').trim().isEmpty
          ? null
          : criadoPorRole!.trim().toLowerCase(),
      'criadoPorNome': (criadoPorNome ?? '').trim().isEmpty
          ? null
          : criadoPorNome!.trim(),
      'validoDe': Timestamp.fromDate(validoDe),
      'validoAte': Timestamp.fromDate(validoAte),
      'codigo': codigo.trim(),
      'entradaEm': entradaEm == null ? null : Timestamp.fromDate(entradaEm!),
      'usadoEm': usadoEm == null ? null : Timestamp.fromDate(usadoEm!),
      'canceladoEm': canceladoEm == null
          ? null
          : Timestamp.fromDate(canceladoEm!),
      'criadoEm': criadoEm == null ? null : Timestamp.fromDate(criadoEm!),
    };
  }
}
