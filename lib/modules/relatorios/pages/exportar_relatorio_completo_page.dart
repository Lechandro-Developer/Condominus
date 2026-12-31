import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/relatorios/models/relatorio_models.dart';
import 'package:projeto_condomin/modules/relatorios/services/relatorio_pdf_service.dart';
import 'package:projeto_condomin/modules/relatorios/services/relatorios_services.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class ExportarRelatorioCompletoPage extends StatefulWidget {
  final String cond;

  final PeriodoFiltro periodoInicial;

  final DateTime inicio;
  final DateTime fim;
  final bool porMes;

  const ExportarRelatorioCompletoPage({
    super.key,
    required this.cond,
    required this.periodoInicial,
    required this.inicio,
    required this.fim,
    required this.porMes,
  });

  @override
  State<ExportarRelatorioCompletoPage> createState() =>
      _ExportarRelatorioCompletoPageState();
}

class _ExportarRelatorioCompletoPageState
    extends State<ExportarRelatorioCompletoPage> {
  final _relatoriosService = RelatoriosService();
  final _pdfService = RelatorioPdfService();

  final modulos = const [
    ModuloConfig('Correspondências', 'correspondencias', Colors.blue),
    ModuloConfig('Manutenções', 'manutencao', Colors.green),
    ModuloConfig('Reclamações', 'reclamacoes', Colors.red),
    ModuloConfig('Assembleias', 'assembleias', Colors.purple),
    ModuloConfig('Visitantes', 'visitantes', Colors.orange),
    ModuloConfig('Reservas', 'reservas', Colors.teal),
    ModuloConfig('Achados e Perdidos', 'achados_perdidos', Colors.amber),
  ];

  final Set<String> _selecionados = {};

  bool _incluirResumo = true;
  bool _incluirTabela = true;
  bool _incluirGraficosPorModulo = true;

  late PeriodoFiltro _periodo;

  bool _exportando = false;

  @override
  void initState() {
    super.initState();
    _periodo = widget.periodoInicial;

    for (final m in modulos) {
      _selecionados.add(m.collection);
    }
  }

  String _periodoLabel(PeriodoFiltro p) {
    switch (p) {
      case PeriodoFiltro.semana:
        return 'Semana';
      case PeriodoFiltro.mes:
        return 'Mês';
      case PeriodoFiltro.ano:
        return 'Ano';
    }
  }

  DateTime get _inicio {
    final now = DateTime.now();
    final hoje = DateTime(now.year, now.month, now.day);

    switch (_periodo) {
      case PeriodoFiltro.semana:
        return hoje.subtract(const Duration(days: 6));
      case PeriodoFiltro.mes:
        return hoje.subtract(const Duration(days: 29));
      case PeriodoFiltro.ano:
        return hoje.subtract(const Duration(days: 364));
    }
  }

  DateTime get _fim {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  bool get _porMes => _periodo == PeriodoFiltro.ano;

  List<DateTime> _labelsComMovimento(Map<DateTime, int> dados) {
    final l =
        dados.entries
            .where((e) => e.value > 0)
            .map((e) => e.key)
            .toSet()
            .toList()
          ..sort();
    return l;
  }

  Future<void> _exportarCompleto() async {
    if (_exportando) return;

    if (_selecionados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione pelo menos 1 módulo.')),
      );
      return;
    }

    setState(() => _exportando = true);

    try {
      final inicio = _inicio;
      final fim = _fim;
      final porMes = _porMes;

      final List<SecaoModuloPdf> secoes = [];

      for (final m in modulos.where(
        (x) => _selecionados.contains(x.collection),
      )) {
        final dados = await _relatoriosService.dadosModulo(
          cond: widget.cond,
          modulo: m,
          inicio: inicio,
          fim: fim,
          porMes: porMes,
        );

        final labelsFiltradas = _labelsComMovimento(dados);

        
        if (labelsFiltradas.isEmpty) {
          continue;
        }

        final total7 = await _relatoriosService.contarDias(
          cond: widget.cond,
          modulo: m,
          dias: 7,
        );
        final total30 = await _relatoriosService.contarDias(
          cond: widget.cond,
          modulo: m,
          dias: 30,
        );
        final total = await _relatoriosService.contarTotal(
          cond: widget.cond,
          modulo: m,
        );

        secoes.add(
          SecaoModuloPdf(
            moduloNome: m.nome,
            collection: m.collection,
            cor: m.cor,
            dados: dados,
            labels: labelsFiltradas, 
            total7: total7,
            total30: total30,
            total: total,
          ),
        );
      }

      await _pdfService.gerarECompartilharPdfCompleto(
        cond: widget.cond,
        periodo: _periodo,
        inicio: inicio,
        fim: fim,
        porMes: porMes,
        secoes: secoes,
        incluirResumo: _incluirResumo,
        incluirTabela: _incluirTabela,
        incluirGraficosPorModulo: _incluirGraficosPorModulo,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao exportar: $e')));
    } finally {
      if (mounted) setState(() => _exportando = false);
    }
  }

  void _toggleTodos(bool marcar) {
    setState(() {
      _selecionados.clear();
      if (marcar) {
        for (final m in modulos) {
          _selecionados.add(m.collection);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd/MM/yyyy', 'pt_BR');
    final periodoRangeLabel = '${df.format(_inicio)} até ${df.format(_fim)}';
    final todosMarcados = _selecionados.length == modulos.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: const AppBarPadrao(
        titulo: 'Exportar Relatório Completo',
        titleWidget: Text('Exportar Relatório'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              _headerResumo(periodoRangeLabel),
              const SizedBox(height: 12),

              _card(
                title: 'Período',
                icon: Icons.date_range_rounded,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: PeriodoFiltro.values.map((p) {
                    final ativo = _periodo == p;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(_periodoLabel(p)),
                        selected: ativo,
                        selectedColor: Colors.deepPurple,
                        backgroundColor: Colors.grey[200],
                        labelStyle: TextStyle(
                          color: ativo ? Colors.white : Colors.black,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setState(() => _periodo = p),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 12),

              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _card(
                      title: 'Módulos',
                      icon: Icons.grid_view_rounded,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Selecione o que entra no PDF',
                                  style: TextStyle(
                                    color: Colors.black.withOpacity(0.65),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => _toggleTodos(!todosMarcados),
                                child: Text(
                                  todosMarcados
                                      ? 'Desmarcar tudo'
                                      : 'Marcar tudo',
                                  style: const TextStyle(
                                    color: Colors.deepPurple,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ...modulos.map((m) {
                            final checked = _selecionados.contains(
                              m.collection,
                            );
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.black.withOpacity(0.06),
                                ),
                              ),
                              child: CheckboxListTile(
                                value: checked,
                                activeColor: Colors.deepPurple,
                                title: Text(
                                  m.nome,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                subtitle: Text(
                                  'Coleção: ${m.collection}',
                                  style: TextStyle(
                                    color: Colors.black.withOpacity(0.55),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                secondary: Container(
                                  width: 12,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: m.cor,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onChanged: (v) {
                                  setState(() {
                                    if (v == true) {
                                      _selecionados.add(m.collection);
                                    } else {
                                      _selecionados.remove(m.collection);
                                    }
                                  });
                                },
                              ),
                            );
                          }),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    _card(
                      title: 'Conteúdo',
                      icon: Icons.tune_rounded,
                      child: Column(
                        children: [
                          SwitchListTile(
                            value: _incluirResumo,
                            activeThumbColor: Colors.deepPurple,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Incluir resumo (7 dias / 30 dias / total)',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            onChanged: (v) =>
                                setState(() => _incluirResumo = v),
                          ),
                          SwitchListTile(
                            value: _incluirTabela,
                            activeThumbColor: Colors.deepPurple,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Incluir tabela (Data x Quantidade)',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle: Text(
                              'Somente datas com movimentações.',
                              style: TextStyle(
                                color: Colors.black.withOpacity(0.55),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onChanged: (v) =>
                                setState(() => _incluirTabela = v),
                          ),
                          SwitchListTile(
                            value: _incluirGraficosPorModulo,
                            activeThumbColor: Colors.deepPurple,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Incluir gráfico em cada módulo (PDF)',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle: Text(
                              'Gera gráfico direto no PDF (não depende de captura da tela).',
                              style: TextStyle(
                                color: Colors.black.withOpacity(0.55),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onChanged: (v) =>
                                setState(() => _incluirGraficosPorModulo = v),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 90),
                  ],
                ),
              ),

              _bottomButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _exportando ? null : _exportarCompleto,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: _exportando
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.picture_as_pdf_rounded),
        label: Text(
          _exportando ? 'Exportando...' : 'Gerar PDF completo',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
    );
  }

  Widget _headerResumo(String periodoRangeLabel) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.deepPurple.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.deepPurple.withOpacity(0.18)),
            ),
            child: const Icon(
              Icons.library_books_rounded,
              color: Colors.deepPurple,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PDF completo',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  'Período atual: $periodoRangeLabel',
                  style: TextStyle(
                    color: Colors.black.withOpacity(0.65),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Colors.black.withOpacity(0.65)),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 14.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
