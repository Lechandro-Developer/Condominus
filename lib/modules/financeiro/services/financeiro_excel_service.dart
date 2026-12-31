import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:projeto_condomin/modules/financeiro/models/financeiro_model.dart';

class FinanceiroExcelService {
  final DateFormat _dfMesAno = DateFormat('MMMM yyyy', 'pt_BR');
  final DateFormat _dfData = DateFormat('dd/MM/yyyy');
  final NumberFormat _moeda = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
  );

  String _mesLabel(DateTime data) {
    final texto = _dfMesAno.format(data);
    return texto.isNotEmpty
        ? '${texto[0].toUpperCase()}${texto.substring(1)}'
        : '';
  }

  Future<File> gerarExcelFinanceiro({
    required List<FinanceiroModel> lancamentos,
    required DateTime mesReferencia,
    String? nomeCondominio,
  }) async {
    final excel = Excel.createExcel();

    final Sheet sheet = excel['Financeiro'];

    try {
      excel.delete('Sheet1');
    } catch (_) {}

    // apaga a Sheet1
    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != 'Financeiro') {
      excel.delete(defaultSheet);
    }

    final entradas = lancamentos
        .where((e) => e.tipo == 'entrada')
        .fold<double>(0, (s, e) => s + e.valor);

    final saidas = lancamentos
        .where((e) => e.tipo == 'saida')
        .fold<double>(0, (s, e) => s + e.valor);

    final saldo = entradas - saidas;

    final valorPago = lancamentos
        .where((e) => e.status == 'pago')
        .fold<double>(0, (s, e) => s + e.valor);

    final nomeCond = (nomeCondominio ?? '').trim();

    sheet.appendRow([TextCellValue('RELATÓRIO FINANCEIRO')]);

    sheet.appendRow([
      TextCellValue('Período'),
      TextCellValue(_mesLabel(mesReferencia)),
    ]);

    sheet.appendRow([
      TextCellValue('Condomínio'),
      TextCellValue(nomeCond.isEmpty ? '-' : nomeCond),
    ]);

    sheet.appendRow([]);

    sheet.appendRow([TextCellValue('Resumo')]);

    sheet.appendRow([
      TextCellValue('Entradas'),
      TextCellValue(_moeda.format(entradas)),
    ]);

    sheet.appendRow([
      TextCellValue('Saídas'),
      TextCellValue(_moeda.format(saidas)),
    ]);

    sheet.appendRow([
      TextCellValue('Saldo'),
      TextCellValue(_moeda.format(saldo)),
    ]);

    sheet.appendRow([
      TextCellValue('Valor pago'),
      TextCellValue(_moeda.format(valorPago)),
    ]);

    sheet.appendRow([]);

    sheet.appendRow([
      TextCellValue('Título'),
      TextCellValue('Tipo'),
      TextCellValue('Categoria'),
      TextCellValue('Valor'),
      TextCellValue('Status'),
      TextCellValue('Vencimento'),
    ]);

    for (final e in lancamentos) {
      sheet.appendRow([
        TextCellValue(e.titulo),
        TextCellValue(e.tipo == 'entrada' ? 'Entrada' : 'Saída'),
        TextCellValue(e.categoria),
        TextCellValue(_moeda.format(e.valor)),
        TextCellValue(e.status.toUpperCase()),
        TextCellValue(_dfData.format(e.vencimento)),
      ]);
    }

    sheet.appendRow([]);

    sheet.appendRow([
      TextCellValue('TOTAL DE LANÇAMENTOS'),
      IntCellValue(lancamentos.length),
    ]);

    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/financeiro_${mesReferencia.year}_${mesReferencia.month.toString().padLeft(2, '0')}.xlsx',
    );

    final bytes = excel.encode();
    if (bytes == null) {
      throw Exception('Não foi possível gerar o arquivo Excel');
    }

    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}
