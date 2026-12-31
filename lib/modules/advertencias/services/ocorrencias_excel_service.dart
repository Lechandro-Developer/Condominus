import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:projeto_condomin/modules/advertencias/models/advertencias_model.dart';

class OcorrenciasExcelService {
  Future<File> gerarExcelOcorrencias({
    required List<OcorrenciasModel> ocorrencias,
    required String nomeCondominio,
    required DateTime mesReferencia,
  }) async {
    final excel = Excel.createExcel();

    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != 'Advertencias') {
      try {
        excel.delete(defaultSheet);
      } catch (_) {}
    }

    final Sheet sheet = excel['Advertencias'];

    try {
      excel.setDefaultSheet('Advertencias');
    } catch (_) {}

    final moeda = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    final mesFmt = DateFormat('MMMM/yyyy', 'pt_BR');
    final dataHoraFmt = DateFormat('dd/MM/yyyy HH:mm', 'pt_BR');

    final totalAdvertencias = ocorrencias.length;
    final totalValores = ocorrencias.fold<double>(
      0,
      (soma, item) => soma + ((item.valor ?? 0).toDouble()),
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

    // Largura das colunas
    sheet.setColumnWidth(0, 24); // Morador
    sheet.setColumnWidth(1, 12); // Bloco
    sheet.setColumnWidth(2, 14); // Apartamento
    sheet.setColumnWidth(3, 22); // Tipo
    sheet.setColumnWidth(4, 14); // Valor
    sheet.setColumnWidth(5, 42); // Descrição
    sheet.setColumnWidth(6, 16); // Status
    sheet.setColumnWidth(7, 20); // Criado em

    // Título
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(columnIndex: 7, rowIndex: 0),
    );
    setText(0, 0, 'Relatório de Advertências', style: tituloStyle);

    // Informações superiores
    setText(0, 2, 'Condomínio:', style: infoLabelStyle);
    setText(
      1,
      2,
      nomeCondominio.trim().isNotEmpty
          ? nomeCondominio.trim()
          : 'Não informado',
      style: infoValueStyle,
    );

    setText(0, 3, 'Mês:', style: infoLabelStyle);
    setText(
      1,
      3,
      _capitalize(mesFmt.format(mesReferencia)),
      style: infoValueStyle,
    );

    setText(0, 4, 'Gerado em:', style: infoLabelStyle);
    setText(1, 4, dataHoraFmt.format(DateTime.now()), style: infoValueStyle);

    // Resumo à direita
    setText(5, 2, 'Qtd. advertências:', style: infoLabelStyle);
    setNumber(6, 2, totalAdvertencias.toDouble(), style: destaqueStyle);

    setText(5, 3, 'Total em valores:', style: infoLabelStyle);
    setText(6, 3, moeda.format(totalValores), style: destaqueStyle);

    // Cabeçalho da tabela
    final headerRow = 6;
    setText(0, headerRow, 'Morador', style: cabecalhoStyle);
    setText(1, headerRow, 'Bloco', style: cabecalhoStyle);
    setText(2, headerRow, 'Apartamento', style: cabecalhoStyle);
    setText(3, headerRow, 'Tipo', style: cabecalhoStyle);
    setText(4, headerRow, 'Valor', style: cabecalhoStyle);
    setText(5, headerRow, 'Descrição', style: cabecalhoStyle);
    setText(6, headerRow, 'Status', style: cabecalhoStyle);
    setText(7, headerRow, 'Criado em', style: cabecalhoStyle);

    var row = headerRow + 1;

    for (final item in ocorrencias) {
      final bloco = (item.bloco ?? '').trim();
      final apartamento = item.apartamento.trim();
      final tipo = item.tipo.trim();
      final descricao = item.descricao.trim();
      final status = (item.status ?? '').trim();
      final valor = (item.valor ?? 0).toDouble();

      setText(
        0,
        row,
        item.moradorNome.trim().isEmpty ? '-' : item.moradorNome.trim(),
        style: textoStyle,
      );

      setText(1, row, bloco.isEmpty ? '-' : bloco, style: textoStyle);

      setText(
        2,
        row,
        apartamento.isEmpty ? '-' : apartamento,
        style: textoStyle,
      );

      setText(3, row, tipo.isEmpty ? 'Sem tipo' : tipo, style: textoStyle);

      setNumber(4, row, valor, style: numeroStyle);

      setText(
        5,
        row,
        descricao.isEmpty ? 'Sem descrição' : descricao,
        style: textoStyle,
      );

      setText(6, row, status.isEmpty ? '-' : status, style: textoStyle);

      setText(7, row, dataHoraFmt.format(item.criadoEm), style: textoStyle);

      row++;
    }

    // Rodapé total
    setText(6, row, 'Total geral', style: cabecalhoStyle);
    setNumber(7, row, totalValores, style: destaqueStyle);

    try {
      excel.setDefaultSheet('Advertencias');
    } catch (_) {}

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/advertencias_${DateTime.now().millisecondsSinceEpoch}.xlsx',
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
