import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/correspondencia_model.dart';

class CorrespondenciaPdfService {
  final DateFormat _dfData = DateFormat('dd/MM/yyyy');
  final DateFormat _dfDataHora = DateFormat('dd/MM/yyyy HH:mm');

  String _statusLabel(CorrespondenciaModel c) {
    return (c.status).toString().trim().toLowerCase() == 'entregue'
        ? 'Entregue'
        : 'Pendente';
  }

  int _qtdPendentes(List<CorrespondenciaModel> itens) {
    return itens.where((c) => _statusLabel(c) == 'Pendente').length;
  }

  int _qtdEntregues(List<CorrespondenciaModel> itens) {
    return itens.where((c) => _statusLabel(c) == 'Entregue').length;
  }

  int _qtdSemBloco(List<CorrespondenciaModel> itens) {
    return itens.where((c) => (c.bloco ?? '').trim().isEmpty).length;
  }

  int _qtdSemApto(List<CorrespondenciaModel> itens) {
    return itens.where((c) => (c.apartamento ?? '').trim().isEmpty).length;
  }

  List<CorrespondenciaModel> _ordenadas(List<CorrespondenciaModel> itens) {
    final lista = [...itens];
    lista.sort((a, b) => b.criadoEm.toDate().compareTo(a.criadoEm.toDate()));
    return lista;
  }

  Future<File> gerarPdfCorrespondencias({
    required List<CorrespondenciaModel> correspondencias,
    String? nomeCondominio,
    String tituloRelatorio = 'Relatório de Correspondências',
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

    final lista = _ordenadas(correspondencias);
    final total = lista.length;
    final pendentes = _qtdPendentes(lista);
    final entregues = _qtdEntregues(lista);
    final semBloco = _qtdSemBloco(lista);
    final semApto = _qtdSemApto(lista);
    final dataEmissao = DateTime.now();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(22, 22, 22, 22),
        header: (context) => _buildHeader(
          tituloRelatorio: tituloRelatorio,
          nomeCondominio: nomeCondominio,
          dataEmissao: dataEmissao,
          boldFont: boldFont,
        ),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          pw.SizedBox(height: 8),
          _buildResumo(
            total: total,
            pendentes: pendentes,
            entregues: entregues,
            semBloco: semBloco,
            semApto: semApto,
            boldFont: boldFont,
          ),
          pw.SizedBox(height: 16),
          _buildSecaoTitulo('Lista de correspondências', boldFont),
          pw.SizedBox(height: 8),
          _buildTabelaCorrespondencias(lista, boldFont: boldFont),
          pw.SizedBox(height: 16),
          _buildObservacoes(boldFont: boldFont, correspondencias: lista),
        ],
      ),
    );

    final Uint8List bytes = await pdf.save();
    final dir = await getTemporaryDirectory();
    final nomeArquivo =
        'correspondencias_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final file = File('${dir.path}/$nomeArquivo');
    await file.writeAsBytes(bytes, flush: true);

    return file;
  }

  pw.Widget _buildHeader({
    required String tituloRelatorio,
    required String? nomeCondominio,
    required DateTime dataEmissao,
    required pw.Font boldFont,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.8),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Container(
            width: 46,
            height: 46,
            decoration: pw.BoxDecoration(
              gradient: const pw.LinearGradient(
                colors: [PdfColors.deepPurple, PdfColors.purple300],
              ),
              borderRadius: pw.BorderRadius.circular(12),
            ),
            alignment: pw.Alignment.center,
            child: pw.Text(
              'C',
              style: pw.TextStyle(
                font: boldFont,
                color: PdfColors.white,
                fontSize: 22,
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
                    fontSize: 17,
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
                    fontSize: 10.8,
                    color: PdfColors.grey800,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Emitido em ${_dfDataHora.format(dataEmissao)}',
                  style: const pw.TextStyle(
                    fontSize: 9.5,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: pw.BoxDecoration(
              color: PdfColors.deepPurple50,
              borderRadius: pw.BorderRadius.circular(999),
              border: pw.Border.all(color: PdfColors.deepPurple100),
            ),
            child: pw.Text(
              'Condôminus',
              style: pw.TextStyle(
                font: boldFont,
                fontSize: 9.5,
                color: PdfColors.deepPurple,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 0.8),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Relatório gerado pelo sistema Condôminus',
            style: const pw.TextStyle(fontSize: 8.8, color: PdfColors.grey600),
          ),
          pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8.8, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildResumo({
    required int total,
    required int pendentes,
    required int entregues,
    required int semBloco,
    required int semApto,
    required pw.Font boldFont,
  }) {
    pw.Widget card(
      String titulo,
      String valor, {
      PdfColor bg = PdfColors.grey100,
      PdfColor border = PdfColors.grey300,
      PdfColor valueColor = PdfColors.black,
    }) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: pw.BorderRadius.circular(12),
          border: pw.Border.all(color: border, width: 0.8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              titulo,
              style: const pw.TextStyle(
                fontSize: 8.6,
                color: PdfColors.grey700,
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Text(
              valor,
              style: pw.TextStyle(
                font: boldFont,
                fontSize: 12.4,
                fontWeight: pw.FontWeight.bold,
                color: valueColor,
              ),
            ),
          ],
        ),
      );
    }

    pw.Widget rowCards(List<pw.Widget> cards) {
      return pw.Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            pw.Expanded(child: cards[i]),
            if (i < cards.length - 1) pw.SizedBox(width: 8),
          ],
        ],
      );
    }

    return pw.Column(
      children: [
        rowCards([
          card('Total', total.toString()),
          card(
            'Pendentes',
            pendentes.toString(),
            bg: PdfColors.orange50,
            border: PdfColors.orange100,
            valueColor: PdfColors.orange800,
          ),
          card(
            'Entregues',
            entregues.toString(),
            bg: PdfColors.green50,
            border: PdfColors.green100,
            valueColor: PdfColors.green700,
          ),
        ]),
        pw.SizedBox(height: 8),
        rowCards([
          card('Sem bloco', semBloco.toString()),
          card('Sem apartamento', semApto.toString()),
          card(
            'Taxa de entrega',
            total > 0
                ? '${((entregues / total) * 100).toStringAsFixed(0)}%'
                : '0%',
            bg: PdfColors.deepPurple50,
            border: PdfColors.deepPurple100,
            valueColor: PdfColors.deepPurple,
          ),
        ]),
      ],
    );
  }

  pw.Widget _buildSecaoTitulo(String titulo, pw.Font boldFont) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: pw.BoxDecoration(
        gradient: const pw.LinearGradient(
          colors: [PdfColors.deepPurple50, PdfColors.purple50],
        ),
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: PdfColors.deepPurple100),
      ),
      child: pw.Text(
        titulo,
        style: pw.TextStyle(
          font: boldFont,
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.deepPurple,
        ),
      ),
    );
  }

  pw.Widget _buildTabelaCorrespondencias(
    List<CorrespondenciaModel> correspondencias, {
    required pw.Font boldFont,
  }) {
    if (correspondencias.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(16),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(10),
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Text(
          'Nenhuma correspondência encontrada.',
          style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
        ),
      );
    }

    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(
          gradient: pw.LinearGradient(
            colors: [PdfColors.deepPurple, PdfColors.purple300],
          ),
        ),
        children: [
          _cellHeader('Morador', boldFont),
          _cellHeader('Bloco', boldFont),
          _cellHeader('Apto', boldFont),
          _cellHeader('Status', boldFont),
          _cellHeader('Criada em', boldFont),
          _cellHeader('Entregue em', boldFont),
          _cellHeader('Descrição', boldFont),
        ],
      ),
    ];

    for (int i = 0; i < correspondencias.length; i++) {
      final c = correspondencias[i];
      final bloco = (c.bloco ?? '').trim();
      final apartamento = (c.apartamento ?? '').trim();
      final status = _statusLabel(c);

      rows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: i.isEven ? PdfColors.white : PdfColors.grey100,
          ),
          verticalAlignment: pw.TableCellVerticalAlignment.middle,
          children: [
            _cellBody(c.moradorNome),
            _cellBody(bloco.isEmpty ? '-' : bloco),
            _cellBody(apartamento.isEmpty ? '-' : apartamento),
            _cellStatus(status, boldFont),
            _cellBody(_dfData.format(c.criadoEm.toDate())),
            _cellBody(
              c.entregueEm != null
                  ? _dfData.format(c.entregueEm!.toDate())
                  : '-',
            ),
            _cellBody(c.descricao.trim().isEmpty ? '-' : c.descricao.trim()),
          ],
        ),
      );
    }

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {
        0: const pw.FlexColumnWidth(1.55),
        1: const pw.FlexColumnWidth(0.55),
        2: const pw.FlexColumnWidth(0.70),
        3: const pw.FlexColumnWidth(0.90),
        4: const pw.FlexColumnWidth(0.90),
        5: const pw.FlexColumnWidth(0.90),
        6: const pw.FlexColumnWidth(1.90),
      },
      children: rows,
    );
  }

  pw.Widget _cellHeader(String text, pw.Font boldFont) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 7),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: boldFont,
          color: PdfColors.white,
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  pw.Widget _cellBody(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      child: pw.Text(
        text,
        style: const pw.TextStyle(fontSize: 7.9, color: PdfColors.black),
      ),
    );
  }

  pw.Widget _cellStatus(String value, pw.Font boldFont) {
    final isEntregue = value.toLowerCase() == 'entregue';
    final bgColor = isEntregue ? PdfColors.green50 : PdfColors.orange50;
    final textColor = isEntregue ? PdfColors.green700 : PdfColors.orange800;
    final borderColor = isEntregue ? PdfColors.green100 : PdfColors.orange100;

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      child: pw.Center(
        child: pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: pw.BoxDecoration(
            color: bgColor,
            borderRadius: pw.BorderRadius.circular(8),
            border: pw.Border.all(color: borderColor, width: 0.6),
          ),
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 7.4,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }

  pw.Widget _buildObservacoes({
    required pw.Font boldFont,
    required List<CorrespondenciaModel> correspondencias,
  }) {
    final pendentes = _qtdPendentes(correspondencias);
    final entregues = _qtdEntregues(correspondencias);

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(12),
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
          pw.Bullet(
            text:
                'Este relatório considera as correspondências listadas no momento da exportação.',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
          pw.Bullet(
            text:
                'Foram encontradas ${correspondencias.length} correspondência(s), sendo $pendentes pendente(s) e $entregues entregue(s).',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
          pw.Bullet(
            text:
                'Campos de bloco e apartamento podem aparecer como "-" quando não informados no cadastro.',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
          pw.Bullet(
            text:
                'A data de entrega só aparece quando a correspondência já foi marcada como entregue.',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
        ],
      ),
    );
  }
}
