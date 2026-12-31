import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/visitante_model.dart';

class VisitantePdfService {
  final DateFormat _dfDataHora = DateFormat('dd/MM/yyyy HH:mm');
  final DateFormat _dfMesAno = DateFormat('MMMM/yyyy', 'pt_BR');

  String _mesAnoLabel(DateTime mesReferencia) {
    final texto = _dfMesAno.format(
      DateTime(mesReferencia.year, mesReferencia.month),
    );
    return texto.isNotEmpty
        ? '${texto[0].toUpperCase()}${texto.substring(1)}'
        : '';
  }

  String _tipoLabel(String tipo) {
    switch (tipo.trim().toLowerCase()) {
      case 'prestador':
        return 'Prestador';
      case 'visitante':
        return 'Visitante';
      default:
        return tipo;
    }
  }

  String _statusLabel(String status) {
    switch (status.trim().toLowerCase()) {
      case 'ativo':
        return 'Ativo';
      case 'usado':
        return 'Usado';
      case 'cancelado':
        return 'Cancelado';
      case 'expirado':
        return 'Expirado';
      default:
        return status;
    }
  }

  int _qtdAtivos(List<VisitanteModel> visitantes) {
    return visitantes
        .where((v) => v.status.trim().toLowerCase() == 'ativo')
        .length;
  }

  int _qtdUsados(List<VisitanteModel> visitantes) {
    return visitantes
        .where((v) => v.status.trim().toLowerCase() == 'usado')
        .length;
  }

  int _qtdExpirados(List<VisitanteModel> visitantes) {
    return visitantes
        .where((v) => v.status.trim().toLowerCase() == 'expirado')
        .length;
  }

  int _qtdCancelados(List<VisitanteModel> visitantes) {
    return visitantes
        .where((v) => v.status.trim().toLowerCase() == 'cancelado')
        .length;
  }

  int _qtdPrestadores(List<VisitanteModel> visitantes) {
    return visitantes
        .where((v) => v.tipo.trim().toLowerCase() == 'prestador')
        .length;
  }

  int _qtdComEntrada(List<VisitanteModel> visitantes) {
    return visitantes.where((v) => v.entradaEm != null).length;
  }

 Future<Map<String, String>> _resolverUnidade(VisitanteModel visitante) async {
    final blocoDoConvite = (visitante.bloco ?? '').trim();
    final apartamentoDoConvite = (visitante.apartamento ?? '').trim();

    // Se os dois já existem no convite, usa direto
    if (blocoDoConvite.isNotEmpty && apartamentoDoConvite.isNotEmpty) {
      return {'bloco': blocoDoConvite, 'apartamento': apartamentoDoConvite};
    }

    final moradorId = visitante.moradorId.trim();
    if (moradorId.isEmpty) {
      return {'bloco': blocoDoConvite, 'apartamento': apartamentoDoConvite};
    }

    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(moradorId)
          .get();

      if (!snap.exists) {
        return {'bloco': blocoDoConvite, 'apartamento': apartamentoDoConvite};
      }

      final data = snap.data() ?? {};

      final blocoUser = (data['bloco'] ?? '').toString().trim();
      final apartamentoUser = (data['apartamento'] ?? '').toString().trim();

      return {
        'bloco': blocoDoConvite.isNotEmpty ? blocoDoConvite : blocoUser,
        'apartamento': apartamentoDoConvite.isNotEmpty
            ? apartamentoDoConvite
            : apartamentoUser,
      };
    } catch (_) {
      return {'bloco': blocoDoConvite, 'apartamento': apartamentoDoConvite};
    }
  }

  Future<File> gerarPdfVisitantes({
    required List<VisitanteModel> visitantes,
    String? nomeCondominio,
    String? tituloRelatorio,
    DateTime? mesReferencia,
  }) async {
    final pdf = pw.Document();

    final lista = [...visitantes]
      ..sort((a, b) => a.validoDe.compareTo(b.validoDe));

    final dataEmissao = DateTime.now();

    final unidades = <String, Map<String, String>>{};
    for (final v in lista) {
      unidades[v.id] = await _resolverUnidade(v);
    }

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.fromLTRB(22, 20, 22, 20),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          _buildHeader(
            tituloRelatorio: tituloRelatorio?.trim().isNotEmpty == true
                ? tituloRelatorio!.trim()
                : 'Relatório de Visitantes',
            nomeCondominio: nomeCondominio,
            dataEmissao: dataEmissao,
            mesReferencia: mesReferencia,
          ),
          pw.SizedBox(height: 12),
          _buildResumo(
            total: lista.length,
            ativos: _qtdAtivos(lista),
            usados: _qtdUsados(lista),
            expirados: _qtdExpirados(lista),
            cancelados: _qtdCancelados(lista),
            prestadores: _qtdPrestadores(lista),
            comEntrada: _qtdComEntrada(lista),
          ),
          pw.SizedBox(height: 14),
          _buildTabelaVisitantes(lista, unidades),
          pw.SizedBox(height: 14),
          _buildObservacoes(mesReferencia: mesReferencia, visitantes: lista),
        ],
      ),
    );

    final Uint8List bytes = await pdf.save();
    final dir = await getTemporaryDirectory();

    final nomeArquivo = mesReferencia == null
        ? 'visitantes.pdf'
        : 'visitantes_${mesReferencia.year}_${mesReferencia.month.toString().padLeft(2, '0')}.pdf';

    final file = File('${dir.path}/$nomeArquivo');
    await file.writeAsBytes(bytes, flush: true);

    return file;
  }

  pw.Widget _buildHeader({
    required String tituloRelatorio,
    required String? nomeCondominio,
    required DateTime dataEmissao,
    required DateTime? mesReferencia,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 10,
            height: 54,
            decoration: pw.BoxDecoration(
              color: PdfColors.deepPurple,
              borderRadius: pw.BorderRadius.circular(6),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  tituloRelatorio,
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Condomínio: ${nomeCondominio?.trim().isNotEmpty == true ? nomeCondominio!.trim() : 'Não informado'}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Mês: ${mesReferencia != null ? _mesAnoLabel(mesReferencia) : 'Todos'}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Gerado em: ${_dfDataHora.format(dataEmissao)}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            ),
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: pw.BoxDecoration(
              color: PdfColors.deepPurple50,
              border: pw.Border.all(color: PdfColors.deepPurple100),
              borderRadius: pw.BorderRadius.circular(20),
            ),
            child: pw.Text(
              'Visitantes',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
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
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 0.6),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Relatório gerado pelo sistema Condôminus',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
          pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildResumo({
    required int total,
    required int ativos,
    required int usados,
    required int expirados,
    required int cancelados,
    required int prestadores,
    required int comEntrada,
  }) {
    pw.Widget card(
      String titulo,
      String valor, {
      PdfColor bg = PdfColors.white,
      PdfColor border = PdfColors.grey300,
      PdfColor valueColor = PdfColors.black,
    }) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: bg,
          border: pw.Border.all(color: border, width: 0.7),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              titulo,
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              valor,
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: valueColor,
              ),
            ),
          ],
        ),
      );
    }

    return pw.Column(
      children: [
        pw.Row(
          children: [
            pw.Expanded(child: card('Total no mês', '$total')),
            pw.SizedBox(width: 8),
            pw.Expanded(child: card('Ativos', '$ativos')),
            pw.SizedBox(width: 8),
            pw.Expanded(child: card('Usados', '$usados')),
            pw.SizedBox(width: 8),
            pw.Expanded(child: card('Com entrada', '$comEntrada')),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Row(
          children: [
            pw.Expanded(child: card('Prestadores', '$prestadores')),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: card(
                'Expirados',
                '$expirados',
                bg: PdfColors.orange50,
                border: PdfColors.orange200,
                valueColor: PdfColors.orange800,
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(
              child: card(
                'Cancelados',
                '$cancelados',
                bg: PdfColors.red50,
                border: PdfColors.red200,
                valueColor: PdfColors.red700,
              ),
            ),
            pw.SizedBox(width: 8),
            pw.Expanded(child: card('Relatório', 'Visitantes')),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildTabelaVisitantes(
    List<VisitanteModel> visitantes,
    Map<String, Map<String, String>> unidades,
  ) {
    if (visitantes.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(16),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          border: pw.Border.all(color: PdfColors.grey300, width: 0.7),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Text(
          'Nenhum visitante neste período.',
          style: const pw.TextStyle(fontSize: 10),
        ),
      );
    }

    return pw.TableHelper.fromTextArray(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.deepPurple),
      headerStyle: pw.TextStyle(
        color: PdfColors.white,
        fontSize: 8.5,
        fontWeight: pw.FontWeight.bold,
      ),
      cellStyle: const pw.TextStyle(fontSize: 8),
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      headerPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 7),
      columnWidths: {
        0: const pw.FlexColumnWidth(2.0),
        1: const pw.FlexColumnWidth(1.0),
        2: const pw.FlexColumnWidth(1.0),
        3: const pw.FlexColumnWidth(1.1),
        4: const pw.FlexColumnWidth(1.7),
        5: const pw.FlexColumnWidth(0.8),
        6: const pw.FlexColumnWidth(0.8),
        7: const pw.FlexColumnWidth(1.5),
      },
      headers: const [
        'Nome',
        'Tipo',
        'Status',
        'Código',
        'Morador',
        'Bloco',
        'Ap.',
        'Entrada',
      ],
      data: visitantes.map((v) {
        final unidade =
            unidades[v.id] ?? const {'bloco': '', 'apartamento': ''};
        final bloco = (unidade['bloco'] ?? '').trim();
        final apartamento = (unidade['apartamento'] ?? '').trim();

        return [
          v.nome,
          _tipoLabel(v.tipo),
          _statusLabel(v.status),
          v.codigo,
          v.moradorNome,
          bloco.isEmpty ? '-' : bloco,
          apartamento.isEmpty ? '-' : apartamento,
          v.entradaEm != null ? _dfDataHora.format(v.entradaEm!) : '-',
        ];
      }).toList(),
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
    );
  }

  pw.Widget _buildObservacoes({
    required DateTime? mesReferencia,
    required List<VisitanteModel> visitantes,
  }) {
    final qtdSemEntrada = visitantes.where((v) => v.entradaEm == null).length;

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: PdfColors.grey300, width: 0.7),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Observações',
            style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Bullet(
            text:
                'Este relatório considera os visitantes do período ${mesReferencia != null ? _mesAnoLabel(mesReferencia) : 'selecionado'}.',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.Bullet(
            text:
                'A coluna "Entrada" mostra o horário validado na portaria, quando houver.',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.Bullet(
            text:
                'Há $qtdSemEntrada visitante(s) sem registro de entrada no período.',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ],
      ),
    );
  }
}
