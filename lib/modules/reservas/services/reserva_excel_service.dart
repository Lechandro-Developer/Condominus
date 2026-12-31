import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../models/reserva_model.dart';

class ReservaExcelService {
  Future<File> gerarExcelReservas({
    required List<ReservaModel> reservas,
    String? nomeCondominio,
    DateTime? mesReferencia,
  }) async {
    final excel = Excel.createExcel();

    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != 'Reservas') {
      try {
        excel.delete(defaultSheet);
      } catch (_) {}
    }

    final Sheet sheet = excel['Reservas'];

    try {
      excel.setDefaultSheet('Reservas');
    } catch (_) {}

    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final mesFmt = DateFormat('MMMM/yyyy', 'pt_BR');
    final dataFmt = DateFormat('dd/MM/yyyy');

    final totalReservas = reservas.length;
    final totalValores = reservas.fold<double>(
      0,
      (soma, r) =>
          soma +
          ((r.valorTotalComMulta ??
                  (r.geraMultaCancelamento == true
                      ? ((r.valorTotal ?? r.valor ?? 0) +
                            (r.valorMultaCancelamento ?? 0))
                      : (r.valorTotal ?? r.valor ?? 0)))
              .toDouble()),
    );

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

    final numeroStyle = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Right,
      verticalAlign: VerticalAlign.Center,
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

    sheet.setColumnWidth(0, 24);
    sheet.setColumnWidth(1, 14);
    sheet.setColumnWidth(2, 24);
    sheet.setColumnWidth(3, 22);
    sheet.setColumnWidth(4, 14);
    sheet.setColumnWidth(5, 14);
    sheet.setColumnWidth(6, 14);
    sheet.setColumnWidth(7, 14);
    sheet.setColumnWidth(8, 14);

    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(columnIndex: 8, rowIndex: 0),
    );
    setText(0, 0, 'Relatório de Reservas', style: tituloStyle);

    setText(0, 2, 'Condomínio:', style: infoLabelStyle);
    setText(
      1,
      2,
      nomeCondominio?.trim().isNotEmpty == true
          ? nomeCondominio!.trim()
          : 'Não informado',
      style: infoValueStyle,
    );

    setText(0, 3, 'Mês:', style: infoLabelStyle);
    setText(
      1,
      3,
      mesReferencia != null
          ? _capitalize(mesFmt.format(mesReferencia))
          : 'Todos',
      style: infoValueStyle,
    );

    setText(0, 4, 'Gerado em:', style: infoLabelStyle);
    setText(
      1,
      4,
      DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now()),
      style: infoValueStyle,
    );

    setText(5, 2, 'Qtd. reservas:', style: infoLabelStyle);
    setNumber(6, 2, totalReservas.toDouble(), style: destaqueStyle);

    setText(5, 3, 'Total geral:', style: infoLabelStyle);
    setText(6, 3, moeda.format(totalValores), style: destaqueStyle);

    final headerRow = 6;
    setText(0, headerRow, 'Recurso', style: cabecalhoStyle);
    setText(1, headerRow, 'Data', style: cabecalhoStyle);
    setText(2, headerRow, 'Morador', style: cabecalhoStyle);
    setText(3, headerRow, 'Unidade', style: cabecalhoStyle);
    setText(4, headerRow, 'Status', style: cabecalhoStyle);
    setText(5, headerRow, 'Base', style: cabecalhoStyle);
    setText(6, headerRow, 'Adicionais', style: cabecalhoStyle);
    setText(7, headerRow, 'Multa', style: cabecalhoStyle);
    setText(8, headerRow, 'Total', style: cabecalhoStyle);

    var row = headerRow + 1;

    for (final r in reservas) {
      final bloco = (r.bloco ?? '').trim();
      final ap = (r.apartamento ?? '').trim();

      final unidade = [
        if (bloco.isNotEmpty) 'Bloco $bloco',
        if (ap.isNotEmpty) 'Ap $ap',
      ].join(' | ');

      final totalBase = (r.valorTotal ?? r.valor ?? 0).toDouble();
      final adicionais = (r.valorAdicionais ?? 0).toDouble();
      final multa = (r.valorMultaCancelamento ?? 0).toDouble();

      final totalFinal =
          (r.valorTotalComMulta ??
                  (r.geraMultaCancelamento == true
                      ? totalBase + multa
                      : totalBase))
              .toDouble();

      setText(0, row, r.recursoNome, style: textoStyle);
      setText(1, row, dataFmt.format(r.data), style: textoStyle);
      setText(2, row, r.moradorNome, style: textoStyle);
      setText(3, row, unidade, style: textoStyle);
      setText(4, row, r.status, style: textoStyle);
      setNumber(5, row, (r.valorBase ?? 0).toDouble(), style: numeroStyle);
      setNumber(6, row, adicionais, style: numeroStyle);
      setNumber(7, row, multa, style: numeroStyle);
      setNumber(8, row, totalFinal, style: numeroStyle);

      row++;
    }

    setText(7, row, 'Total geral', style: cabecalhoStyle);
    setNumber(8, row, totalValores, style: destaqueStyle);

    try {
      excel.setDefaultSheet('Reservas');
    } catch (_) {}

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/reservas_${DateTime.now().millisecondsSinceEpoch}.xlsx',
    );

    final bytes = excel.encode();
    if (bytes == null || bytes.isEmpty) {
      throw Exception('Erro ao gerar Excel.');
    }

    await file.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);

    return file;
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}
