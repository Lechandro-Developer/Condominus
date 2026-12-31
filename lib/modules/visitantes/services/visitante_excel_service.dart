import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../models/visitante_model.dart';

class VisitanteExcelService {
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

  Future<File> gerarExcelVisitantes({
    required List<VisitanteModel> visitantes,
    String? nomeCondominio,
    DateTime? mesReferencia,
    String? tituloRelatorio,
  }) async {
    final excel = Excel.createExcel();

    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != 'Visitantes') {
      try {
        excel.delete(defaultSheet);
      } catch (_) {}
    }

    final Sheet sheet = excel['Visitantes'];

    try {
      excel.setDefaultSheet('Visitantes');
    } catch (_) {}

    final mesFmt = DateFormat('MMMM/yyyy', 'pt_BR');
    final dataHoraFmt = DateFormat('dd/MM/yyyy HH:mm');

    final totalVisitantes = visitantes.length;
    final totalAtivos = visitantes
        .where((v) => v.status.trim().toLowerCase() == 'ativo')
        .length;
    final totalUsados = visitantes
        .where((v) => v.status.trim().toLowerCase() == 'usado')
        .length;
    final totalExpirados = visitantes
        .where((v) => v.status.trim().toLowerCase() == 'expirado')
        .length;
    final totalCancelados = visitantes
        .where((v) => v.status.trim().toLowerCase() == 'cancelado')
        .length;
    final totalComEntrada = visitantes.where((v) => v.entradaEm != null).length;

    final unidades = <String, Map<String, String>>{};
    for (final v in visitantes) {
      unidades[v.id] = await _resolverUnidade(v);
    }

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

    sheet.setColumnWidth(0, 24);
    sheet.setColumnWidth(1, 14);
    sheet.setColumnWidth(2, 14);
    sheet.setColumnWidth(3, 16);
    sheet.setColumnWidth(4, 18);
    sheet.setColumnWidth(5, 14);
    sheet.setColumnWidth(6, 22);
    sheet.setColumnWidth(7, 12);
    sheet.setColumnWidth(8, 14);
    sheet.setColumnWidth(9, 20);
    sheet.setColumnWidth(10, 20);
    sheet.setColumnWidth(11, 20);
    sheet.setColumnWidth(12, 18);

    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(columnIndex: 12, rowIndex: 0),
    );

    setText(
      0,
      0,
      tituloRelatorio?.trim().isNotEmpty == true
          ? tituloRelatorio!.trim()
          : 'Relatório de Visitantes',
      style: tituloStyle,
    );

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

    setText(8, 2, 'Qtd. visitantes:', style: infoLabelStyle);
    setNumber(9, 2, totalVisitantes.toDouble(), style: destaqueStyle);

    setText(8, 3, 'Ativos:', style: infoLabelStyle);
    setNumber(9, 3, totalAtivos.toDouble(), style: destaqueStyle);

    setText(10, 2, 'Usados:', style: infoLabelStyle);
    setNumber(11, 2, totalUsados.toDouble(), style: destaqueStyle);

    setText(10, 3, 'Expirados:', style: infoLabelStyle);
    setNumber(11, 3, totalExpirados.toDouble(), style: destaqueStyle);

    setText(10, 4, 'Cancelados:', style: infoLabelStyle);
    setNumber(11, 4, totalCancelados.toDouble(), style: destaqueStyle);

    setText(8, 4, 'Com entrada:', style: infoLabelStyle);
    setNumber(9, 4, totalComEntrada.toDouble(), style: destaqueStyle);

    final headerRow = 6;
    setText(0, headerRow, 'Nome', style: cabecalhoStyle);
    setText(1, headerRow, 'Tipo', style: cabecalhoStyle);
    setText(2, headerRow, 'Status', style: cabecalhoStyle);
    setText(3, headerRow, 'Código', style: cabecalhoStyle);
    setText(4, headerRow, 'CPF', style: cabecalhoStyle);
    setText(5, headerRow, 'Placa', style: cabecalhoStyle);
    setText(6, headerRow, 'Morador', style: cabecalhoStyle);
    setText(7, headerRow, 'Bloco', style: cabecalhoStyle);
    setText(8, headerRow, 'Apartamento', style: cabecalhoStyle);
    setText(9, headerRow, 'Válido de', style: cabecalhoStyle);
    setText(10, headerRow, 'Válido até', style: cabecalhoStyle);
    setText(11, headerRow, 'Entrada', style: cabecalhoStyle);
    setText(12, headerRow, 'Criado por', style: cabecalhoStyle);

    var row = headerRow + 1;

    for (final v in visitantes) {
      final criadoPor = _criadoPor(v);
      final entrada = v.entradaEm != null
          ? dataHoraFmt.format(v.entradaEm!)
          : '-';
      final unidade = unidades[v.id] ?? const {'bloco': '', 'apartamento': ''};
      final bloco = (unidade['bloco'] ?? '').trim();
      final apartamento = (unidade['apartamento'] ?? '').trim();

      setText(0, row, v.nome, style: textoStyle);
      setText(1, row, _tipoLabel(v.tipo), style: textoStyle);
      setText(2, row, _statusLabel(v.status), style: textoStyle);
      setText(3, row, v.codigo, style: textoStyle);
      setText(4, row, (v.cpf ?? '').trim(), style: textoStyle);
      setText(5, row, v.placa.trim(), style: textoStyle);
      setText(6, row, v.moradorNome, style: textoStyle);
      setText(7, row, bloco, style: textoStyle);
      setText(8, row, apartamento, style: textoStyle);
      setText(9, row, dataHoraFmt.format(v.validoDe), style: textoStyle);
      setText(10, row, dataHoraFmt.format(v.validoAte), style: textoStyle);
      setText(11, row, entrada, style: textoStyle);
      setText(12, row, criadoPor, style: textoStyle);

      row++;
    }

    setText(10, row, 'Total geral', style: cabecalhoStyle);
    setNumber(11, row, totalVisitantes.toDouble(), style: destaqueStyle);

    try {
      excel.setDefaultSheet('Visitantes');
    } catch (_) {}

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/visitantes_${DateTime.now().millisecondsSinceEpoch}.xlsx',
    );

    final bytes = excel.encode();
    if (bytes == null || bytes.isEmpty) {
      throw Exception('Erro ao gerar Excel.');
    }

    await file.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);

    return file;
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

  String _criadoPor(VisitanteModel v) {
    final role = (v.criadoPorRole ?? '').trim().toLowerCase();
    final nome = (v.criadoPorNome ?? '').trim();

    if (role == 'sindico') return 'Síndico';
    if (role == 'porteiro') return 'Porteiro';
    if (role == 'morador') return nome.isEmpty ? 'Morador' : nome;
    return nome.isNotEmpty ? nome : '-';
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}
