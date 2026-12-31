import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/advertencias_model.dart';

class OcorrenciasPdfService {
  final DateFormat _dfData = DateFormat('dd/MM/yyyy');
  final DateFormat _dfDataHora = DateFormat('dd/MM/yyyy HH:mm');
  final DateFormat _dfMesAno = DateFormat('MMMM/yyyy', 'pt_BR');
  final NumberFormat _moeda = NumberFormat.simpleCurrency(locale: 'pt_BR');

  String _mesAnoLabel(DateTime mesReferencia) {
    final texto = _dfMesAno.format(
      DateTime(mesReferencia.year, mesReferencia.month),
    );
    return texto.isNotEmpty
        ? '${texto[0].toUpperCase()}${texto.substring(1)}'
        : '';
  }

  double _somarValores(List<OcorrenciasModel> ocorrencias) {
    return ocorrencias.fold<double>(0, (acc, o) => acc + (o.valor ?? 0));
  }

  Future<File> gerarPdfOcorrencias({
    required List<OcorrenciasModel> ocorrencias,
    required String tituloRelatorio,
    required DateTime mesReferencia,
    String? nomeCondominio,
  }) async {
    final regularFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );

    final boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
    );

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
    );

    final inicioMes = DateTime(mesReferencia.year, mesReferencia.month, 1);
    final fimMes = DateTime(mesReferencia.year, mesReferencia.month + 1, 1);

    final ocorrenciasDoMes = ocorrencias.where((o) {
      return !o.criadoEm.isBefore(inicioMes) && o.criadoEm.isBefore(fimMes);
    }).toList()..sort((a, b) => a.criadoEm.compareTo(b.criadoEm));

    final agora = DateTime.now();
    final registradas = ocorrenciasDoMes
        .where((o) => o.criadoEm.isBefore(agora))
        .toList();
    final futuras = ocorrenciasDoMes
        .where((o) => !o.criadoEm.isBefore(agora))
        .toList();

    final totalValores = _somarValores(ocorrenciasDoMes);
    final dataEmissao = DateTime.now();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 28),
        header: (context) => _buildHeader(
          tituloRelatorio: tituloRelatorio,
          nomeCondominio: nomeCondominio,
          dataEmissao: dataEmissao,
          mesReferencia: mesReferencia,
          boldFont: boldFont,
        ),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          pw.SizedBox(height: 12),
          _buildResumo(
            total: ocorrenciasDoMes.length,
            registradas: registradas.length,
            futuras: futuras.length,
            totalValores: totalValores,
            boldFont: boldFont,
          ),
          pw.SizedBox(height: 18),
          _buildSecaoTitulo('Ocorrências já registradas no mês', boldFont),
          pw.SizedBox(height: 8),
          _buildTabelaOcorrencias(registradas, boldFont: boldFont),
          pw.SizedBox(height: 18),
          _buildSecaoTitulo('Ocorrências futuras no mês', boldFont),
          pw.SizedBox(height: 8),
          _buildTabelaOcorrencias(futuras, boldFont: boldFont),
          pw.SizedBox(height: 18),
          _buildObservacoes(boldFont: boldFont, mesReferencia: mesReferencia),
        ],
      ),
    );

    final Uint8List bytes = await pdf.save();
    final dir = await getTemporaryDirectory();

    final nomeArquivo =
        'ocorrencias_${mesReferencia.year}_${mesReferencia.month.toString().padLeft(2, '0')}.pdf';

    final file = File('${dir.path}/$nomeArquivo');
    await file.writeAsBytes(bytes, flush: true);

    return file;
  }

  pw.Widget _buildHeader({
    required String tituloRelatorio,
    required String? nomeCondominio,
    required DateTime dataEmissao,
    required DateTime mesReferencia,
    required pw.Font boldFont,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 1),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 42,
            height: 42,
            decoration: pw.BoxDecoration(
              color: PdfColors.red700,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            alignment: pw.Alignment.center,
            child: pw.Text(
              'A',
              style: pw.TextStyle(
                font: boldFont,
                color: PdfColors.white,
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  tituloRelatorio.toUpperCase(),
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  nomeCondominio?.trim().isNotEmpty == true
                      ? nomeCondominio!.trim()
                      : 'Condomínio',
                  style: const pw.TextStyle(
                    fontSize: 11,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Mês de referência: ${_mesAnoLabel(mesReferencia)}',
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Emitido em ${_dfDataHora.format(dataEmissao)}',
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 1),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Relatório gerado pelo sistema',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
          pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildResumo({
    required int total,
    required int registradas,
    required int futuras,
    required double totalValores,
    required pw.Font boldFont,
  }) {
    pw.Widget card(String titulo, String valor) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            borderRadius: pw.BorderRadius.circular(10),
            border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                titulo,
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Text(
                valor,
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return pw.Column(
      children: [
        pw.Row(
          children: [
            card('Total no mês', total.toString()),
            pw.SizedBox(width: 10),
            card('Já registradas', registradas.toString()),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          children: [
            card('Futuras', futuras.toString()),
            pw.SizedBox(width: 10),
            card('Total em valores', _moeda.format(totalValores)),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildSecaoTitulo(String titulo, pw.Font boldFont) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        color: PdfColors.red50,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: PdfColors.red100),
      ),
      child: pw.Text(
        titulo,
        style: pw.TextStyle(
          font: boldFont,
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.red700,
        ),
      ),
    );
  }

  pw.Widget _buildTabelaOcorrencias(
    List<OcorrenciasModel> ocorrencias, {
    required pw.Font boldFont,
  }) {
    if (ocorrencias.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(16),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(10),
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Text(
          'Nenhuma ocorrência nesta seção.',
          style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
        ),
      );
    }

    final data = ocorrencias.map((o) {
      final bloco = (o.bloco ?? '').trim();
      final apt = o.apartamento.trim();

      final unidade = [
        if (bloco.isNotEmpty) 'Bloco $bloco',
        if (apt.isNotEmpty) 'Ap $apt',
      ].join(' | ');

      return [
        _dfData.format(o.criadoEm),
        o.moradorNome,
        unidade.isEmpty ? 'Não informado' : unidade,
        o.tipo,
        o.descricao,
        o.valor != null ? _moeda.format(o.valor) : '-',
      ];
    }).toList();

    return pw.TableHelper.fromTextArray(
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.6),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.red700),
      headerStyle: pw.TextStyle(
        font: boldFont,
        color: PdfColors.white,
        fontSize: 10,
        fontWeight: pw.FontWeight.bold,
      ),
      cellStyle: const pw.TextStyle(fontSize: 9.2, color: PdfColors.black),
      cellAlignment: pw.Alignment.centerLeft,
      headerAlignment: pw.Alignment.centerLeft,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      headerPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      columnWidths: {
        0: const pw.FlexColumnWidth(1.0),
        1: const pw.FlexColumnWidth(1.6),
        2: const pw.FlexColumnWidth(1.4),
        3: const pw.FlexColumnWidth(1.4),
        4: const pw.FlexColumnWidth(2.6),
        5: const pw.FlexColumnWidth(1.0),
      },
      headers: const [
        'Data',
        'Morador',
        'Unidade',
        'Tipo',
        'Descrição',
        'Valor',
      ],
      data: data,
      rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
    );
  }

  pw.Widget _buildObservacoes({
    required pw.Font boldFont,
    required DateTime mesReferencia,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Observações',
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            'Este relatório considera somente as ocorrências do mês de ${_mesAnoLabel(mesReferencia)}.',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
        ],
      ),
    );
  }
}
