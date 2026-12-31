import 'package:cloud_firestore/cloud_firestore.dart';

class NotificacaoModel {
  final String id;
  final String titulo;
  final String descricao;
  final String tipo; //ex: reserva, mensagem etc...
  final bool vista;
  final bool lida;
  final DateTime criadoEm;

  //vou deixar esses dois pra coisas futuras
  final String? rota;
  final String? refId;

  const NotificacaoModel({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.tipo,
    required this.vista,
    required this.lida,
    required this.criadoEm,
    this.rota,
    this.refId,
  });

  factory NotificacaoModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    final ts = data['criadoEm'];
    final criado = (ts is Timestamp) ? ts.toDate() : DateTime.now();

    return NotificacaoModel(
      id: doc.id,
      titulo: (data['titulo'] ?? '').toString(),
      descricao: (data['descricao'] ?? '').toString(),
      tipo: (data['tipo'] ?? '').toString(),
      vista: data['vista'] == true,
      lida: data['lida'] == true,
      criadoEm: criado,
      rota: data['rota']?.toString(),
      refId: data['refId']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'titulo': titulo,
      'descricao': descricao,
      'tipo': tipo,
      'vista': vista,
      "lida": lida,
      'criadoEm': Timestamp.fromDate(criadoEm),
      if (rota != null) 'rota': rota,
      if (refId != null) 'refId': refId,
    };
  }
}
