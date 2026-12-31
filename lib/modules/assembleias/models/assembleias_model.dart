import 'package:cloud_firestore/cloud_firestore.dart';


class PresencaAssembleiaModel {
  final String userId;
  final String nome;
  final String bloco;
  final String apartamento;
  final DateTime? confirmadoEm;
  final String confirmadoPor; // morador | sindico
  final String confirmadoPorId;

  PresencaAssembleiaModel({
    required this.userId,
    required this.nome,
    required this.bloco,
    required this.apartamento,
    required this.confirmadoEm,
    required this.confirmadoPor,
    required this.confirmadoPorId,
  });

  factory PresencaAssembleiaModel.fromMap(Map<String, dynamic> map) {
    final ts = map['confirmadoEm'];

    return PresencaAssembleiaModel(
      userId: (map['userId'] ?? '').toString(),
      nome: (map['nome'] ?? '').toString(),
      bloco: (map['bloco'] ?? '').toString(),
      apartamento: (map['apartamento'] ?? '').toString(),
      confirmadoEm: ts is Timestamp ? ts.toDate() : null,
      confirmadoPor: (map['confirmadoPor'] ?? 'morador').toString(),
      confirmadoPorId: (map['confirmadoPorId'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'nome': nome,
      'bloco': bloco,
      'apartamento': apartamento,
      'confirmadoEm': confirmadoEm != null
          ? Timestamp.fromDate(confirmadoEm!)
          : Timestamp.now(),
      'confirmadoPor': confirmadoPor,
      'confirmadoPorId': confirmadoPorId,
    };
  }
}

class AssembleiaModel {
  final String id;
  final String titulo;
  final String tipo;
  final String descricao;
  final String status;
  final String cond;
  final String local;

  final DateTime dataAssembleia;
  final DateTime? iniciadaEm;
  final DateTime? encerradaEm;

  final bool ocupandoAgenda;
  final String resumoAta;

  final List<PresencaAssembleiaModel> presencas;

  AssembleiaModel({
    required this.id,
    required this.titulo,
    required this.tipo,
    required this.descricao,
    required this.status,
    required this.cond,
    required this.dataAssembleia,
    required this.local,
    required this.ocupandoAgenda,
    required this.iniciadaEm,
    required this.encerradaEm,
    required this.resumoAta,
    required this.presencas,
  });

  factory AssembleiaModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? {};

    DateTime dataAssembleia;
    final tsAssembleia = data['dataAssembleia'];
    if (tsAssembleia is Timestamp) {
      dataAssembleia = tsAssembleia.toDate();
    } else {
      dataAssembleia = DateTime.now();
    }

    DateTime? iniciadaEm;
    final tsIniciada = data['iniciadaEm'];
    if (tsIniciada is Timestamp) {
      iniciadaEm = tsIniciada.toDate();
    }

    DateTime? encerradaEm;
    final tsEncerrada = data['encerradaEm'];
    if (tsEncerrada is Timestamp) {
      encerradaEm = tsEncerrada.toDate();
    }

    final presencasRaw = data['presencas'];
    final presencas = presencasRaw is List
        ? presencasRaw
              .whereType<Map>()
              .map(
                (e) => PresencaAssembleiaModel.fromMap(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
        : <PresencaAssembleiaModel>[];

    return AssembleiaModel(
      id: doc.id,
      titulo: (data['titulo'] ?? '').toString(),
      tipo: (data['tipo'] as String?) ?? 'ordinaria',
      descricao: (data['descricao'] as String?) ?? '',
      status: (data['status'] as String?) ?? 'agendada',
      cond: (data['cond'] as String?) ?? '',
      dataAssembleia: dataAssembleia,
      local: (data['local'] ?? '').toString(),
      ocupandoAgenda: (data['ocupandoAgenda'] is bool)
          ? data['ocupandoAgenda'] as bool
          : true,
      iniciadaEm: iniciadaEm,
      encerradaEm: encerradaEm,
      resumoAta: (data['resumoAta'] ?? '').toString(),
      presencas: presencas,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'titulo': titulo,
      'tipo': tipo,
      'descricao': descricao,
      'status': status,
      'cond': cond,
      'ocupandoAgenda': ocupandoAgenda,
      'local': local,
      'dataAssembleia': Timestamp.fromDate(dataAssembleia),
      'iniciadaEm': iniciadaEm != null ? Timestamp.fromDate(iniciadaEm!) : null,
      'encerradaEm': encerradaEm != null
          ? Timestamp.fromDate(encerradaEm!)
          : null,
      'resumoAta': resumoAta,
      'presencas': presencas.map((e) => e.toMap()).toList(),
    };
  }
}
