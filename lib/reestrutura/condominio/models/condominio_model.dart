class CondominioModel {
  final String id;
  final String nome;
  final String endereco;
  final String sindicoId;

  CondominioModel({
    required this.id,
    required this.nome,
    required this.endereco,
    required this.sindicoId,
  });

  factory CondominioModel.fromMap(String id, Map<String, dynamic> map) {
    return CondominioModel(
      id: id,
      nome: map['nome'] ?? '',
      endereco: map['endereco'] ?? '',
      sindicoId: map['sindicoId'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'nome': nome,
      'endereco': endereco,
      'sindicoId': sindicoId,
    };
  }

  CondominioModel copyWith({
    String? nome,
    String? endereco,
    String? sindicoId,
  }) {
    return CondominioModel(
      id: id,
      nome: nome ?? this.nome,
      endereco: endereco ?? this.endereco,
      sindicoId: sindicoId ?? this.sindicoId,
    );
  }
}
