import 'package:cloud_firestore/cloud_firestore.dart';

class AdicionalSelecionadoReservaModel {
  final String id;
  final String nome;
  final double valor;

  const AdicionalSelecionadoReservaModel({
    required this.id,
    required this.nome,
    required this.valor,
  });

  factory AdicionalSelecionadoReservaModel.fromMap(Map<String, dynamic> map) {
    return AdicionalSelecionadoReservaModel(
      id: (map['id'] ?? '').toString(),
      nome: (map['nome'] ?? '').toString(),
      valor: (map['valor'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'nome': nome, 'valor': valor};
  }
}

class ReservaModel {
  final String id;
  final String cond;
  final String recursoId;
  final String recursoNome;
  final String moradorId;
  final String moradorNome;
  final String? bloco;
  final String? apartamento;
  final DateTime data;
  final String tipo;
  final String? periodoInicio;
  final String? periodoFim;

  /// compatibilidade antiga
  final double? valor;

  /// novos campos
  final double? valorBase;
  final double? valorAdicionais;
  final double? valorTotal;

  /// total final da reserva considerando multa de cancelamento
  final double? valorTotalComMulta;

  final bool fimSemanaOuFeriado;
  final List<AdicionalSelecionadoReservaModel> adicionaisSelecionados;

  /// status / histórico
  final String status; // ativa | cancelada | expirada | concluida | no_show
  final DateTime? criadoEm;
  final DateTime? expiradaEm;

  /// cancelamento
  final DateTime? canceladaEm;
  final String? canceladaPorId;
  final String? canceladaPorNome;
  final String? canceladaPorTipo;
  final String? motivoCancelamento;
  final bool cancelamentoForaPrazo;
  final DateTime? prazoLimiteCancelamento;
  final bool geraMultaCancelamento;
  final double? valorMultaCancelamento;

  /// contrato aceito
  final bool contratoAceito;
  final String? contratoTextoSnapshot;
  final String? contratoVersao;
  final DateTime? contratoAceitoEm;

  const ReservaModel({
    required this.id,
    required this.cond,
    required this.recursoId,
    required this.recursoNome,
    required this.moradorId,
    required this.moradorNome,
    this.bloco,
    this.apartamento,
    required this.data,
    required this.tipo,
    this.periodoInicio,
    this.periodoFim,
    this.valor,
    this.valorBase,
    this.valorAdicionais,
    this.valorTotal,
    this.valorTotalComMulta,
    this.fimSemanaOuFeriado = false,
    List<AdicionalSelecionadoReservaModel>? adicionaisSelecionados,
    this.status = 'ativa',
    this.criadoEm,
    this.canceladaEm,
    this.canceladaPorId,
    this.canceladaPorNome,
    this.canceladaPorTipo,
    this.motivoCancelamento,
    this.cancelamentoForaPrazo = false,
    this.prazoLimiteCancelamento,
    this.geraMultaCancelamento = false,
    this.valorMultaCancelamento,
    this.contratoAceito = false,
    this.contratoTextoSnapshot,
    this.contratoVersao,
    this.contratoAceitoEm, 
    this.expiradaEm,
  }) : adicionaisSelecionados = adicionaisSelecionados ?? const [];

  factory ReservaModel.fromMap(Map<String, dynamic> map, String id) {
    final rawAdicionais = map['adicionaisSelecionados'];
    final List<AdicionalSelecionadoReservaModel> adicionais = [];

    if (rawAdicionais is List) {
      for (final item in rawAdicionais) {
        if (item is Map<String, dynamic>) {
          adicionais.add(AdicionalSelecionadoReservaModel.fromMap(item));
        } else if (item is Map) {
          adicionais.add(
            AdicionalSelecionadoReservaModel.fromMap(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    }

    DateTime? readDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      return null;
    }

    return ReservaModel(
      id: id,
      cond: (map['cond'] ?? '').toString(),
      recursoId: (map['recursoId'] ?? '').toString(),
      recursoNome: (map['recursoNome'] ?? '').toString(),
      moradorId: (map['moradorId'] ?? '').toString(),
      moradorNome: (map['moradorNome'] ?? '').toString(),
      bloco: map['bloco']?.toString(),
      apartamento: map['apartamento']?.toString(),
      data: (map['data'] as Timestamp).toDate(),
      tipo: (map['tipo'] ?? 'periodo').toString(),
      periodoInicio: map['periodoInicio']?.toString(),
      periodoFim: map['periodoFim']?.toString(),
      valor: (map['valor'] as num?)?.toDouble(),
      valorBase: (map['valorBase'] as num?)?.toDouble(),
      valorAdicionais: (map['valorAdicionais'] as num?)?.toDouble(),
      valorTotal: (map['valorTotal'] as num?)?.toDouble(),
      valorTotalComMulta: (map['valorTotalComMulta'] as num?)?.toDouble(),
      fimSemanaOuFeriado: map['fimSemanaOuFeriado'] == true,
      adicionaisSelecionados: adicionais,
      status: (map['status'] ?? 'ativa').toString(),
      criadoEm: readDate(map['criadoEm']),
      canceladaEm: readDate(map['canceladaEm']),
      canceladaPorId: map['canceladaPorId']?.toString(),
      canceladaPorNome: map['canceladaPorNome']?.toString(),
      canceladaPorTipo: map['canceladaPorTipo']?.toString(),
      motivoCancelamento: map['motivoCancelamento']?.toString(),
      cancelamentoForaPrazo: map['cancelamentoForaPrazo'] == true,
      prazoLimiteCancelamento: readDate(map['prazoLimiteCancelamento']),
      geraMultaCancelamento: map['geraMultaCancelamento'] == true,
      valorMultaCancelamento: (map['valorMultaCancelamento'] as num?)
          ?.toDouble(),
      contratoAceito: map['contratoAceito'] == true,
      contratoTextoSnapshot: map['contratoTextoSnapshot']?.toString(),
      contratoVersao: map['contratoVersao']?.toString(),
      contratoAceitoEm: readDate(map['contratoAceitoEm']),
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'cond': cond,
      'recursoId': recursoId,
      'recursoNome': recursoNome,
      'moradorId': moradorId,
      'moradorNome': moradorNome,
      'data': Timestamp.fromDate(data),
      'tipo': tipo,
      'criadoEm': FieldValue.serverTimestamp(),
      'fimSemanaOuFeriado': fimSemanaOuFeriado,
      'adicionaisSelecionados': adicionaisSelecionados
          .map((e) => e.toMap())
          .toList(),
      'status': status,
      'cancelamentoForaPrazo': cancelamentoForaPrazo,
      'geraMultaCancelamento': geraMultaCancelamento,
      'contratoAceito': contratoAceito,
      'expiradaEm': expiradaEm != null ? Timestamp.fromDate(expiradaEm!) : null,
    };

    if (bloco != null && bloco!.trim().isNotEmpty) {
      map['bloco'] = bloco!.trim();
    }

    if (apartamento != null && apartamento!.trim().isNotEmpty) {
      map['apartamento'] = apartamento!.trim();
    }

    if (periodoInicio != null) map['periodoInicio'] = periodoInicio;
    if (periodoFim != null) map['periodoFim'] = periodoFim;

    if (valor != null) map['valor'] = valor;
    if (valorBase != null) map['valorBase'] = valorBase;
    if (valorAdicionais != null) map['valorAdicionais'] = valorAdicionais;
    if (valorTotal != null) map['valorTotal'] = valorTotal;
    if (valorTotalComMulta != null) {
      map['valorTotalComMulta'] = valorTotalComMulta;
    }

    if (canceladaEm != null) {
      map['canceladaEm'] = Timestamp.fromDate(canceladaEm!);
    }
    if (canceladaPorId != null) map['canceladaPorId'] = canceladaPorId;
    if (canceladaPorNome != null) map['canceladaPorNome'] = canceladaPorNome;
    if (canceladaPorTipo != null) map['canceladaPorTipo'] = canceladaPorTipo;
    if (motivoCancelamento != null) {
      map['motivoCancelamento'] = motivoCancelamento;
    }
    if (prazoLimiteCancelamento != null) {
      map['prazoLimiteCancelamento'] = Timestamp.fromDate(
        prazoLimiteCancelamento!,
      );
    }
    if (valorMultaCancelamento != null) {
      map['valorMultaCancelamento'] = valorMultaCancelamento;
    }

    if (contratoTextoSnapshot != null) {
      map['contratoTextoSnapshot'] = contratoTextoSnapshot;
    }
    if (contratoVersao != null) {
      map['contratoVersao'] = contratoVersao;
    }
    if (contratoAceitoEm != null) {
      map['contratoAceitoEm'] = Timestamp.fromDate(contratoAceitoEm!);
    }

    return map;
  }

  ReservaModel copyWith({
    String? id,
    String? cond,
    String? recursoId,
    String? recursoNome,
    String? moradorId,
    String? moradorNome,
    String? bloco,
    String? apartamento,
    DateTime? data,
    String? tipo,
    String? periodoInicio,
    String? periodoFim,
    double? valor,
    double? valorBase,
    double? valorAdicionais,
    double? valorTotal,
    double? valorTotalComMulta,
    bool? fimSemanaOuFeriado,
    List<AdicionalSelecionadoReservaModel>? adicionaisSelecionados,
    String? status,
    DateTime? criadoEm,
    DateTime? canceladaEm,
    String? canceladaPorId,
    String? canceladaPorNome,
    String? canceladaPorTipo,
    String? motivoCancelamento,
    bool? cancelamentoForaPrazo,
    DateTime? prazoLimiteCancelamento,
    bool? geraMultaCancelamento,
    double? valorMultaCancelamento,
    bool? contratoAceito,
    String? contratoTextoSnapshot,
    String? contratoVersao,
    DateTime? contratoAceitoEm,
    DateTime? expiradaEm,
  }) {
    return ReservaModel(
      id: id ?? this.id,
      cond: cond ?? this.cond,
      recursoId: recursoId ?? this.recursoId,
      recursoNome: recursoNome ?? this.recursoNome,
      moradorId: moradorId ?? this.moradorId,
      moradorNome: moradorNome ?? this.moradorNome,
      bloco: bloco ?? this.bloco,
      apartamento: apartamento ?? this.apartamento,
      data: data ?? this.data,
      tipo: tipo ?? this.tipo,
      periodoInicio: periodoInicio ?? this.periodoInicio,
      periodoFim: periodoFim ?? this.periodoFim,
      valor: valor ?? this.valor,
      valorBase: valorBase ?? this.valorBase,
      valorAdicionais: valorAdicionais ?? this.valorAdicionais,
      valorTotal: valorTotal ?? this.valorTotal,
      valorTotalComMulta: valorTotalComMulta ?? this.valorTotalComMulta,
      fimSemanaOuFeriado: fimSemanaOuFeriado ?? this.fimSemanaOuFeriado,
      adicionaisSelecionados:
          adicionaisSelecionados ?? this.adicionaisSelecionados,
      status: status ?? this.status,
      criadoEm: criadoEm ?? this.criadoEm,
      canceladaEm: canceladaEm ?? this.canceladaEm,
      canceladaPorId: canceladaPorId ?? this.canceladaPorId,
      canceladaPorNome: canceladaPorNome ?? this.canceladaPorNome,
      canceladaPorTipo: canceladaPorTipo ?? this.canceladaPorTipo,
      motivoCancelamento: motivoCancelamento ?? this.motivoCancelamento,
      cancelamentoForaPrazo:
          cancelamentoForaPrazo ?? this.cancelamentoForaPrazo,
      prazoLimiteCancelamento:
          prazoLimiteCancelamento ?? this.prazoLimiteCancelamento,
      geraMultaCancelamento:
          geraMultaCancelamento ?? this.geraMultaCancelamento,
      valorMultaCancelamento:
          valorMultaCancelamento ?? this.valorMultaCancelamento,
      contratoAceito: contratoAceito ?? this.contratoAceito,
      contratoTextoSnapshot:
          contratoTextoSnapshot ?? this.contratoTextoSnapshot,
      contratoVersao: contratoVersao ?? this.contratoVersao,
      contratoAceitoEm: contratoAceitoEm ?? this.contratoAceitoEm,
      expiradaEm: expiradaEm ?? this.expiradaEm,
    );
  }
}
