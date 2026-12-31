import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:projeto_condomin/modules/relatorios/models/relatorio_models.dart';
import 'package:share_plus/share_plus.dart';

class RelatorioPdfService {
  // ===================== PUBLIC: PDF 1 MÓDULO =====================
  Future<void> gerarECompartilharPdf({
    required String cond,
    required PeriodoFiltro periodo,
    required ModuloConfig modulo,
    required DateTime inicio,
    required DateTime fim,
    required bool porMes,
    required Map<DateTime, int> dados,
    required List<DateTime> labels, 
    required int total7,
    required int total30,
    required int total,
    Uint8List? graficoPng, 
    required bool incluirResumo,
    required bool incluirGrafico,
    required bool incluirTabela,
  }) async {
    final fontRegular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );
    final fontBold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
    );

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: fontRegular, bold: fontBold),
    );

    final cor = PdfColor.fromInt(modulo.cor.value);
    final periodoLabel = _periodoLabel(periodo);

    String fmtDate(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

    final labelsFiltradas = _filtrarLabelsComMovimento(dados, labels);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 28),
        build: (_) => [
          _headerBox(
            titulo: 'Relatório - ${modulo.nome}',
            subtitulo:
                'Período: $periodoLabel | ${fmtDate(inicio)} até ${fmtDate(fim)}',
            cond: cond,
            cor: cor,
          ),
          pw.SizedBox(height: 14),

          if (incluirResumo) ...[
            pw.Text(
              'Resumo',
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _resumoCard('7 dias', total7, cor),
                _resumoCard('30 dias', total30, cor),
                _resumoCard('Total', total, cor),
              ],
            ),
            pw.SizedBox(height: 14),
          ],

          
          if (incluirGrafico) ...[
            pw.Text(
              'Gráfico',
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            if (graficoPng != null)
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  borderRadius: pw.BorderRadius.circular(12),
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Image(
                  pw.MemoryImage(graficoPng),
                  fit: pw.BoxFit.contain,
                ),
              )
            else
              _graficoBarrasPdf(
                dados: dados,
                labels: labelsFiltradas,
                cor: cor,
                porMes: porMes,
              ),
            pw.SizedBox(height: 14),
          ],

          if (incluirTabela) ...[
            pw.Text(
              'Detalhamento',
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            _tabelaDetalhamento(
              dados: dados,
              labels: labelsFiltradas,
              porMes: porMes,
              cor: cor,
            ),
          ],
        ],
        footer: (ctx) => _footer(ctx),
      ),
    );

    final dir = await getTemporaryDirectory();
    final fileName =
        'relatorio_${modulo.collection}_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(await doc.save());

    await Share.shareXFiles([
      XFile(file.path),
    ], text: 'Relatório - ${modulo.nome} ($periodoLabel)');
  }

  // ===================== PUBLIC: PDF COMPLETO =====================
  Future<void> gerarECompartilharPdfCompleto({
    required String cond,
    required PeriodoFiltro periodo,
    required DateTime inicio,
    required DateTime fim,
    required bool porMes,
    required List<SecaoModuloPdf> secoes,
    required bool incluirResumo,
    required bool incluirTabela,
    required bool incluirGraficosPorModulo,
  }) async {
    final fontRegular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );
    final fontBold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
    );

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: fontRegular, bold: fontBold),
    );

    final periodoLabel = _periodoLabel(periodo);

    String fmtDate(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 28),
        build: (_) {
          final widgets = <pw.Widget>[];

          widgets.add(
            _headerBox(
              titulo: 'Relatório Completo',
              subtitulo:
                  'Período: $periodoLabel | ${fmtDate(inicio)} até ${fmtDate(fim)}',
              cond: cond,
              cor: PdfColors.deepPurple,
              extra: 'Módulos: ${secoes.map((s) => s.moduloNome).join(', ')}',
            ),
          );
          widgets.add(pw.SizedBox(height: 14));

          for (final s in secoes) {
            final cor = PdfColor.fromInt(s.cor.value);

            
            if (s.labels.isEmpty) {
              continue;
            }

            widgets.add(_cardModuloHeader(s, cor));
            widgets.add(pw.SizedBox(height: 10));

            if (incluirResumo) {
              widgets.add(
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _resumoCard('7 dias', s.total7, cor),
                    _resumoCard('30 dias', s.total30, cor),
                    _resumoCard('Total', s.total, cor),
                  ],
                ),
              );
              widgets.add(pw.SizedBox(height: 12));
            }

            if (incluirGraficosPorModulo) {
              widgets.add(
                pw.Text(
                  'Gráfico',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              );
              widgets.add(pw.SizedBox(height: 8));
              widgets.add(
                _graficoBarrasPdf(
                  dados: s.dados,
                  labels: s.labels,
                  cor: cor,
                  porMes: porMes,
                ),
              );
              widgets.add(pw.SizedBox(height: 12));
            }

            if (incluirTabela) {
              widgets.add(
                _tabelaDetalhamento(
                  dados: s.dados,
                  labels: s.labels,
                  porMes: porMes,
                  cor: cor,
                ),
              );
            }

            widgets.add(pw.SizedBox(height: 18));
          }

          
          if (widgets.length <= 2) {
            widgets.add(
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(12),
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Text(
                  'Nenhum módulo teve movimentações no período selecionado.',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ),
            );
          }

          return widgets;
        },
        footer: (ctx) => _footer(ctx),
      ),
    );

    final dir = await getTemporaryDirectory();
    final fileName =
        'relatorio_completo_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(await doc.save());

    await Share.shareXFiles([
      XFile(file.path),
    ], text: 'Relatório Completo ($periodoLabel)');
  }

  // ===================== HELPERS (labels) =====================
  List<DateTime> _filtrarLabelsComMovimento(
    Map<DateTime, int> dados,
    List<DateTime> labels,
  ) {
    // se labels veio vazio, gera por dados
    if (labels.isEmpty) {
      final l =
          dados.entries
              .where((e) => e.value > 0)
              .map((e) => e.key)
              .toSet()
              .toList()
            ..sort();
      return l;
    }

    return labels.where((d) => (dados[d] ?? 0) > 0).toSet().toList()..sort();
  }

  // ===================== UI PDF: card header módulo =====================
  pw.Widget _cardModuloHeader(SecaoModuloPdf s, PdfColor cor) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(color: PdfColors.grey300),
        color: PdfColors.white,
      ),
      child: pw.Row(
        children: [
          pw.Container(
            width: 8,
            height: 42,
            decoration: pw.BoxDecoration(
              color: cor,
              borderRadius: pw.BorderRadius.circular(6),
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  s.moduloNome,
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Coleção: ${s.collection}',
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===================== UI PDF: gráfico em PDF (1 por módulo) =====================
  pw.Widget _graficoBarrasPdf({
    required Map<DateTime, int> dados,
    required List<DateTime> labels,
    required PdfColor cor,
    required bool porMes,
  }) {
    if (labels.isEmpty) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(12),
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Text('Sem movimentações no período.'),
      );
    }

    final maxV = labels.fold<int>(0, (acc, d) {
      final v = dados[d] ?? 0;
      return v > acc ? v : acc;
    });

    final chartH = 100.0;
    final barW = 10.0;
    final gap = 4.0;

    String xLabel(DateTime d) {
      if (porMes) return DateFormat('MMM/yy', 'pt_BR').format(d);
      return DateFormat('dd/MM', 'pt_BR').format(d);
    }

    final step = labels.length <= 10
        ? 1
        : labels.length <= 20
        ? 2
        : labels.length <= 40
        ? 4
        : 6;

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(color: PdfColors.grey300),
        color: PdfColors.white,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            height: chartH,
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: List.generate(labels.length, (i) {
                final d = labels[i];
                final v = dados[d] ?? 0;
                final double h = (maxV <= 0)
                    ? 0.0
                    : (v.toDouble() / maxV.toDouble()) * chartH;

                return pw.Container(
                  width: barW,
                  margin: pw.EdgeInsets.only(
                    right: i == labels.length - 1 ? 0 : gap,
                  ),
                  child: pw.Container(
                    height: h,
                    decoration: pw.BoxDecoration(
                      color: cor,
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                  ),
                );
              }),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Wrap(
            spacing: 8,
            runSpacing: 4,
            children: List.generate(labels.length, (i) {
              if (i % step != 0) return pw.SizedBox();
              final d = labels[i];
              final v = dados[d] ?? 0;
              return pw.Text(
                '${xLabel(d)}: $v',
                style: pw.TextStyle(fontSize: 8, color: PdfColors.grey800),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ===================== UI PDF: tabela (só >0) =====================
  pw.Widget _tabelaDetalhamento({
    required Map<DateTime, int> dados,
    required List<DateTime> labels,
    required bool porMes,
    required PdfColor cor,
  }) {
    String fmtDate(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

    if (labels.isEmpty) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(12),
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Text('Sem movimentações no período.'),
      );
    }

    return pw.Table.fromTextArray(
      headerStyle: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: pw.BoxDecoration(color: cor),
      cellAlignment: pw.Alignment.centerLeft,
      cellStyle: const pw.TextStyle(fontSize: 10),
      columnWidths: {
        0: const pw.FlexColumnWidth(2),
        1: const pw.FlexColumnWidth(1),
      },
      headers: const ['Data', 'Quantidade'],
      data: labels.map((d) {
        final qtd = dados[d] ?? 0;
        final label = porMes
            ? DateFormat('MMM/yyyy', 'pt_BR').format(d)
            : fmtDate(d);
        return [label, qtd.toString()];
      }).toList(),
    );
  }

  // ===================== UI PDF: header/footer/cards =====================
  String _periodoLabel(PeriodoFiltro periodo) {
    switch (periodo) {
      case PeriodoFiltro.semana:
        return 'Semana';
      case PeriodoFiltro.mes:
        return 'Mês';
      case PeriodoFiltro.ano:
        return 'Ano';
    }
  }

  pw.Widget _footer(pw.Context ctx) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 10),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Gerado em ${DateFormat('dd/MM/yyyy HH:mm', 'pt_BR').format(DateTime.now())}',
            style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
          pw.Text(
            'Página ${ctx.pageNumber}/${ctx.pagesCount}',
            style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
          ),
        ],
      ),
    );
  }

  pw.Widget _headerBox({
    required String titulo,
    required String subtitulo,
    required String cond,
    required PdfColor cor,
    String? extra,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 10,
            height: 52,
            decoration: pw.BoxDecoration(
              color: cor,
              borderRadius: pw.BorderRadius.circular(8),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  titulo,
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(subtitulo, style: const pw.TextStyle(fontSize: 10)),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Condomínio: $cond',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                if (extra != null) ...[
                  pw.SizedBox(height: 8),
                  pw.Text(extra, style: const pw.TextStyle(fontSize: 10)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _resumoCard(String label, int value, PdfColor cor) {
    return pw.Expanded(
      child: pw.Container(
        margin: const pw.EdgeInsets.symmetric(horizontal: 4),
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          borderRadius: pw.BorderRadius.circular(12),
          border: pw.Border.all(color: PdfColors.grey300),
          color: PdfColors.white,
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              value.toString(),
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: cor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
