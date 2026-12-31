import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../models/manutencao_model.dart';

class ManutencoesExcelService {
  Future<File> gerarExcelManutencoes({
    required List<ManutencaoModel> manutencoes,
    String? nomeCondominio,
  }) async {
    final excel = Excel.createExcel();

    final defaultSheet = excel.getDefaultSheet();
    final sheet = excel['Manutencoes'];

    if (defaultSheet != null &&
        defaultSheet != 'Manutencoes' &&
        excel.tables.containsKey(defaultSheet)) {
      try {
        excel.delete(defaultSheet);
      } catch (_) {}
    }

    try {
      excel.setDefaultSheet('Manutencoes');
    } catch (_) {}

    final dataFmt = DateFormat('dd/MM/yyyy');

    final total = manutencoes.length;
    final totalAndamento = manutencoes
        .where((m) => m.status.trim().toLowerCase() == 'em andamento')
        .length;
    final totalConcluidas = manutencoes
        .where((m) => m.status.trim().toLowerCase() == 'concluída')
        .length;
    final totalPreventivas = manutencoes.where((m) => m.isPreventiva).length;
    final totalCorretivas = manutencoes.where((m) => !m.isPreventiva).length;

    final tituloStyle = CellStyle(
      bold: true,
      fontSize: 18,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      backgroundColorHex: ExcelColor.fromHexString('#6A5AE0'),
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
    );

    final infoLabelStyle = CellStyle(
      bold: true,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
      backgroundColorHex: ExcelColor.fromHexString('#F3F0FF'),
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
    );

    final infoValueStyle = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
      backgroundColorHex: ExcelColor.fromHexString('#FFFFFF'),
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
    );

    final resumoLabelStyle = CellStyle(
      bold: true,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#5B4BD1'),
      textWrapping: TextWrapping.WrapText,
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
    );

    final resumoValorStyle = CellStyle(
      bold: true,
      fontSize: 12,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      backgroundColorHex: ExcelColor.fromHexString('#F3F0FF'),
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
    );

    final cabecalhoStyle = CellStyle(
      bold: true,
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString('#6A5AE0'),
      textWrapping: TextWrapping.WrapText,
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#D9DCE3'),
      ),
    );

    final textoStyle = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
      backgroundColorHex: ExcelColor.fromHexString('#FFFFFF'),
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
    );

    final textoAltStyle = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
      backgroundColorHex: ExcelColor.fromHexString('#F8F9FC'),
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
    );

    final centralizadoStyle = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
      backgroundColorHex: ExcelColor.fromHexString('#FFFFFF'),
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
    );

    final centralizadoAltStyle = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
      backgroundColorHex: ExcelColor.fromHexString('#F8F9FC'),
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
    );

    final statusAndamentoStyle = CellStyle(
      bold: true,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      backgroundColorHex: ExcelColor.fromHexString('#FFF3E0'),
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
    );

    final statusConcluidaStyle = CellStyle(
      bold: true,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      backgroundColorHex: ExcelColor.fromHexString('#E8F5E9'),
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
    );

    final prioridadeAltaStyle = CellStyle(
      bold: true,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      backgroundColorHex: ExcelColor.fromHexString('#FFEBEE'),
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
    );

    final prioridadeMediaStyle = CellStyle(
      bold: true,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      backgroundColorHex: ExcelColor.fromHexString('#FFF8E1'),
      leftBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      rightBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      topBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
      bottomBorder: Border(
        borderStyle: BorderStyle.Thin,
        borderColorHex: ExcelColor.fromHexString('#E3E6EC'),
      ),
    );

    // larguras
    sheet.setColumnWidth(0, 30); // titulo
    sheet.setColumnWidth(1, 20); // local
    sheet.setColumnWidth(2, 14); // prioridade
    sheet.setColumnWidth(3, 18); // status
    sheet.setColumnWidth(4, 22); // responsavel
    sheet.setColumnWidth(5, 15); // criado
    sheet.setColumnWidth(6, 16); // concluida

    // alturas
    sheet.setRowHeight(0, 28);
    sheet.setRowHeight(5, 22);
    sheet.setRowHeight(6, 24);
    sheet.setRowHeight(9, 24);

    // titulo
    sheet.merge(CellIndex.indexByString('A1'), CellIndex.indexByString('G1'));
    final tituloCell = sheet.cell(CellIndex.indexByString('A1'));
    tituloCell.value = TextCellValue('Relatório de Manutenções');
    tituloCell.cellStyle = tituloStyle;

    // info
    sheet.cell(CellIndex.indexByString('A3')).value = TextCellValue(
      'Condomínio',
    );
    sheet.cell(CellIndex.indexByString('A3')).cellStyle = infoLabelStyle;
    sheet.merge(CellIndex.indexByString('B3'), CellIndex.indexByString('D3'));
    sheet.cell(CellIndex.indexByString('B3')).value = TextCellValue(
      (nomeCondominio ?? '').trim().isEmpty ? '-' : nomeCondominio!.trim(),
    );
    sheet.cell(CellIndex.indexByString('B3')).cellStyle = infoValueStyle;

    sheet.cell(CellIndex.indexByString('E3')).value = TextCellValue(
      'Gerado em',
    );
    sheet.cell(CellIndex.indexByString('E3')).cellStyle = infoLabelStyle;
    sheet.merge(CellIndex.indexByString('F3'), CellIndex.indexByString('G3'));
    sheet.cell(CellIndex.indexByString('F3')).value = TextCellValue(
      dataFmt.format(DateTime.now()),
    );
    sheet.cell(CellIndex.indexByString('F3')).cellStyle = infoValueStyle;

    // resumo
    const resumoLabelRow = 6;

    final resumo = [
      ['Total', total],
      ['Andamento', totalAndamento],
      ['Concluídas', totalConcluidas],
      ['Preventivas', totalPreventivas],
      ['Corretivas', totalCorretivas],
    ];

    final resumoPos = [
      ['A', 'B'],
      ['C', 'D'],
      ['E', 'F'],
      ['A', 'B'],
      ['C', 'D'],
    ];

    for (int i = 0; i < 3; i++) {
      final colLabel = resumoPos[i][0];
      final colValue = resumoPos[i][1];

      sheet.cell(CellIndex.indexByString('$colLabel$resumoLabelRow')).value =
          TextCellValue(resumo[i][0] as String);
      sheet
              .cell(CellIndex.indexByString('$colLabel$resumoLabelRow'))
              .cellStyle =
          resumoLabelStyle;

      sheet.cell(CellIndex.indexByString('$colValue$resumoLabelRow')).value =
          IntCellValue(resumo[i][1] as int);
      sheet
              .cell(CellIndex.indexByString('$colValue$resumoLabelRow'))
              .cellStyle =
          resumoValorStyle;
    }

    sheet.cell(CellIndex.indexByString('A8')).value = TextCellValue(
      'Preventivas',
    );
    sheet.cell(CellIndex.indexByString('A8')).cellStyle = resumoLabelStyle;
    sheet.cell(CellIndex.indexByString('B8')).value = IntCellValue(
      totalPreventivas,
    );
    sheet.cell(CellIndex.indexByString('B8')).cellStyle = resumoValorStyle;

    sheet.cell(CellIndex.indexByString('C8')).value = TextCellValue(
      'Corretivas',
    );
    sheet.cell(CellIndex.indexByString('C8')).cellStyle = resumoLabelStyle;
    sheet.cell(CellIndex.indexByString('D8')).value = IntCellValue(
      totalCorretivas,
    );
    sheet.cell(CellIndex.indexByString('D8')).cellStyle = resumoValorStyle;

    // tabela
    const headerRow = 10;
    final headers = [
      'Título',
      'Local',
      'Prioridade',
      'Status',
      'Responsável',
      'Criado em',
      'Concluída em',
    ];

    for (int col = 0; col < headers.length; col++) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: headerRow - 1),
      );
      cell.value = TextCellValue(headers[col]);
      cell.cellStyle = cabecalhoStyle;
    }

    final emAndamento = [...manutencoes]
      ..removeWhere((m) => m.status == 'Concluída');

    final concluidas = manutencoes
        .where((m) => m.status == 'Concluída')
        .toList();

    int peso(String prioridade) {
      switch (prioridade) {
        case 'Alta':
          return 0;
        case 'Média':
          return 1;
        case 'Baixa':
          return 2;
        default:
          return 3;
      }
    }

    void ordenar(List<ManutencaoModel> lista) {
      lista.sort((a, b) {
        final cmpPrioridade = peso(a.prioridade).compareTo(peso(b.prioridade));
        if (cmpPrioridade != 0) return cmpPrioridade;
        return b.criadoEm.compareTo(a.criadoEm);
      });
    }

    ordenar(emAndamento);
    ordenar(concluidas);

    final listaOrdenada = [...emAndamento, ...concluidas];

    for (int i = 0; i < listaOrdenada.length; i++) {
      final m = listaOrdenada[i];
      final row = headerRow + i;
      sheet.setRowHeight(row - 1, 22);

      final baseTexto = i.isEven ? textoStyle : textoAltStyle;
      final baseCentro = i.isEven ? centralizadoStyle : centralizadoAltStyle;

      final values = [
        m.titulo.trim().isEmpty ? '-' : m.titulo.trim(),
        m.local.trim().isEmpty ? '-' : m.local.trim(),
        m.prioridade.trim().isEmpty ? '-' : m.prioridade.trim(),
        m.status.trim().isEmpty ? '-' : m.status.trim(),
        (m.responsavel ?? '').trim().isEmpty ? '-' : m.responsavel!.trim(),
        dataFmt.format(m.criadoEm),
        m.concluidaEm != null ? dataFmt.format(m.concluidaEm!) : '-',
      ];

      for (int col = 0; col < values.length; col++) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row - 1),
        );
        cell.value = TextCellValue(values[col]);

        if (col == 2) {
          if (m.prioridade == 'Alta') {
            cell.cellStyle = prioridadeAltaStyle;
          } else if (m.prioridade == 'Média') {
            cell.cellStyle = prioridadeMediaStyle;
          } else {
            cell.cellStyle = baseCentro;
          }
        } else if (col == 3) {
          if (m.status == 'Concluída') {
            cell.cellStyle = statusConcluidaStyle;
          } else {
            cell.cellStyle = statusAndamentoStyle;
          }
        } else if (col == 5 || col == 6) {
          cell.cellStyle = baseCentro;
        } else {
          cell.cellStyle = baseTexto;
        }
      }
    }

    final bytes = excel.encode();
    if (bytes == null) {
      throw Exception('Não foi possível gerar o arquivo Excel.');
    }

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/manutencoes_${DateTime.now().millisecondsSinceEpoch}.xlsx',
    );

    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}
