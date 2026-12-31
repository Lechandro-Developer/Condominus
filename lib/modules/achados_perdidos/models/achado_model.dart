import 'package:cloud_firestore/cloud_firestore.dart';

class AchadoModel {
  final String id;
  final String titulo;
  final String descricao;
  final String local;
  final String status; // encontrado | entregue | arquivado
  final String? imagemUrl;

  final String criadoPorUid;
  final String criadoPorNome;

  final DateTime criadoEm;

  final String? entreguePara;
  final DateTime? entregueEm;

  AchadoModel({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.local,
    required this.status,
    this.imagemUrl,
    required this.criadoPorUid,
    required this.criadoPorNome,
    required this.criadoEm,
    this.entreguePara,
    this.entregueEm,
  });

  factory AchadoModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    DateTime toDate(dynamic v) {
      if (v == null) return DateTime.fromMillisecondsSinceEpoch(0);
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      return DateTime.fromMillisecondsSinceEpoch(0);
    }

    return AchadoModel(
      id: doc.id,
      titulo: (data['titulo'] ?? '').toString(),
      descricao: (data['descricao'] ?? '').toString(),
      local: (data['local'] ?? '').toString(),
      status: (data['status'] ?? 'encontrado').toString(),
      imagemUrl:
          (data['imagemUrl'] == null || data['imagemUrl'].toString().isEmpty)
          ? null
          : data['imagemUrl'].toString(),
      criadoPorUid: (data['criadoPorUid'] ?? '').toString(),
      criadoPorNome: (data['criadoPorNome'] ?? '').toString(),
      criadoEm: toDate(data['criadoEm']),
      entreguePara: data['entreguePara']?.toString(),
      entregueEm: data['entregueEm'] == null
          ? null
          : toDate(data['entregueEm']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'titulo': titulo.trim(),
      'descricao': descricao.trim(),
      'local': local.trim(),
      'status': status,
      'imagemUrl': imagemUrl,
      'criadoPorUid': criadoPorUid,
      'criadoPorNome': criadoPorNome,
      'criadoEm': FieldValue.serverTimestamp(),
      'entreguePara': entreguePara,
      'entregueEm': entregueEm == null ? null : Timestamp.fromDate(entregueEm!),
    };
  }

  AchadoModel copyWith({
    String? titulo,
    String? descricao,
    String? local,
    String? status,
    String? imagemUrl,
    String? entreguePara,
    DateTime? entregueEm,
  }) {
    return AchadoModel(
      id: id,
      titulo: titulo ?? this.titulo,
      descricao: descricao ?? this.descricao,
      local: local ?? this.local,
      status: status ?? this.status,
      imagemUrl: imagemUrl ?? this.imagemUrl,
      criadoPorUid: criadoPorUid,
      criadoPorNome: criadoPorNome,
      criadoEm: criadoEm,
      entreguePara: entreguePara ?? this.entreguePara,
      entregueEm: entregueEm ?? this.entregueEm,
    );
  }
}
