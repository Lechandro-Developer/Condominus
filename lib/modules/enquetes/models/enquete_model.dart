import 'package:cloud_firestore/cloud_firestore.dart';

class OpcaoEnquete {
  final String id;
  final String texto;
  int votos;

  OpcaoEnquete({required this.id, required this.texto, this.votos = 0});

  factory OpcaoEnquete.fromMap(Map<String, dynamic> map) {
    return OpcaoEnquete(
      id: map['id'],
      texto: map['texto'],
      votos: map['votos'] ?? 0,
    );
  }
}

class EnqueteModel {
  final String id;
  final String cond;
  final String titulo;
  final String descricao;
  final DateTime criadoEm;
  final DateTime? expiracao;
  final List<OpcaoEnquete> opcoes;

  EnqueteModel({
    required this.id,
    required this.cond,
    required this.titulo,
    required this.descricao,
    required this.criadoEm,
    this.expiracao,
    required this.opcoes,
  });

  factory EnqueteModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return EnqueteModel(
      id: doc.id,
      cond: data['cond'],
      titulo: data['titulo'],
      descricao: data['descricao'],
      criadoEm: (data['criadoEm'] as Timestamp).toDate(),
      expiracao: data['expiracao'] != null
          ? (data['expiracao'] as Timestamp).toDate()
          : null,
      opcoes: (data['opcoes'] as List)
          .map(
            (o) => OpcaoEnquete(
              id: o['id'],
              texto: o['texto'],
              votos: o['votos'] ?? 0,
            ),
          )
          .toList(),
    );
  }
}
