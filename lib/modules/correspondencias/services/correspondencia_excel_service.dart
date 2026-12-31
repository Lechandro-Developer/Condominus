import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../models/correspondencia_model.dart';

class CorrespondenciaExcelService {
  Future<File> gerarExcelCorrespondencias({
    required List<CorrespondenciaModel> correspondencias,
    String? nomeCondominio,
    String tituloRelatorio = 'Relatório de Correspondências',
  }) async {
    final excel = Excel.createExcel();

    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != 'Correspondencias') {
      try {
        excel.delete(defaultSheet);
      } catch (_) {}
    }

    final Sheet sheet = excel['Correspondencias'];

    try {
      excel.setDefaultSheet('Correspondencias');
    } catch (_) {}

    final dfData = DateFormat('dd/MM/yyyy');
    final dfDataHora = DateFormat('dd/MM/yyyy HH:mm');

    final total = correspondencias.length;
    final pendentes = correspondencias
        .where((c) => (c.status).toLowerCase().trim() == 'pendente')
        .length;
    final entregues = correspondencias
        .where((c) => (c.status).toLowerCase().trim() == 'entregue')
        .length;

    final tituloStyle = CellStyle(
      bold: true,
      fontSize: 16,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
    );

    final infoLabelStyle = CellStyle(
      bold: true,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
    );

    final infoValueStyle = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
    );

    final cabecalhoStyle = CellStyle(
      bold: true,
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
      leftBorder: Border(borderStyle: BorderStyle.Thin),
      rightBorder: Border(borderStyle: BorderStyle.Thin),
      topBorder: Border(borderStyle: BorderStyle.Thin),
      bottomBorder: Border(borderStyle: BorderStyle.Thin),
    );

    final textoStyle = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
      leftBorder: Border(borderStyle: BorderStyle.Thin),
      rightBorder: Border(borderStyle: BorderStyle.Thin),
      topBorder: Border(borderStyle: BorderStyle.Thin),
      bottomBorder: Border(borderStyle: BorderStyle.Thin),
    );

    final destaqueStyle = CellStyle(
      bold: true,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
      leftBorder: Border(borderStyle: BorderStyle.Thin),
      rightBorder: Border(borderStyle: BorderStyle.Thin),
      topBorder: Border(borderStyle: BorderStyle.Thin),
      bottomBorder: Border(borderStyle: BorderStyle.Thin),
    );

    void setText(int col, int row, String value, {CellStyle? style}) {
      final c = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
      );
      c.value = TextCellValue(value);
      if (style != null) c.cellStyle = style;
    }

    void setNumber(int col, int row, double value, {CellStyle? style}) {
      final c = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
      );
      c.value = DoubleCellValue(value);
      if (style != null) c.cellStyle = style;
    }

    sheet.setColumnWidth(0, 24); // Morador
    sheet.setColumnWidth(1, 16); // Bloco
    sheet.setColumnWidth(2, 16); // Apartamento
    sheet.setColumnWidth(3, 18); // Status
    sheet.setColumnWidth(4, 18); // Criada em
    sheet.setColumnWidth(5, 18); // Entregue em
    sheet.setColumnWidth(6, 50); // Descrição

    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(columnIndex: 6, rowIndex: 0),
    );
    setText(0, 0, tituloRelatorio, style: tituloStyle);

    setText(0, 2, 'Condomínio:', style: infoLabelStyle);
    setText(
      1,
      2,
      nomeCondominio?.trim().isNotEmpty == true
          ? nomeCondominio!.trim()
          : 'Não informado',
      style: infoValueStyle,
    );

    setText(0, 3, 'Gerado em:', style: infoLabelStyle);
    setText(1, 3, dfDataHora.format(DateTime.now()), style: infoValueStyle);

    setText(4, 2, 'Qtd. total:', style: infoLabelStyle);
    setNumber(5, 2, total.toDouble(), style: destaqueStyle);

    setText(4, 3, 'Pendentes:', style: infoLabelStyle);
    setNumber(5, 3, pendentes.toDouble(), style: destaqueStyle);

    setText(4, 4, 'Entregues:', style: infoLabelStyle);
    setNumber(5, 4, entregues.toDouble(), style: destaqueStyle);

    final headerRow = 6;
    setText(0, headerRow, 'Morador', style: cabecalhoStyle);
    setText(1, headerRow, 'Bloco', style: cabecalhoStyle);
    setText(2, headerRow, 'Apartamento', style: cabecalhoStyle);
    setText(3, headerRow, 'Status', style: cabecalhoStyle);
    setText(4, headerRow, 'Criada em', style: cabecalhoStyle);
    setText(5, headerRow, 'Entregue em', style: cabecalhoStyle);
    setText(6, headerRow, 'Descrição', style: cabecalhoStyle);

    int row = headerRow + 1;

    for (final c in correspondencias) {
      setText(0, row, c.moradorNome, style: textoStyle);
      setText(
        1,
        row,
        (c.bloco ?? '').trim().isEmpty ? '-' : c.bloco!.trim(),
        style: textoStyle,
      );
      setText(
        2,
        row,
        (c.apartamento ?? '').trim().isEmpty ? '-' : c.apartamento!.trim(),
        style: textoStyle,
      );
      setText(3, row, _textoStatus(c.status), style: textoStyle);
      setText(4, row, dfData.format(c.criadoEm.toDate()), style: textoStyle);
      setText(
        5,
        row,
        c.entregueEm != null ? dfData.format(c.entregueEm!.toDate()) : '-',
        style: textoStyle,
      );
      setText(6, row, c.descricao, style: textoStyle);
      row++;
    }

    setText(4, row, 'Total geral', style: cabecalhoStyle);
    setNumber(5, row, total.toDouble(), style: destaqueStyle);

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/correspondencias_${DateTime.now().millisecondsSinceEpoch}.xlsx',
    );

    final bytes = excel.encode();
    if (bytes == null || bytes.isEmpty) {
      throw Exception('Erro ao gerar Excel.');
    }

    await file.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);

    return file;
  }

  String _textoStatus(String status) {
    return status.toString().trim().toLowerCase() == 'entregue'
        ? 'Entregue'
        : 'Pendente';
  }
}
