import 'package:flutter/material.dart';

enum PeriodoFiltro { semana, mes, ano }

class ModuloConfig {
  final String nome;
  final String collection;
  final Color cor;

  const ModuloConfig(this.nome, this.collection, this.cor);
}

class SecaoModuloPdf {
  final String moduloNome;
  final String collection;
  final Color cor;
  final Map<DateTime, int> dados;
  final List<DateTime> labels; //FILTRADAS ( > 0)
  final int total7;
  final int total30;
  final int total;

  SecaoModuloPdf({
    required this.moduloNome,
    required this.collection,
    required this.cor,
    required this.dados,
    required this.labels,
    required this.total7,
    required this.total30,
    required this.total,
  });
}
