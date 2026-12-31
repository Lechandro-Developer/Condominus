import 'package:cloud_firestore/cloud_firestore.dart';

class FinanceiroModel {
  final String id;
  final String cond;
  final String titulo;
  final String tipo; // entrada | saida
  final String categoria;
  final double valor;
  final String status; // pendente | pago | vencido
  final DateTime vencimento;
  final DateTime? pagoEm;
  final String? descricao;
  final String? observacoes;
  final String? comprovanteUrl;
  final String? criadoPorId;
  final String? criadoPorNome;
  final DateTime? criadoEm;
  final DateTime? atualizadoEm;

  const FinanceiroModel({
    required this.id,
    required this.cond,
    required this.titulo,
    required this.tipo,
    required this.categoria,
    required this.valor,
    required this.status,
    required this.vencimento,
    this.pagoEm,
    this.descricao,
    this.observacoes,
    this.comprovanteUrl,
    this.criadoPorId,
    this.criadoPorNome,
    this.criadoEm,
    this.atualizadoEm,
  });

  bool get isPago => status == 'pago';

  FinanceiroModel copyWith({
    String? id,
    String? cond,
    String? titulo,
    String? tipo,
    String? categoria,
    double? valor,
    String? status,
    DateTime? vencimento,
    DateTime? pagoEm,
    String? descricao,
    String? observacoes,
    String? comprovanteUrl,
    String? criadoPorId,
    String? criadoPorNome,
    DateTime? criadoEm,
    DateTime? atualizadoEm,
  }) {
    return FinanceiroModel(
      id: id ?? this.id,
      cond: cond ?? this.cond,
      titulo: titulo ?? this.titulo,
      tipo: tipo ?? this.tipo,
      categoria: categoria ?? this.categoria,
      valor: valor ?? this.valor,
      status: status ?? this.status,
      vencimento: vencimento ?? this.vencimento,
      pagoEm: pagoEm ?? this.pagoEm,
      descricao: descricao ?? this.descricao,
      observacoes: observacoes ?? this.observacoes,
      comprovanteUrl: comprovanteUrl ?? this.comprovanteUrl,
      criadoPorId: criadoPorId ?? this.criadoPorId,
      criadoPorNome: criadoPorNome ?? this.criadoPorNome,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'cond': cond,
      'titulo': titulo,
      'tipo': tipo,
      'categoria': categoria,
      'valor': valor,
      'status': status,
      'vencimento': Timestamp.fromDate(vencimento),
      'pagoEm': pagoEm != null ? Timestamp.fromDate(pagoEm!) : null,
      'descricao': descricao,
      'observacoes': observacoes,
      'comprovanteUrl': comprovanteUrl,
      'criadoPorId': criadoPorId,
      'criadoPorNome': criadoPorNome,
      'criadoEm': criadoEm != null ? Timestamp.fromDate(criadoEm!) : null,
      'atualizadoEm': atualizadoEm != null
          ? Timestamp.fromDate(atualizadoEm!)
          : null,
    };
  }

  factory FinanceiroModel.fromMap(String id, Map<String, dynamic> map) {
    DateTime? _toDate(dynamic value) {
      if (value == null) return null;
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      return null;
    }

    double _toDouble(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value.toDouble();
      if (value is double) return value;
      return double.tryParse(value.toString().replaceAll(',', '.')) ?? 0;
    }

    return FinanceiroModel(
      id: id,
      cond: (map['cond'] ?? '').toString(),
      titulo: (map['titulo'] ?? '').toString(),
      tipo: (map['tipo'] ?? 'saida').toString(),
      categoria: (map['categoria'] ?? 'Outros').toString(),
      valor: _toDouble(map['valor']),
      status: (map['status'] ?? 'pendente').toString(),
      vencimento: _toDate(map['vencimento']) ?? DateTime.now(),
      pagoEm: _toDate(map['pagoEm']),
      descricao: map['descricao']?.toString(),
      observacoes: map['observacoes']?.toString(),
      comprovanteUrl: map['comprovanteUrl']?.toString(),
      criadoPorId: map['criadoPorId']?.toString(),
      criadoPorNome: map['criadoPorNome']?.toString(),
      criadoEm: _toDate(map['criadoEm']),
      atualizadoEm: _toDate(map['atualizadoEm']),
    );
  }

  factory FinanceiroModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return FinanceiroModel.fromMap(doc.id, doc.data() ?? {});
  }
}
