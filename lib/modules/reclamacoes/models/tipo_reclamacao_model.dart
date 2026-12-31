import 'package:cloud_firestore/cloud_firestore.dart';

class TipoReclamacaoModel {
  final String id;
  final String titulo;
  final String cond;
  final bool ativo;
  final Timestamp? criadoEm;

  TipoReclamacaoModel({
    required this.id,
    required this.titulo,
    required this.cond,
    this.ativo = true,
    this.criadoEm,
  });

  factory TipoReclamacaoModel.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>? ?? {});

    return TipoReclamacaoModel(
      id: doc.id,
      titulo: (data['titulo'] ?? '').toString(),
      cond: (data['cond'] ?? '').toString(),
      ativo: data['ativo'] ?? true,
      criadoEm: data['criadoEm'] as Timestamp?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'titulo': titulo.trim(),
      'tituloLower': titulo.trim().toLowerCase(),
      'cond': cond,
      'ativo': ativo,
      'criadoEm': FieldValue.serverTimestamp(),
    };
  }
}
