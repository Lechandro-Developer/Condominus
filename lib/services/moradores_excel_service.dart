import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:projeto_condomin/models/users_model.dart';

class MoradoresExcelService {
  Future<File> gerarExcelMoradores({
    required List<UsersModel> moradores,
    required String nomeCondominio,
  }) async {
    final excel = Excel.createExcel();

    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != 'Moradores') {
      try {
        excel.delete(defaultSheet);
      } catch (_) {}
    }

    final Sheet sheet = excel['Moradores'];

    try {
      excel.setDefaultSheet('Moradores');
    } catch (_) {}

    final dataFmt = DateFormat('dd/MM/yyyy HH:mm', 'pt_BR');

    final totalMoradores = moradores.length;
    final totalAtivos = moradores.where((m) => m.ativo == true).length;
    final totalInativos = totalMoradores - totalAtivos;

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

    final destaqueStyle = CellStyle(
      bold: true,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      leftBorder: Border(borderStyle: BorderStyle.Thin),
      rightBorder: Border(borderStyle: BorderStyle.Thin),
      topBorder: Border(borderStyle: BorderStyle.Thin),
      bottomBorder: Border(borderStyle: BorderStyle.Thin),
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

    final centroStyle = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      textWrapping: TextWrapping.WrapText,
      leftBorder: Border(borderStyle: BorderStyle.Thin),
      rightBorder: Border(borderStyle: BorderStyle.Thin),
      topBorder: Border(borderStyle: BorderStyle.Thin),
      bottomBorder: Border(borderStyle: BorderStyle.Thin),
    );

    final rodapeStyle = CellStyle(
      italic: true,
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Left,
      verticalAlign: VerticalAlign.Center,
    );

    void setText(int col, int row, String value, {CellStyle? style}) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
      );
      cell.value = TextCellValue(value);
      if (style != null) {
        cell.cellStyle = style;
      }
    }

    String safeText(dynamic value, {String fallback = '-'}) {
      final text = (value ?? '').toString().trim();
      return text.isEmpty ? fallback : text;
    }

    String formatarTelefone(dynamic value) {
      final digits = (value ?? '').toString().replaceAll(RegExp(r'\D'), '');

      if (digits.isEmpty) return '-';

      if (digits.length == 11) {
        return '(${digits.substring(0, 2)}) '
            '${digits.substring(2, 7)}-${digits.substring(7)}';
      }

      if (digits.length == 10) {
        return '(${digits.substring(0, 2)}) '
            '${digits.substring(2, 6)}-${digits.substring(6)}';
      }

      return value.toString().trim().isEmpty ? '-' : value.toString().trim();
    }

    sheet.setColumnWidth(0, 30); // Nome
    sheet.setColumnWidth(1, 12); // Bloco
    sheet.setColumnWidth(2, 16); // Apartamento
    sheet.setColumnWidth(3, 20); // Telefone
    sheet.setColumnWidth(4, 34); // Email
    sheet.setColumnWidth(5, 14); // Status

    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: 0),
    );
    setText(0, 0, 'Relatório de Moradores', style: tituloStyle);

    setText(0, 2, 'Condomínio:', style: infoLabelStyle);
    setText(
      1,
      2,
      safeText(nomeCondominio, fallback: 'Não informado'),
      style: infoValueStyle,
    );

    setText(0, 3, 'Gerado em:', style: infoLabelStyle);
    setText(1, 3, dataFmt.format(DateTime.now()), style: infoValueStyle);

    setText(4, 2, 'Total', style: infoLabelStyle);
    setText(5, 2, totalMoradores.toString(), style: destaqueStyle);

    setText(4, 3, 'Ativos', style: infoLabelStyle);
    setText(5, 3, totalAtivos.toString(), style: destaqueStyle);

    setText(4, 4, 'Inativos', style: infoLabelStyle);
    setText(5, 4, totalInativos.toString(), style: destaqueStyle);

    final headerRow = 6;
    setText(0, headerRow, 'Nome', style: cabecalhoStyle);
    setText(1, headerRow, 'Bloco', style: cabecalhoStyle);
    setText(2, headerRow, 'Apartamento', style: cabecalhoStyle);
    setText(3, headerRow, 'Telefone', style: cabecalhoStyle);
    setText(4, headerRow, 'Email', style: cabecalhoStyle);
    setText(5, headerRow, 'Status', style: cabecalhoStyle);

    var row = headerRow + 1;

    for (final morador in moradores) {
      final nome = safeText(morador.nome);
      final bloco = safeText(morador.bloco);
      final apartamento = safeText(morador.apartamento);
      final telefone = formatarTelefone(morador.telefone);
      final email = safeText(morador.email);
      final status = morador.ativo == true ? 'Ativo' : 'Inativo';

      setText(0, row, nome, style: textoStyle);
      setText(1, row, bloco, style: centroStyle);
      setText(2, row, apartamento, style: centroStyle);
      setText(3, row, telefone, style: centroStyle);
      setText(4, row, email, style: textoStyle);
      setText(5, row, status, style: centroStyle);

      row++;
    }

    final rodapeRow = row + 1;
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rodapeRow),
      CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: rodapeRow),
    );
    setText(
      0,
      rodapeRow,
      'Relatório gerado por Condôminus',
      style: rodapeStyle,
    );

    final bytes = excel.encode();
    if (bytes == null || bytes.isEmpty) {
      throw Exception('Erro ao gerar Excel.');
    }

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/moradores_${DateTime.now().millisecondsSinceEpoch}.xlsx',
    );

    await file.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);

    return file;
  }
}
