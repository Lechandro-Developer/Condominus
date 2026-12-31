import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:projeto_condomin/models/users_model.dart';

class MoradoresPdfService {
  final DateFormat _dfDataHora = DateFormat('dd/MM/yyyy HH:mm');
  final NumberFormat _numero = NumberFormat.decimalPattern('pt_BR');

  Future<File> gerarPdfMoradores({
    required List<UsersModel> moradores,
    required String tituloRelatorio,
    required String? nomeCondominio,
    String? filtroBloco,
    required String filtroStatus,
    String? filtroBusca,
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

    final dataEmissao = DateTime.now();

    final ativos = moradores.where((m) => m.ativo).toList();
    final inativos = moradores.where((m) => !m.ativo).toList();

    final blocos =
        moradores
            .map((m) => (m.bloco ?? '').trim())
            .where((b) => b.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 28),
        header: (context) => _buildHeader(
          tituloRelatorio: tituloRelatorio,
          nomeCondominio: nomeCondominio,
          dataEmissao: dataEmissao,
          boldFont: boldFont,
        ),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          pw.SizedBox(height: 12),
          _buildResumo(
            total: moradores.length,
            ativos: ativos.length,
            inativos: inativos.length,
            totalBlocos: blocos.length,
            boldFont: boldFont,
          ),
          pw.SizedBox(height: 16),
          _buildFiltrosAplicados(
            filtroBloco: filtroBloco,
            filtroStatus: filtroStatus,
            filtroBusca: filtroBusca,
            boldFont: boldFont,
          ),
          pw.SizedBox(height: 18),
          ..._buildBlocos(moradores, boldFont),
        ],
      ),
    );

    final Uint8List bytes = await pdf.save();
    final dir = await getTemporaryDirectory();

    final file = File(
      '${dir.path}/moradores_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await file.writeAsBytes(bytes, flush: true);

    return file;
  }

  List<pw.Widget> _buildBlocos(List<UsersModel> moradores, pw.Font boldFont) {
    final blocos =
        moradores
            .map(
              (m) => (m.bloco ?? '').trim().isEmpty
                  ? 'Sem bloco'
                  : m.bloco!.trim(),
            )
            .toSet()
            .toList()
          ..sort((a, b) {
            if (a == 'Sem bloco') return 1;
            if (b == 'Sem bloco') return -1;
            return a.compareTo(b);
          });

    final widgets = <pw.Widget>[];

    for (final bloco in blocos) {
      final doBloco =
          moradores.where((m) {
            final b = (m.bloco ?? '').trim();
            if (bloco == 'Sem bloco') return b.isEmpty;
            return b == bloco;
          }).toList()..sort((a, b) {
            final apA = (a.apartamento ?? '').trim();
            final apB = (b.apartamento ?? '').trim();
            final cmpAp = apA.compareTo(apB);
            if (cmpAp != 0) return cmpAp;
            return a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
          });

      final ativos = doBloco.where((m) => m.ativo).toList();
      final inativos = doBloco.where((m) => !m.ativo).toList();

      widgets.add(
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: pw.BoxDecoration(
            color: PdfColors.deepPurple50,
            borderRadius: pw.BorderRadius.circular(8),
            border: pw.Border.all(color: PdfColors.deepPurple100),
          ),
          child: pw.Text(
            bloco == 'Sem bloco' ? 'Sem bloco' : 'Bloco $bloco',
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.deepPurple,
            ),
          ),
        ),
      );

      widgets.add(pw.SizedBox(height: 8));

      widgets.add(
        _buildSecaoMoradores(
          titulo: 'Ativos',
          moradores: ativos,
          boldFont: boldFont,
        ),
      );

      widgets.add(pw.SizedBox(height: 12));

      widgets.add(
        _buildSecaoMoradores(
          titulo: 'Inativos',
          moradores: inativos,
          boldFont: boldFont,
        ),
      );

      widgets.add(pw.SizedBox(height: 18));
    }

    return widgets;
  }

  pw.Widget _buildSecaoMoradores({
    required String titulo,
    required List<UsersModel> moradores,
    required pw.Font boldFont,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          titulo,
          style: pw.TextStyle(
            font: boldFont,
            fontSize: 10.5,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 6),
        _buildTabelaMoradores(moradores, boldFont: boldFont),
      ],
    );
  }

  pw.Widget _buildTabelaMoradores(
    List<UsersModel> moradores, {
    required pw.Font boldFont,
  }) {
    if (moradores.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(8),
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Text(
          'Nenhum morador nesta seção.',
          style: pw.TextStyle(fontSize: 10),
        ),
      );
    }

    final data = moradores.map((m) {
      return [
        m.nome,
        (m.apartamento ?? '').trim().isEmpty ? '-' : m.apartamento!,
        (m.bloco ?? '').trim().isEmpty ? '-' : m.bloco!,
        (m.telefone ?? '').trim().isEmpty ? '-' : m.telefone!,
        (m.email ?? '').trim().isEmpty ? '-' : m.email!,
        m.ativo ? 'Ativo' : 'Inativo',
      ];
    }).toList();

    return pw.TableHelper.fromTextArray(
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.6),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.deepPurple),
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
        0: const pw.FlexColumnWidth(2.2),
        1: const pw.FlexColumnWidth(1.0),
        2: const pw.FlexColumnWidth(0.9),
        3: const pw.FlexColumnWidth(1.4),
        4: const pw.FlexColumnWidth(2.0),
        5: const pw.FlexColumnWidth(1.0),
      },
      headers: const [
        'Nome',
        'Apartamento',
        'Bloco',
        'Telefone',
        'E-mail',
        'Status',
      ],
      data: data,
      rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
    );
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
              color: PdfColors.deepPurple,
              borderRadius: pw.BorderRadius.circular(10),
            ),
            alignment: pw.Alignment.center,
            child: pw.Text(
              'M',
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
    required int ativos,
    required int inativos,
    required int totalBlocos,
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
                  fontSize: 15,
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
            card('Total de moradores', _numero.format(total)),
            pw.SizedBox(width: 10),
            card('Ativos', _numero.format(ativos)),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Row(
          children: [
            card('Inativos', _numero.format(inativos)),
            pw.SizedBox(width: 10),
            card('Blocos', _numero.format(totalBlocos)),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildFiltrosAplicados({
    String? filtroBloco,
    required String filtroStatus,
    String? filtroBusca,
    required pw.Font boldFont,
  }) {
    String statusLabel;
    switch (filtroStatus) {
      case 'inativos':
        statusLabel = 'Inativos';
        break;
      case 'todos':
        statusLabel = 'Todos';
        break;
      default:
        statusLabel = 'Ativos';
    }

    final blocoLabel = (filtroBloco ?? '').trim().isEmpty
        ? 'Todos'
        : 'Bloco $filtroBloco';

    final buscaLabel = (filtroBusca ?? '').trim().isEmpty
        ? 'Sem busca'
        : filtroBusca!.trim();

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
            'Filtros aplicados',
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Bloco: $blocoLabel'),
          pw.Text('Status: $statusLabel'),
          pw.Text('Busca: $buscaLabel'),
        ],
      ),
    );
  }
}
