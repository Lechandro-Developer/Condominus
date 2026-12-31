import 'package:cloud_firestore/cloud_firestore.dart';

class AgendaItemModel {
  final String id;
  final String cond;
  final String? autorId;
  final String titulo;
  final String descricao;
  final DateTime? dataHora;
  final String tipo; // tarefa | reuniao | vistoria | outro
  final String cor; // azul | verde | amarelo | vermelho | roxo
  final bool concluida;
  final String origem; // manual | manutencao
  final DateTime? criadoEm;
  final DateTime? atualizadoEm;

  const AgendaItemModel({
    required this.id,
    required this.cond,
    this.autorId,
    required this.titulo,
    required this.descricao,
    required this.dataHora,
    required this.tipo,
    required this.cor,
    required this.concluida,
    required this.origem,
    this.criadoEm,
    this.atualizadoEm,
  });

  bool get somenteLeitura => origem == 'manutencao';

  factory AgendaItemModel.fromMap(String id, Map<String, dynamic> map) {
    DateTime? toDate(dynamic v) {
      if (v == null) return null;
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      return null;
    }

    return AgendaItemModel(
      id: id,
      cond: (map['cond'] ?? '').toString(),
      autorId: map['autorId']?.toString(),
      titulo: (map['titulo'] ?? '').toString(),
      descricao: (map['descricao'] ?? '').toString(),
      dataHora: toDate(map['dataHora']),
      tipo: (map['tipo'] ?? 'tarefa').toString(),
      cor: (map['cor'] ?? 'azul').toString(),
      concluida: map['concluida'] == true,
      origem: (map['origem'] ?? 'manual').toString(),
      criadoEm: toDate(map['criadoEm']),
      atualizadoEm: toDate(map['atualizadoEm']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'cond': cond,
      'autorId': autorId,
      'titulo': titulo,
      'descricao': descricao,
      'dataHora': dataHora != null ? Timestamp.fromDate(dataHora!) : null,
      'tipo': tipo,
      'cor': cor,
      'concluida': concluida,
      'origem': origem,
      'criadoEm': criadoEm != null ? Timestamp.fromDate(criadoEm!) : null,
      'atualizadoEm': atualizadoEm != null
          ? Timestamp.fromDate(atualizadoEm!)
          : null,
    };
  }

  AgendaItemModel copyWith({
    String? id,
    String? cond,
    String? autorId,
    String? titulo,
    String? descricao,
    DateTime? dataHora,
    String? tipo,
    String? cor,
    bool? concluida,
    String? origem,
    DateTime? criadoEm,
    DateTime? atualizadoEm,
  }) {
    return AgendaItemModel(
      id: id ?? this.id,
      cond: cond ?? this.cond,
      autorId: autorId ?? this.autorId,
      titulo: titulo ?? this.titulo,
      descricao: descricao ?? this.descricao,
      dataHora: dataHora ?? this.dataHora,
      tipo: tipo ?? this.tipo,
      cor: cor ?? this.cor,
      concluida: concluida ?? this.concluida,
      origem: origem ?? this.origem,
      criadoEm: criadoEm ?? this.criadoEm,
      atualizadoEm: atualizadoEm ?? this.atualizadoEm,
    );
  }
}
