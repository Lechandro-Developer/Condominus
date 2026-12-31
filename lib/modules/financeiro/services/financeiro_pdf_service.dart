import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:projeto_condomin/modules/financeiro/models/financeiro_model.dart';

class FinanceiroPdfService {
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

  Future<File> gerarPdfFinanceiro({
    required List<FinanceiroModel> lancamentos,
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

    final entradas = lancamentos
        .where((e) => e.tipo == 'entrada')
        .fold<double>(0, (s, e) => s + e.valor);

    final saidas = lancamentos
        .where((e) => e.tipo == 'saida')
        .fold<double>(0, (s, e) => s + e.valor);

    final valorPago = lancamentos
        .where((e) => e.status == 'pago')
        .fold<double>(0, (s, e) => s + e.valor);

    final pendentes = lancamentos.where((e) => e.status == 'pendente').length;
    final vencidos = lancamentos.where((e) => e.status == 'vencido').length;
    final qtdPagos = lancamentos.where((e) => e.status == 'pago').length;

    final saldo = entradas - saidas;
    final dataEmissao = DateTime.now();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(22, 22, 22, 22),
        header: (context) => _buildHeader(
          nomeCondominio: nomeCondominio,
          dataEmissao: dataEmissao,
          mesReferencia: mesReferencia,
          boldFont: boldFont,
        ),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          pw.SizedBox(height: 8),
          _buildResumo(
            totalLancamentos: lancamentos.length,
            entradas: entradas,
            saidas: saidas,
            saldo: saldo,
            valorPago: valorPago,
            pendentes: pendentes,
            vencidos: vencidos,
            qtdPagos: qtdPagos,
            boldFont: boldFont,
            mesReferencia: mesReferencia,
          ),
          pw.SizedBox(height: 16),
          _buildSecaoTitulo('Lançamentos do mês', boldFont),
          pw.SizedBox(height: 8),
          _buildTabelaLancamentos(lancamentos, boldFont: boldFont),
          pw.SizedBox(height: 16),
          _buildObservacoes(
            boldFont: boldFont,
            mesReferencia: mesReferencia,
            lancamentos: lancamentos,
          ),
        ],
      ),
    );

    final Uint8List bytes = await pdf.save();
    final dir = await getTemporaryDirectory();

    final nomeArquivo =
        'financeiro_${mesReferencia.year}_${mesReferencia.month.toString().padLeft(2, '0')}.pdf';

    final file = File('${dir.path}/$nomeArquivo');
    await file.writeAsBytes(bytes, flush: true);

    return file;
  }

  pw.Widget _buildHeader({
    required String? nomeCondominio,
    required DateTime dataEmissao,
    required DateTime mesReferencia,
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
              'F',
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
                  'RELATÓRIO FINANCEIRO',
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
                  'Mês de referência: ${_mesAnoLabel(mesReferencia)}',
                  style: const pw.TextStyle(
                    fontSize: 9.8,
                    color: PdfColors.grey700,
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
    required int totalLancamentos,
    required double entradas,
    required double saidas,
    required double saldo,
    required double valorPago,
    required int pendentes,
    required int vencidos,
    required int qtdPagos,
    required pw.Font boldFont,
    required DateTime mesReferencia,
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
          card('Lançamentos', totalLancamentos.toString()),
          card('Pendentes', pendentes.toString()),
          card('Vencidos', vencidos.toString()),
        ]),
        pw.SizedBox(height: 8),
        rowCards([
          card(
            'Entradas',
            _moeda.format(entradas),
            bg: PdfColors.green50,
            border: PdfColors.green100,
            valueColor: PdfColors.green700,
          ),
          card(
            'Saídas',
            _moeda.format(saidas),
            bg: PdfColors.red50,
            border: PdfColors.red100,
            valueColor: PdfColors.red700,
          ),
          card(
            'Saldo',
            _moeda.format(saldo),
            bg: PdfColors.deepPurple50,
            border: PdfColors.deepPurple100,
            valueColor: PdfColors.deepPurple,
          ),
        ]),
        pw.SizedBox(height: 8),
        rowCards([
          card('Qtde pagos', qtdPagos.toString()),
          card(
            'Valor pago',
            _moeda.format(valorPago),
            bg: PdfColors.blue50,
            border: PdfColors.blue100,
            valueColor: PdfColors.blue700,
          ),
          card('Período', _mesAnoLabel(mesReferencia)),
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

  pw.Widget _buildTabelaLancamentos(
    List<FinanceiroModel> lancamentos, {
    required pw.Font boldFont,
  }) {
    if (lancamentos.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(16),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(10),
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Text(
          'Nenhum lançamento neste período.',
          style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
        ),
      );
    }

    final data = lancamentos.map((e) {
      return [
        e.titulo,
        e.tipo == 'entrada' ? 'Entrada' : 'Saída',
        e.categoria,
        _moeda.format(e.valor),
        e.status.toUpperCase(),
        _dfData.format(e.vencimento),
      ];
    }).toList();

    return pw.TableHelper.fromTextArray(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      headerDecoration: const pw.BoxDecoration(
        gradient: pw.LinearGradient(
          colors: [PdfColors.deepPurple, PdfColors.purple300],
        ),
      ),
      headerStyle: pw.TextStyle(
        font: boldFont,
        color: PdfColors.white,
        fontSize: 8.5,
        fontWeight: pw.FontWeight.bold,
      ),
      cellStyle: const pw.TextStyle(fontSize: 8.2, color: PdfColors.black),
      cellAlignment: pw.Alignment.centerLeft,
      headerAlignment: pw.Alignment.centerLeft,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      headerPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 7),
      columnWidths: {
        0: const pw.FlexColumnWidth(1.8),
        1: const pw.FlexColumnWidth(0.9),
        2: const pw.FlexColumnWidth(1.2),
        3: const pw.FlexColumnWidth(0.9),
        4: const pw.FlexColumnWidth(0.85),
        5: const pw.FlexColumnWidth(0.9),
      },
      headers: const [
        'Título',
        'Tipo',
        'Categoria',
        'Valor',
        'Status',
        'Vencimento',
      ],
      data: data,
      rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
    );
  }

  pw.Widget _buildObservacoes({
    required pw.Font boldFont,
    required DateTime mesReferencia,
    required List<FinanceiroModel> lancamentos,
  }) {
    final entradas = lancamentos.where((e) => e.tipo == 'entrada').length;
    final saidas = lancamentos.where((e) => e.tipo == 'saida').length;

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
                'Este relatório considera os lançamentos do mês de ${_mesAnoLabel(mesReferencia)}.',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
          pw.Bullet(
            text:
                'No período: $entradas lançamento(s) de entrada e $saidas lançamento(s) de saída.',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
          pw.Bullet(
            text:
                'O campo "Valor pago" representa a soma dos lançamentos com status "PAGO".',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
        ],
      ),
    );
  }
}
