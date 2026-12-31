import 'package:cloud_firestore/cloud_firestore.dart';

class UsersModel {
  final String id;
  final String nome;
  final String? email;
  final String role; // admin, sindico, morador
  final String? bloco;
  final String? telefone;
  final String? photoUrl;

  // 🔴 legado
  final String cond;
  final String? apartamento;

  // 🟢 novo sistema
  final String? apartamentoId;
  final String? condominioId;

  final List<String> condominiosVinculados;

  final bool ativo;

  UsersModel({
    required this.id,
    required this.nome,
    this.email,
    required this.role,
    required this.cond,
    this.apartamento,
    this.apartamentoId,
    this.condominioId,
    this.bloco,
    this.telefone,
    this.ativo = true,
    this.condominiosVinculados = const [],
    this.photoUrl,
  });

  factory UsersModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    List<String> vinculos = [];

    if (data['condominiosVinculados'] is List) {
      vinculos = List<String>.from(data['condominiosVinculados']);
    } else if (data['cond'] != null && data['cond'].toString().isNotEmpty) {
      // usuário antigo → considera o condomínio atual como vínculo
      vinculos = [data['cond'].toString()];
    }

    return UsersModel(
      id: doc.id,

      nome: (data['nome'] ?? '').toString(),
      email: data['email']?.toString(),

      role: (data['role'] ?? 'pendente').toString(),

      cond: (data['cond'] ?? '').toString(),
      apartamento: data['apartamento']?.toString(),

      apartamentoId:
          (data['apartamentoId'] == null || data['apartamentoId'] == '')
          ? null
          : data['apartamentoId'].toString(),

      condominioId: (data['condominioId'] == null || data['condominioId'] == '')
          ? null
          : data['condominioId'].toString(),

      condominiosVinculados: vinculos,

      bloco: data['bloco']?.toString(),
      telefone: data['telefone']?.toString(),

      ativo: data['ativo'] ?? true,

      photoUrl: data['photoUrl']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nome': nome,
      'email': email,
      'role': role,

      // 🔴 legado (mantém compatível)
      'cond': cond,
      'apartamento': apartamento,

      // 🟢 novo
      'apartamentoId': apartamentoId,
      'condominioId': condominioId,

      'ativo': ativo,
      'criadoEm': FieldValue.serverTimestamp(),

      'bloco': bloco,
      'telefone': telefone,

      'condominiosVinculados': condominiosVinculados,
    };
  }

  UsersModel copyWith({
    String? nome,
    String? role,
    String? cond,
    String? apartamento,
    String? apartamentoId,
    String? condominioId,
    List<String>? condominiosVinculados,
    bool? ativo,
    String? bloco,
    String? telefone,
    String? email,
  }) {
    return UsersModel(
      id: id,
      nome: nome ?? this.nome,
      email: email,
      role: role ?? this.role,
      cond: cond ?? this.cond,
      apartamento: apartamento ?? this.apartamento,
      apartamentoId: apartamentoId ?? this.apartamentoId,
      condominioId: condominioId ?? this.condominioId,
      condominiosVinculados:
          condominiosVinculados ?? this.condominiosVinculados,
      ativo: ativo ?? this.ativo,
      bloco: bloco ?? this.bloco,
      telefone: telefone ?? this.telefone,
    );
  }
}
