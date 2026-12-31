class ApartamentoModel {
  final String id;
  final String numero;
  final String? asaasCustomerId;
  final String? responsavelNome;
  final String? responsavelCpf;
  final bool? ativo;

  ApartamentoModel({
    required this.id,
    required this.numero,
    this.asaasCustomerId,
    this.responsavelNome,
    this.responsavelCpf,
    this.ativo,
  });

  factory ApartamentoModel.fromMap(String id, Map<String, dynamic> map) {
    return ApartamentoModel(
      id: id,
      numero: map['numero'],
      asaasCustomerId: map['asaasCustomerId'],
      responsavelNome: map['responsavelNome'],
      responsavelCpf: map['responsavelCpf'],
      ativo: map['ativo'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'numero': numero,
      'asaasCustomerId': asaasCustomerId,
      'responsavelNome': responsavelNome,
      'responsavelCpf': responsavelCpf,
      'ativo': ativo,
    };
  }

  ApartamentoModel copyWith({
    String? numero,
    String? asaasCustomerId,
  }) {
    return ApartamentoModel(
      id: id,
      numero: numero ?? this.numero,
      asaasCustomerId: asaasCustomerId ?? this.asaasCustomerId,
      responsavelNome: responsavelNome ?? responsavelNome,
      responsavelCpf: responsavelCpf ?? responsavelCpf,
      ativo: ativo ?? ativo,
    );
  }
}
