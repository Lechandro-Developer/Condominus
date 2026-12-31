import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/enquete_model.dart';

class EnquetePdfService {
  final DateFormat _dfData = DateFormat('dd/MM/yyyy', 'pt_BR');
  final DateFormat _dfDataHora = DateFormat('dd/MM/yyyy HH:mm', 'pt_BR');

  Future<File> gerarPdfEnquetes({
    required List<EnqueteModel> enquetes,
    required String nomeCondominio,
    required String tituloRelatorio,
    DateTime? dataReferencia,
  }) async {
    final pdf = pw.Document();

    final agora = dataReferencia ?? DateTime.now();

    final totalEnquetes = enquetes.length;
    final totalVotos = enquetes.fold<int>(
      0,
      (soma, e) => soma + _totalVotosEnquete(e),
    );

    final totalOpcoes = enquetes.fold<int>(
      0,
      (soma, e) => soma + e.opcoes.length,
    );

    pdf.addPage(
      pw.MultiPage(
        pageTheme: const pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.all(24),
        ),
        build: (context) => [
          _buildHeader(
            tituloRelatorio: tituloRelatorio,
            nomeCondominio: nomeCondominio,
            geradoEm: agora,
          ),
          pw.SizedBox(height: 18),
          _buildResumo(
            totalEnquetes: totalEnquetes,
            totalVotos: totalVotos,
            totalOpcoes: totalOpcoes,
          ),
          pw.SizedBox(height: 18),
          ...enquetes.map(_buildCardEnquete),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final nomeArquivo =
        'relatorio_enquetes_${DateFormat('yyyyMMdd_HHmmss').format(agora)}.pdf';
    final file = File('${dir.path}/$nomeArquivo');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  pw.Widget _buildHeader({
    required String tituloRelatorio,
    required String nomeCondominio,
    required DateTime geradoEm,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(18),
      decoration: pw.BoxDecoration(
        gradient: const pw.LinearGradient(
          colors: [PdfColor.fromInt(0xFF6D28D9), PdfColor.fromInt(0xFF7C3AED)],
        ),
        borderRadius: pw.BorderRadius.circular(18),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            tituloRelatorio,
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            nomeCondominio,
            style: const pw.TextStyle(color: PdfColors.white, fontSize: 11),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            'Gerado em ${_dfDataHora.format(geradoEm)}',
            style: pw.TextStyle(fontSize: 10),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildResumo({
    required int totalEnquetes,
    required int totalVotos,
    required int totalOpcoes,
  }) {
    return pw.Row(
      children: [
        _buildResumoBox('Enquetes', '$totalEnquetes'),
        pw.SizedBox(width: 10),
        _buildResumoBox('Votos', '$totalVotos'),
        pw.SizedBox(width: 10),
        _buildResumoBox('Opções', '$totalOpcoes'),
      ],
    );
  }

  pw.Widget _buildResumoBox(String titulo, String valor) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(14),
        decoration: pw.BoxDecoration(
          color: PdfColor.fromInt(0xFFF5F3FF),
          borderRadius: pw.BorderRadius.circular(14),
          border: pw.Border.all(
            color: PdfColor.fromInt(0xFFE9D5FF),
            width: 0.8,
          ),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              titulo,
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              valor,
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromInt(0xFF5B21B6),
              ),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildCardEnquete(EnqueteModel enquete) {
    final totalVotos = _totalVotosEnquete(enquete);
    final status = _statusEnquete(enquete);

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 16),
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(16),
        border: pw.Border.all(color: PdfColors.grey300, width: 0.7),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      enquete.titulo,
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (enquete.descricao.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 6),
                      pw.Text(
                        enquete.descricao,
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              _buildStatusBadge(status),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildInfoChip('Criada em', _dfData.format(enquete.criadoEm)),
              _buildInfoChip(
                'Expiração',
                enquete.expiracao != null
                    ? _dfData.format(enquete.expiracao!)
                    : 'Sem data',
              ),
              _buildInfoChip('Participantes', '$totalVotos'),
              _buildInfoChip('Opções', '${enquete.opcoes.length}'),
            ],
          ),
          pw.SizedBox(height: 14),
          _buildTabelaOpcoes(enquete, totalVotos),
        ],
      ),
    );
  }

  pw.Widget _buildStatusBadge(String status) {
    final bool aberta = status == 'Aberta';

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: pw.BoxDecoration(
        color: aberta ? PdfColors.green50 : PdfColors.orange50,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(
          color: aberta ? PdfColors.green200 : PdfColors.orange200,
          width: 0.6,
        ),
      ),
      child: pw.Text(
        status,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
          color: aberta ? PdfColors.green800 : PdfColors.orange800,
        ),
      ),
    );
  }

  pw.Widget _buildInfoChip(String titulo, String valor) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(
              text: '$titulo: ',
              style: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey800,
              ),
            ),
            pw.TextSpan(
              text: valor,
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800),
            ),
          ],
        ),
      ),
    );
  }

  pw.Widget _buildTabelaOpcoes(EnqueteModel enquete, int totalVotos) {
    final headers = ['Opção', 'Votos', '%'];

    final rows = enquete.opcoes.map((opcao) {
      final votos = opcao.votos;
      final perc = totalVotos > 0 ? (votos / totalVotos) * 100 : 0.0;

      return [opcao.texto, votos.toString(), '${perc.toStringAsFixed(1)}%'];
    }).toList();

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      headerDecoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFEEE7FF),
      ),
      headerStyle: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        color: PdfColor.fromInt(0xFF5B21B6),
        fontSize: 10,
      ),
      cellStyle: const pw.TextStyle(fontSize: 9, color: PdfColors.black),
      headerHeight: 28,
      cellHeight: 26,
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      cellAlignment: pw.Alignment.centerLeft,
      cellAlignments: {
        0: pw.Alignment.centerLeft,
        1: pw.Alignment.center,
        2: pw.Alignment.center,
      },
      oddRowDecoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFFAFAFA),
      ),
    );
  }

  int _totalVotosEnquete(EnqueteModel enquete) {
    return enquete.opcoes.fold<int>(0, (soma, o) => soma + o.votos);
  }

  String _statusEnquete(EnqueteModel enquete) {
    if (enquete.expiracao == null) return 'Aberta';
    final agora = DateTime.now();
    final fim = DateTime(
      enquete.expiracao!.year,
      enquete.expiracao!.month,
      enquete.expiracao!.day,
      23,
      59,
      59,
    );
    return agora.isAfter(fim) ? 'Encerrada' : 'Aberta';
  }
}
