import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/relatorios/models/relatorio_models.dart';
import 'package:projeto_condomin/modules/relatorios/services/relatorios_services.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../pages/exportar_relatorio_completo_page.dart';
import '../services/relatorio_pdf_service.dart';

class RelatoriosSindicoPage extends StatefulWidget {
  const RelatoriosSindicoPage({super.key});

  @override
  State<RelatoriosSindicoPage> createState() => _RelatoriosSindicoPageState();
}

class _RelatoriosSindicoPageState extends State<RelatoriosSindicoPage> {
  final _relatoriosService = RelatoriosService();
  final _pdfService = RelatorioPdfService();

  String cond = '';
  PeriodoFiltro periodo = PeriodoFiltro.mes;

  late ModuloConfig moduloSelecionado;

  final modulos = const [
    ModuloConfig('Correspondências', 'correspondencias', Colors.blue),
    ModuloConfig('Manutenções', 'manutencao', Colors.green),
    ModuloConfig('Reclamações', 'reclamacoes', Colors.red),
    ModuloConfig('Assembleias', 'assembleias', Colors.purple),
    ModuloConfig('Visitantes', 'visitantes', Colors.orange),
    ModuloConfig('Reservas', 'reservas', Colors.teal),
    ModuloConfig('Achados e Perdidos', 'achados_perdidos', Colors.amber),
  ];

  final GlobalKey _chartKey = GlobalKey();

  bool _exportandoPdf = false;

  @override
  void initState() {
    super.initState();
    moduloSelecionado = modulos.first;
    _init();
  }

  Future<void> _init() async {
    final c = await _relatoriosService.buscarCondUsuarioAtual();
    if (!mounted) return;
    setState(() => cond = c);
  }

  DateTime get _inicio {
    final now = DateTime.now();
    final hoje = DateTime(now.year, now.month, now.day);

    switch (periodo) {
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

  bool get _porMes => periodo == PeriodoFiltro.ano;

  Future<Map<DateTime, int>> _dadosModulo() {
    return _relatoriosService.dadosModulo(
      cond: cond,
      modulo: moduloSelecionado,
      inicio: _inicio,
      fim: _fim,
      porMes: _porMes,
    );
  }

  Future<Uint8List?> _capturarGraficoPng() async {
    try {
      final boundary =
          _chartKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return null;

      final image = await boundary.toImage(pixelRatio: 3);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _exportarPdfModuloAtual() async {
    if (cond.isEmpty || _exportandoPdf) return;

    setState(() => _exportandoPdf = true);

    try {
      final dados = await _dadosModulo();
      final labels = _gerarLabels();

      final total7 = await _relatoriosService.contarDias(
        cond: cond,
        modulo: moduloSelecionado,
        dias: 7,
      );
      final total30 = await _relatoriosService.contarDias(
        cond: cond,
        modulo: moduloSelecionado,
        dias: 30,
      );
      final total = await _relatoriosService.contarTotal(
        cond: cond,
        modulo: moduloSelecionado,
      );

      final graficoPng = await _capturarGraficoPng();

      await _pdfService.gerarECompartilharPdf(
        cond: cond,
        periodo: periodo,
        modulo: moduloSelecionado,
        inicio: _inicio,
        fim: _fim,
        porMes: _porMes,
        dados: dados,
        labels: labels,
        total7: total7,
        total30: total30,
        total: total,
        graficoPng: graficoPng,
        incluirResumo: true,
        incluirGrafico: true,
        incluirTabela: true,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao exportar PDF: $e')));
    } finally {
      if (mounted) setState(() => _exportandoPdf = false);
    }
  }

  void _abrirExportacaoCompletaPage() {
    if (cond.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExportarRelatorioCompletoPage(
          cond: cond,
          periodoInicial: periodo,
          inicio: _inicio,
          fim: _fim,
          porMes: _porMes,
        ),
      ),
    );
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    if (cond.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBarPadrao(
        titleWidget: const Text('Relatórios'),
        centerTitle: true,
      ),
      backgroundColor: const Color(0xfff7f5fa),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _cardsHorizontais(),
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _exportandoPdf ? null : _exportarPdfModuloAtual,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _exportandoPdf
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Icon(Icons.picture_as_pdf_rounded),
                label: Text(
                  _exportandoPdf ? 'Exportando...' : 'Exportar PDF',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _abrirExportacaoCompletaPage,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.deepPurple,
                  side: BorderSide(color: Colors.deepPurple.withOpacity(0.35)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.library_books_rounded),
                label: const Text(
                  'Exportar PDF Completo',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),

            const SizedBox(height: 16),
            _resumoTopo(),
            const SizedBox(height: 16),
            _filtrosPeriodo(),
            const SizedBox(height: 12),

            Expanded(
              child: SafeArea(
                top: false,
                left: false,
                right: false,
                bottom: true,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: RepaintBoundary(key: _chartKey, child: _grafico()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= CARDS =================
  Widget _cardsHorizontais() {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: modulos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final m = modulos[i];
          final ativo = moduloSelecionado.nome == m.nome;

          return GestureDetector(
            onTap: () => setState(() => moduloSelecionado = m),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: ativo ? m.cor.withOpacity(0.15) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: ativo ? m.cor : Colors.grey.shade300),
              ),
              alignment: Alignment.center,
              child: Text(
                m.nome,
                style: TextStyle(
                  color: ativo ? m.cor : Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ================= RESUMO =================
  Widget _resumoTopo() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _boxResumo(
            '7 dias',
            _relatoriosService.contarDias(
              cond: cond,
              modulo: moduloSelecionado,
              dias: 7,
            ),
          ),
          _boxResumo(
            '30 dias',
            _relatoriosService.contarDias(
              cond: cond,
              modulo: moduloSelecionado,
              dias: 30,
            ),
          ),
          _boxResumo(
            'Total',
            _relatoriosService.contarTotal(
              cond: cond,
              modulo: moduloSelecionado,
            ),
          ),
        ],
      ),
    );
  }

  Widget _boxResumo(String label, Future<int> valor) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade600)),
        const SizedBox(height: 6),
        FutureBuilder<int>(
          future: valor,
          builder: (_, s) => Text(
            s.data?.toString() ?? '-',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: moduloSelecionado.cor,
            ),
          ),
        ),
      ],
    );
  }

  // ================= FILTRO =================
  Widget _filtrosPeriodo() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: PeriodoFiltro.values.map((p) {
        final ativo = periodo == p;
        final label = p == PeriodoFiltro.semana
            ? 'Semana'
            : p == PeriodoFiltro.mes
            ? 'Mês'
            : 'Ano';

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: ChoiceChip(
            label: Text(label),
            selected: ativo,
            selectedColor: Colors.deepPurple.withOpacity(0.18),
            onSelected: (_) => setState(() => periodo = p),
          ),
        );
      }).toList(),
    );
  }

  // ================= GRÁFICO =================
  Widget _grafico() {
    return FutureBuilder<Map<DateTime, int>>(
      future: _dadosModulo(),
      builder: (_, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('Nenhum dado'));
        }

        final dados = snapshot.data!;
        final labels = _gerarLabels();
        final maxValor = dados.values.fold<int>(0, (a, b) => a > b ? a : b);
        final intervaloY = _intervaloY(maxValor);

        return BarChart(
          BarChartData(
            maxY: (maxValor + intervaloY).toDouble(),
            gridData: FlGridData(show: true, drawVerticalLine: false),
            borderData: FlBorderData(show: false),
            barGroups: List.generate(labels.length, (i) {
              return BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: (dados[labels[i]] ?? 0).toDouble(),
                    width: 18,
                    borderRadius: BorderRadius.circular(6),
                    gradient: LinearGradient(
                      colors: [
                        moduloSelecionado.cor.withOpacity(0.7),
                        moduloSelecionado.cor,
                      ],
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                    ),
                  ),
                ],
              );
            }),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 40,
                  interval: intervaloY.toDouble(),
                  getTitlesWidget: (v, _) => Text(
                    v.toInt().toString(),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (v, _) {
                    final i = v.toInt();
                    if (i < 0 || i >= labels.length) return const SizedBox();

                    final d = labels[i];

                    if (periodo == PeriodoFiltro.semana) {
                      const dias = [
                        'Seg',
                        'Ter',
                        'Qua',
                        'Qui',
                        'Sex',
                        'Sáb',
                        'Dom',
                      ];
                      return Text(
                        dias[d.weekday - 1],
                        style: const TextStyle(fontSize: 10),
                      );
                    }

                    if (_porMes) {
                      return Text(
                        DateFormat.MMM('pt_BR').format(d),
                        style: const TextStyle(fontSize: 10),
                      );
                    }

                    if (d.day % 7 != 0) return const SizedBox();
                    return Text(
                      '${d.day}/${d.month}',
                      style: const TextStyle(fontSize: 10),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ================= HELPERS =================
  List<DateTime> _gerarLabels() {
    final List<DateTime> l = [];
    DateTime d = DateTime(_inicio.year, _inicio.month, _inicio.day);
    final fim = DateTime(_fim.year, _fim.month, _fim.day);

    while (!d.isAfter(fim)) {
      l.add(_porMes ? DateTime(d.year, d.month) : d);
      d = _porMes
          ? DateTime(d.year, d.month + 1)
          : d.add(const Duration(days: 1));
    }

    return l.toSet().toList()..sort();
  }

  int _intervaloY(int max) {
    if (max <= 10) return 1;
    if (max <= 50) return 5;
    if (max <= 100) return 10;
    if (max <= 500) return 50;
    if (max <= 1000) return 100;
    return 500;
  }
}
