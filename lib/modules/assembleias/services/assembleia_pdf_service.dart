import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:projeto_condomin/modules/assembleias/models/assembleias_model.dart';

class AssembleiaPdfService {
  final _dfData = DateFormat('dd/MM/yyyy');
  final _dfHora = DateFormat('HH:mm');

  String _formatarDataHora(DateTime data) {
    return '${_dfData.format(data)} as ${_dfHora.format(data)}';
  }

  Future<File> gerarPdfAssembleia({
    required AssembleiaModel assembleia,
    required String nomeCondominio,
  }) async {
    final pdf = pw.Document();

    final titulo = assembleia.titulo.trim().isEmpty
        ? 'Assembleia'
        : assembleia.titulo.trim();

    final tipo = _formatTipo(assembleia.tipo);
    final status = _formatStatus(assembleia.status);

    final inicio = assembleia.iniciadaEm != null
        ? _formatarDataHora(assembleia.iniciadaEm!)
        : '-';

    final fim = assembleia.encerradaEm != null
        ? _formatarDataHora(assembleia.encerradaEm!)
        : '-';

    final dataAssembleia = _formatarDataHora(assembleia.dataAssembleia);

    final local = assembleia.local.trim().isEmpty
        ? 'Nao informado'
        : assembleia.local.trim();

    final descricao = assembleia.descricao.trim().isEmpty
        ? 'Sem descricao.'
        : assembleia.descricao.trim();

    final resumoAta = assembleia.resumoAta.trim().isEmpty
        ? 'Sem conteudo registrado.'
        : assembleia.resumoAta.trim();

    final statusColor = _statusPdfColor(assembleia.status);

    pdf.addPage(
      pw.MultiPage(
        pageTheme: const pw.PageTheme(
          margin: pw.EdgeInsets.fromLTRB(24, 24, 24, 30),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 12),
          child: pw.Text(
            'Pagina ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9),
          ),
        ),
        build: (context) => [
          _buildHeader(
            titulo: titulo,
            nomeCondominio: nomeCondominio,
            tipo: tipo,
            status: status,
            statusColor: statusColor,
          ),
          pw.SizedBox(height: 18),
          _sectionTitle('Resumo da assembleia'),
          pw.SizedBox(height: 10),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _infoCard(
                  titulo: 'Data da assembleia',
                  valor: dataAssembleia,
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: _infoCard(titulo: 'Local', valor: local),
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _infoCard(titulo: 'Inicio', valor: inicio),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: _infoCard(titulo: 'Final', valor: fim),
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: _infoCard(
                  titulo: 'Presentes',
                  valor: '${assembleia.presencas.length}',
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          _sectionCard(
            titulo: 'Descricao',
            child: pw.Text(descricao, style: _bodyStyle()),
          ),
          pw.SizedBox(height: 14),
          _sectionCard(
            titulo: 'Ata / O que foi falado',
            child: pw.Text(resumoAta, style: _bodyStyle()),
          ),
          pw.SizedBox(height: 18),
          _sectionTitle('Lista de presenca'),
          pw.SizedBox(height: 10),
          if (assembleia.presencas.isEmpty)
            _emptyPresenceCard()
          else
            _presencaTable(assembleia),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/ata_assembleia_${assembleia.id}.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  pw.Widget _buildHeader({
    required String titulo,
    required String nomeCondominio,
    required String tipo,
    required String status,
    required PdfColor statusColor,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(18),
      decoration: pw.BoxDecoration(
        gradient: const pw.LinearGradient(
          colors: [PdfColor.fromInt(0xFF6A5AE0), PdfColor.fromInt(0xFFA452BA)],
        ),
        borderRadius: pw.BorderRadius.circular(18),
      ),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  titulo,
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  nomeCondominio.isEmpty ? 'Condominio' : nomeCondominio,
                  style: pw.TextStyle(fontSize: 10.5, color: PdfColors.white),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  tipo,
                  style: pw.TextStyle(fontSize: 10.5, color: PdfColors.white),
                ),
              ],
            ),
          ),
          _statusBadge(status, statusColor),
        ],
      ),
    );
  }

  pw.Widget _statusBadge(String text, PdfColor color) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(999),
      ),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  pw.Widget _sectionTitle(String text) {
    return pw.Text(
      text,
      style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
    );
  }

  pw.Widget _infoCard({required String titulo, required String valor}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey50,
        border: pw.Border.all(color: PdfColors.grey300, width: 0.7),
        borderRadius: pw.BorderRadius.circular(14),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            titulo,
            style: pw.TextStyle(
              fontSize: 9.5,
              color: PdfColors.grey700,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            valor,
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  pw.Widget _sectionCard({required String titulo, required pw.Widget child}) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
        borderRadius: pw.BorderRadius.circular(14),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            titulo,
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  pw.Widget _emptyPresenceCard() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey50,
        borderRadius: pw.BorderRadius.circular(14),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Text('Nenhuma presenca confirmada.', style: _bodyStyle()),
    );
  }

  pw.Widget _presencaTable(AssembleiaModel assembleia) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.7),
      columnWidths: {
        0: const pw.FlexColumnWidth(3.2),
        1: const pw.FlexColumnWidth(1.2),
        2: const pw.FlexColumnWidth(1.3),
        3: const pw.FlexColumnWidth(1.6),
      },
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            color: PdfColor.fromInt(0xFFEDE7F6),
          ),
          children: [
            _cellHeader('Nome'),
            _cellHeader('Bloco'),
            _cellHeader('Apto'),
            _cellHeader('Origem'),
          ],
        ),
        ...assembleia.presencas.asMap().entries.map((entry) {
          final i = entry.key;
          final p = entry.value;
          final bg = i.isEven ? PdfColors.white : PdfColors.grey50;

          return pw.TableRow(
            decoration: pw.BoxDecoration(color: bg),
            children: [
              _cell(p.nome),
              _cell(p.bloco.isEmpty ? '-' : p.bloco),
              _cell(p.apartamento.isEmpty ? '-' : p.apartamento),
              _cell(p.confirmadoPor == 'sindico' ? 'Sindico' : 'App'),
            ],
          );
        }),
      ],
    );
  }

  pw.Widget _cellHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
    );
  }

  pw.Widget _cell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text),
    );
  }

  pw.TextStyle _bodyStyle() {
    return const pw.TextStyle(fontSize: 11, lineSpacing: 3);
  }

  PdfColor _statusPdfColor(String status) {
    switch (status) {
      case 'agendada':
        return const PdfColor.fromInt(0xFF6A5AE0);
      case 'andamento':
        return const PdfColor.fromInt(0xFFEF6C00);
      case 'encerrada':
        return const PdfColor.fromInt(0xFF2E7D32);
      case 'cancelada':
        return const PdfColor.fromInt(0xFFC62828);
      default:
        return PdfColors.grey;
    }
  }

  String _formatTipo(String tipo) {
    switch (tipo) {
      case 'ordinaria':
        return 'Assembleia Ordinaria';
      case 'extraordinaria':
        return 'Assembleia Extraordinaria';
      default:
        return 'Assembleia';
    }
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'agendada':
        return 'Agendada';
      case 'andamento':
        return 'Em andamento';
      case 'encerrada':
        return 'Encerrada';
      case 'cancelada':
        return 'Cancelada';
      default:
        return 'Indefinido';
    }
  }
}
