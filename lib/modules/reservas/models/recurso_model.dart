import 'package:cloud_firestore/cloud_firestore.dart';

class AdicionalRecursoModel {
  final String id;
  final String nome;
  final double valor;

  const AdicionalRecursoModel({
    required this.id,
    required this.nome,
    required this.valor,
  });

  factory AdicionalRecursoModel.fromMap(Map<String, dynamic> map) {
    return AdicionalRecursoModel(
      id: (map['id'] ?? '').toString(),
      nome: (map['nome'] ?? '').toString(),
      valor: (map['valor'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'nome': nome, 'valor': valor};
  }
}

class RecursoModel {
  final String id;
  final String nome;
  final String cond;
  final String? descricao;
  final bool diaTodo;
  final List<Map<String, String>> periodos;

  /// compatibilidade antiga
  final double? valor;

  /// novos campos de valor
  final double? valorDiaUtil;
  final double? valorFimSemanaFeriado;
  final List<AdicionalRecursoModel> adicionais;

  /// contrato / regras
  final bool exigirAceiteContrato;
  final String? contratoReservaTexto;
  final String? contratoReservaVersao;

  /// cancelamento
  final int horasMinimasCancelamentoSemMulta;
  final bool aplicarMultaPorCancelamentoForaPrazo;
  final double? valorMultaCancelamento;

  RecursoModel({
    required this.id,
    required this.nome,
    required this.cond,
    this.descricao,
    this.diaTodo = true,
    List<Map<String, String>>? periodos,
    this.valor,
    this.valorDiaUtil,
    this.valorFimSemanaFeriado,
    List<AdicionalRecursoModel>? adicionais,
    this.exigirAceiteContrato = false,
    this.contratoReservaTexto,
    this.contratoReservaVersao,
    this.horasMinimasCancelamentoSemMulta = 24,
    this.aplicarMultaPorCancelamentoForaPrazo = false,
    this.valorMultaCancelamento,
  }) : periodos =
           periodos ??
           const [
             {'inicio': '00:00', 'fim': '23:59'},
           ],
       adicionais = adicionais ?? const [];

  factory RecursoModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>? ?? {});

    final rawPeriodos = data['periodos'];
    final List<Map<String, String>> periodosParsed = [];

    if (rawPeriodos is List) {
      for (final item in rawPeriodos) {
        if (item is Map) {
          final ini = item['inicio']?.toString() ?? '';
          final fim = item['fim']?.toString() ?? '';
          if (ini.isNotEmpty && fim.isNotEmpty) {
            periodosParsed.add({'inicio': ini, 'fim': fim});
          }
        }
      }
    }

    final rawAdicionais = data['adicionais'];
    final List<AdicionalRecursoModel> adicionaisParsed = [];

    if (rawAdicionais is List) {
      for (final item in rawAdicionais) {
        if (item is Map<String, dynamic>) {
          adicionaisParsed.add(AdicionalRecursoModel.fromMap(item));
        } else if (item is Map) {
          adicionaisParsed.add(
            AdicionalRecursoModel.fromMap(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final bool diaTodo = (data['diaTodo'] == true);
    final periodosFinal = periodosParsed.isNotEmpty
        ? periodosParsed
        : const [
            {'inicio': '00:00', 'fim': '23:59'},
          ];

    final horasCancelamento =
        (data['horasMinimasCancelamentoSemMulta'] as num?)?.toInt() ?? 24;

    return RecursoModel(
      id: doc.id,
      nome: (data['nome'] ?? '').toString(),
      cond: (data['cond'] ?? '').toString(),
      descricao: (data['descricao'] ?? '').toString(),
      diaTodo: data['diaTodo'] == null ? true : diaTodo,
      periodos: periodosFinal,
      valor: (data['valor'] as num?)?.toDouble(),
      valorDiaUtil: (data['valorDiaUtil'] as num?)?.toDouble(),
      valorFimSemanaFeriado: (data['valorFimSemanaFeriado'] as num?)
          ?.toDouble(),
      adicionais: adicionaisParsed,
      exigirAceiteContrato: data['exigirAceiteContrato'] == true,
      contratoReservaTexto:
          (data['contratoReservaTexto'] ?? '').toString().trim().isEmpty
          ? null
          : (data['contratoReservaTexto'] ?? '').toString(),
      contratoReservaVersao:
          (data['contratoReservaVersao'] ?? '').toString().trim().isEmpty
          ? null
          : (data['contratoReservaVersao'] ?? '').toString(),
      horasMinimasCancelamentoSemMulta: horasCancelamento <= 0
          ? 24
          : horasCancelamento,
      aplicarMultaPorCancelamentoForaPrazo:
          data['aplicarMultaPorCancelamentoForaPrazo'] == true,
      valorMultaCancelamento: (data['valorMultaCancelamento'] as num?)
          ?.toDouble(),
    );
  }

  double valorBaseParaData({
    required DateTime data,
    required bool isFeriado,
    required bool isFimSemana,
  }) {
    if (valorDiaUtil != null || valorFimSemanaFeriado != null) {
      if (isFeriado || isFimSemana) {
        return valorFimSemanaFeriado ?? valorDiaUtil ?? valor ?? 0;
      }
      return valorDiaUtil ?? valorFimSemanaFeriado ?? valor ?? 0;
    }

    return valor ?? 0;
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'nome': nome,
      'cond': cond,
      'descricao': descricao ?? '',
      'diaTodo': diaTodo,
      'periodos': periodos,
      'adicionais': adicionais.map((e) => e.toMap()).toList(),
      'exigirAceiteContrato': exigirAceiteContrato,
      'contratoReservaTexto': contratoReservaTexto ?? '',
      'contratoReservaVersao': contratoReservaVersao ?? '',
      'horasMinimasCancelamentoSemMulta': horasMinimasCancelamentoSemMulta,
      'aplicarMultaPorCancelamentoForaPrazo':
          aplicarMultaPorCancelamentoForaPrazo,
    };

    if (valor != null) map['valor'] = valor;
    if (valorDiaUtil != null) map['valorDiaUtil'] = valorDiaUtil;
    if (valorFimSemanaFeriado != null) {
      map['valorFimSemanaFeriado'] = valorFimSemanaFeriado;
    }
    if (valorMultaCancelamento != null) {
      map['valorMultaCancelamento'] = valorMultaCancelamento;
    }

    return map;
  }
}
