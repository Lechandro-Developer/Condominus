import 'package:cloud_firestore/cloud_firestore.dart';

class ManutencaoExecucaoModel {
  final DateTime? executadoEm;
  final String observacoes;
  final List<String> fotos;
  final DateTime? proximoLembreteGeradoEm;

  const ManutencaoExecucaoModel({
    this.executadoEm,
    this.observacoes = '',
    this.fotos = const [],
    this.proximoLembreteGeradoEm,
  });

  Map<String, dynamic> toMap() {
    return {
      'executadoEm': executadoEm != null
          ? Timestamp.fromDate(executadoEm!)
          : null,
      'observacoes': observacoes,
      'fotos': fotos,
      'proximoLembreteGeradoEm': proximoLembreteGeradoEm != null
          ? Timestamp.fromDate(proximoLembreteGeradoEm!)
          : null,
    };
  }

  factory ManutencaoExecucaoModel.fromMap(Map<String, dynamic> data) {
    DateTime? nullableDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      return null;
    }

    List<String> list(dynamic v) {
      if (v is List) return v.map((e) => e.toString()).toList();
      return <String>[];
    }

    return ManutencaoExecucaoModel(
      executadoEm: nullableDate(data['executadoEm']),
      observacoes: (data['observacoes'] ?? '').toString(),
      fotos: list(data['fotos']),
      proximoLembreteGeradoEm: nullableDate(data['proximoLembreteGeradoEm']),
    );
  }
}

class ManutencaoModel {
  final String id;
  final String titulo;
  final String descricao;
  final String local;
  final String prioridade;
  final String status;
  final String? responsavel;
  final String? observacoes;
  final List<String>? fotoAntes;
  final List<String>? fotoDepois;
  final String cond;
  final DateTime criadoEm;
  final DateTime? concluidaEm;
  final String? tipo;

  final bool lembreteAtivo;
  final int? recorrenciaValor;
  final String? recorrenciaUnidade;
  final DateTime? dataBasePreventiva;
  final DateTime? proximoLembreteEm;
  final DateTime? ultimaExecucaoEm;
  final List<ManutencaoExecucaoModel> execucoesPreventivas;

  ManutencaoModel({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.local,
    required this.prioridade,
    required this.status,
    this.responsavel,
    this.observacoes,
    this.fotoAntes,
    this.fotoDepois,
    required this.cond,
    required this.criadoEm,
    this.concluidaEm,
    this.tipo,
    this.lembreteAtivo = false,
    this.recorrenciaValor,
    this.recorrenciaUnidade,
    this.dataBasePreventiva,
    this.proximoLembreteEm,
    this.ultimaExecucaoEm,
    this.execucoesPreventivas = const [],
  });

  bool get isPreventiva => (tipo ?? 'corretiva').toLowerCase() == 'preventiva';

  String get recorrenciaDescricao {
    if (recorrenciaValor == null ||
        recorrenciaValor! <= 0 ||
        (recorrenciaUnidade ?? '').trim().isEmpty) {
      return '—';
    }

    final valor = recorrenciaValor!;
    final unidade = (recorrenciaUnidade ?? '').trim();

    switch (unidade) {
      case 'dias':
        return valor == 1 ? 'Todo dia' : 'A cada $valor dias';
      case 'semanas':
        return valor == 1 ? 'Toda semana' : 'A cada $valor semanas';
      case 'meses':
        return valor == 1 ? 'Todo mês' : 'A cada $valor meses';
      case 'trimestres':
        return valor == 1 ? 'Todo trimestre' : 'A cada $valor trimestres';
      case 'anos':
        return valor == 1 ? 'Todo ano' : 'A cada $valor anos';
      default:
        return 'A cada $valor $unidade';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'titulo': titulo,
      'descricao': descricao,
      'local': local,
      'prioridade': prioridade,
      'status': status,
      'responsavel': responsavel,
      'observacoes': observacoes,
      'fotoAntes': fotoAntes ?? <String>[],
      'fotoDepois': fotoDepois ?? <String>[],
      'cond': cond,
      'criadoEm': Timestamp.fromDate(criadoEm),
      'concluidaEm': concluidaEm != null
          ? Timestamp.fromDate(concluidaEm!)
          : null,
      'tipo': tipo ?? 'corretiva',
      'lembreteAtivo': lembreteAtivo,
      'recorrenciaValor': recorrenciaValor,
      'recorrenciaUnidade': recorrenciaUnidade,
      'dataBasePreventiva': dataBasePreventiva != null
          ? Timestamp.fromDate(dataBasePreventiva!)
          : null,
      'proximoLembreteEm': proximoLembreteEm != null
          ? Timestamp.fromDate(proximoLembreteEm!)
          : null,
      'ultimaExecucaoEm': ultimaExecucaoEm != null
          ? Timestamp.fromDate(ultimaExecucaoEm!)
          : null,
      'execucoesPreventivas': execucoesPreventivas
          .map((e) => e.toMap())
          .toList(),
    };
  }

  factory ManutencaoModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};

    List<String> list(dynamic v) {
      if (v is List) return v.map((e) => e.toString()).toList();
      return <String>[];
    }

    DateTime date(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      return DateTime.now();
    }

    DateTime? nullableDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      return null;
    }

    int? nullableInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v);
      return null;
    }

    List<ManutencaoExecucaoModel> execucoes(dynamic v) {
      if (v is List) {
        return v
            .whereType<Map>()
            .map(
              (e) =>
                  ManutencaoExecucaoModel.fromMap(Map<String, dynamic>.from(e)),
            )
            .toList();
      }
      return const <ManutencaoExecucaoModel>[];
    }

    final ultimaExec = nullableDate(
      data['ultimaExecucaoEm'] ?? data['finalizadoEm'],
    );

    return ManutencaoModel(
      id: doc.id,
      titulo: (data['titulo'] ?? '').toString(),
      descricao: (data['descricao'] ?? '').toString(),
      local: (data['local'] ?? '').toString(),
      prioridade: (data['prioridade'] ?? 'Média').toString(),
      status: (data['status'] ?? 'Em andamento').toString(),
      responsavel: (data['responsavel'] ?? '').toString(),
      observacoes: (data['observacoes'] ?? '').toString(),
      fotoAntes: list(
        data['fotoAntes'] ?? data['fotosAntes'] ?? data['imagens'],
      ),
      fotoDepois: list(data['fotoDepois'] ?? data['fotosDepois']),
      cond: (data['cond'] ?? '').toString(),
      criadoEm: date(data['criadoEm']),
      concluidaEm: ultimaExec,
      tipo: (data['tipo'] ?? 'corretiva').toString(),
      lembreteAtivo: data['lembreteAtivo'] == true,
      recorrenciaValor: nullableInt(data['recorrenciaValor']),
      recorrenciaUnidade: (data['recorrenciaUnidade'] ?? '').toString(),
      dataBasePreventiva: nullableDate(data['dataBasePreventiva']),
      proximoLembreteEm: nullableDate(data['proximoLembreteEm']),
      ultimaExecucaoEm: ultimaExec,
      execucoesPreventivas: execucoes(data['execucoesPreventivas']),
    );
  }
}
