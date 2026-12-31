import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../models/enquete_model.dart';

class EnqueteExcelService {
  final DateFormat _dfData = DateFormat('dd/MM/yyyy', 'pt_BR');
  final DateFormat _dfDataHora = DateFormat('dd/MM/yyyy HH:mm', 'pt_BR');

  Future<File> gerarExcelEnquetes({
    required List<EnqueteModel> enquetes,
    required String nomeCondominio,
    required String tituloRelatorio,
    DateTime? dataReferencia,
  }) async {
    final excel = Excel.createExcel();
    final agora = dataReferencia ?? DateTime.now();

    final detalhes = excel['Detalhes'];
    final resumo = excel['Relatório de Enquetes'];

    if (excel.tables.keys.contains('Sheet1')) {
      excel.delete('Sheet1');
    }

    _montarResumo(
      sheet: resumo,
      enquetes: enquetes,
      nomeCondominio: nomeCondominio,
      tituloRelatorio: tituloRelatorio,
      agora: agora,
    );

    _montarDetalhes(sheet: detalhes, enquetes: enquetes);

    final dir = await getTemporaryDirectory();
    final nomeArquivo =
        'relatorio_enquetes_${DateFormat('yyyyMMdd_HHmmss').format(agora)}.xlsx';
    final file = File('${dir.path}/$nomeArquivo');

    final bytes = excel.encode();
    if (bytes == null) {
      throw Exception('Não foi possível gerar o Excel.');
    }

    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  void _montarResumo({
    required Sheet sheet,
    required List<EnqueteModel> enquetes,
    required String nomeCondominio,
    required String tituloRelatorio,
    required DateTime agora,
  }) {
    final totalEnquetes = enquetes.length;
    final abertas = enquetes.where(_isAberta).length;
    final fechadas = totalEnquetes - abertas;
    final totalVotos = enquetes.fold<int>(
      0,
      (soma, e) => soma + _totalVotosEnquete(e),
    );

    sheet.appendRow([TextCellValue(tituloRelatorio)]);
    sheet.appendRow([TextCellValue('Condomínio: $nomeCondominio')]);
    sheet.appendRow([TextCellValue('Gerado em: ${_dfDataHora.format(agora)}')]);
    sheet.appendRow([]);

    sheet.appendRow([TextCellValue('Resumo'), TextCellValue('Valor')]);

    sheet.appendRow([
      TextCellValue('Total de enquetes'),
      IntCellValue(totalEnquetes),
    ]);
    sheet.appendRow([TextCellValue('Abertas'), IntCellValue(abertas)]);
    sheet.appendRow([TextCellValue('Fechadas'), IntCellValue(fechadas)]);
    sheet.appendRow([
      TextCellValue('Total de votos'),
      IntCellValue(totalVotos),
    ]);

    sheet.appendRow([]);
    sheet.appendRow([
      TextCellValue('Título'),
      TextCellValue('Status'),
      TextCellValue('Votos'),
      TextCellValue('Opções'),
      TextCellValue('Criada em'),
      TextCellValue('Resultado'),
    ]);

    for (final enquete in enquetes) {
      final total = _totalVotosEnquete(enquete);

      sheet.appendRow([
        TextCellValue(_limitarTexto(enquete.titulo, 28)),
        TextCellValue(_statusEnquete(enquete)),
        IntCellValue(total),
        IntCellValue(enquete.opcoes.length),
        TextCellValue(_dfData.format(enquete.criadoEm)),
        TextCellValue(_resumoResultadoCurto(enquete)),
      ]);
    }

    _estilizarResumo(sheet, enquetes.length);
  }

  void _montarDetalhes({
    required Sheet sheet,
    required List<EnqueteModel> enquetes,
  }) {
    sheet.appendRow([
      TextCellValue('Título'),
      TextCellValue('Descrição'),
      TextCellValue('Status'),
      TextCellValue('Criada em'),
      TextCellValue('Expiração'),
      TextCellValue('Opções / votos'),
    ]);

    for (final enquete in enquetes) {
      sheet.appendRow([
        TextCellValue(enquete.titulo),
        TextCellValue(enquete.descricao),
        TextCellValue(_statusEnquete(enquete)),
        TextCellValue(_dfData.format(enquete.criadoEm)),
        TextCellValue(
          enquete.expiracao != null ? _dfData.format(enquete.expiracao!) : '-',
        ),
        TextCellValue(_resumoOpcoesCompleto(enquete)),
      ]);
    }

    _estilizarDetalhes(sheet, enquetes.length);
  }

  void _estilizarResumo(Sheet sheet, int quantidadeEnquetes) {
    sheet.setColumnWidth(0, 28);
    sheet.setColumnWidth(1, 14);
    sheet.setColumnWidth(2, 10);
    sheet.setColumnWidth(3, 10);
    sheet.setColumnWidth(4, 14);
    sheet.setColumnWidth(5, 34);

    sheet.cell(CellIndex.indexByString('A1')).cellStyle = CellStyle(
      bold: true,
      fontSize: 16,
    );

    sheet.cell(CellIndex.indexByString('A2')).cellStyle = CellStyle(
      bold: true,
      fontSize: 11,
    );

    sheet.cell(CellIndex.indexByString('A3')).cellStyle = CellStyle(
      fontSize: 10,
    );

    // Cabeçalho do resumo
    for (final ref in ['A5', 'B5']) {
      sheet.cell(CellIndex.indexByString(ref)).cellStyle = CellStyle(
        bold: true,
        fontColorHex: ExcelColor.white,
        backgroundColorHex: ExcelColor.fromHexString('#7C3AED'),
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
    }

    // Linhas do resumo
    for (int row = 6; row <= 9; row++) {
      for (final col in ['A', 'B']) {
        sheet.cell(CellIndex.indexByString('$col$row')).cellStyle = CellStyle(
          verticalAlign: VerticalAlign.Center,
        );
      }
    }

    // Cabeçalho da tabela principal
    for (final col in ['A', 'B', 'C', 'D', 'E', 'F']) {
      sheet.cell(CellIndex.indexByString('${col}11')).cellStyle = CellStyle(
        bold: true,
        fontColorHex: ExcelColor.white,
        backgroundColorHex: ExcelColor.fromHexString('#7C3AED'),
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
    }

    // Dados da tabela principal começam na linha 12
    final inicioDados = 12;
    final fimDados = inicioDados + quantidadeEnquetes - 1;

    for (int row = inicioDados; row <= fimDados; row++) {
      for (int col = 0; col <= 5; col++) {
        final isPar = row.isEven;

        sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row - 1),
            )
            .cellStyle = CellStyle(
          backgroundColorHex: isPar
              ? ExcelColor.fromHexString('#F8F5FF')
              : ExcelColor.fromHexString('#FFFFFF'),
          verticalAlign: VerticalAlign.Center,
          textWrapping: col == 5 ? TextWrapping.WrapText : TextWrapping.Clip,
        );
      }
    }
  }

  void _estilizarDetalhes(Sheet sheet, int quantidadeEnquetes) {
    sheet.setColumnWidth(0, 26);
    sheet.setColumnWidth(1, 38);
    sheet.setColumnWidth(2, 12);
    sheet.setColumnWidth(3, 14);
    sheet.setColumnWidth(4, 14);
    sheet.setColumnWidth(5, 55);

    // Cabeçalho da aba detalhes = linha 1
    for (final col in ['A', 'B', 'C', 'D', 'E', 'F']) {
      sheet.cell(CellIndex.indexByString('${col}1')).cellStyle = CellStyle(
        bold: true,
        fontColorHex: ExcelColor.white,
        backgroundColorHex: ExcelColor.fromHexString('#7C3AED'),
        horizontalAlign: HorizontalAlign.Center,
        verticalAlign: VerticalAlign.Center,
      );
    }

    // Dados começam na linha 2
    for (int row = 2; row <= quantidadeEnquetes + 1; row++) {
      for (int col = 0; col <= 5; col++) {
        final isPar = row.isEven;

        sheet
            .cell(
              CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row - 1),
            )
            .cellStyle = CellStyle(
          backgroundColorHex: isPar
              ? ExcelColor.fromHexString('#F8F5FF')
              : ExcelColor.fromHexString('#FFFFFF'),
          verticalAlign: VerticalAlign.Top,
          textWrapping: (col == 1 || col == 5)
              ? TextWrapping.WrapText
              : TextWrapping.Clip,
        );
      }
    }
  }

  int _totalVotosEnquete(EnqueteModel enquete) {
    return enquete.opcoes.fold<int>(0, (soma, o) => soma + o.votos);
  }

  bool _isAberta(EnqueteModel enquete) {
    if (enquete.expiracao == null) return true;

    final agora = DateTime.now();
    final fim = DateTime(
      enquete.expiracao!.year,
      enquete.expiracao!.month,
      enquete.expiracao!.day,
      23,
      59,
      59,
    );

    return !agora.isAfter(fim);
  }

  String _statusEnquete(EnqueteModel enquete) {
    return _isAberta(enquete) ? 'Aberta' : 'Fechada';
  }

  String _resumoResultadoCurto(EnqueteModel enquete) {
    if (enquete.opcoes.isEmpty) return '-';

    final opcoesOrdenadas = [...enquete.opcoes]
      ..sort((a, b) => b.votos.compareTo(a.votos));

    final top = opcoesOrdenadas.first;
    final total = _totalVotosEnquete(enquete);

    if (total == 0) {
      return 'Sem votos';
    }

    final perc = (top.votos / total) * 100;
    return '${_limitarTexto(top.texto, 18)} • ${top.votos} voto(s) • ${perc.toStringAsFixed(1)}%';
  }

  String _resumoOpcoesCompleto(EnqueteModel enquete) {
    if (enquete.opcoes.isEmpty) return '-';

    final total = _totalVotosEnquete(enquete);

    return enquete.opcoes
        .map((opcao) {
          final perc = total > 0 ? (opcao.votos / total) * 100 : 0.0;
          return '${opcao.texto}: ${opcao.votos} voto(s) (${perc.toStringAsFixed(1)}%)';
        })
        .join('\n');
  }

  String _limitarTexto(String texto, int max) {
    final limpo = texto.replaceAll('\n', ' ').trim();
    if (limpo.length <= max) return limpo;
    return '${limpo.substring(0, max)}...';
  }
}
