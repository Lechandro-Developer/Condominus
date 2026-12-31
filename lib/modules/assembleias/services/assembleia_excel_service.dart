import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:projeto_condomin/modules/assembleias/models/assembleias_model.dart';

class AssembleiaExcelService {
  final _dfDataHora = DateFormat('dd/MM/yyyy • HH:mm');

  Future<File> gerarExcelAssembleia({
    required AssembleiaModel assembleia,
    required String nomeCondominio,
  }) async {
    final excel = Excel.createExcel();

    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null && defaultSheet != 'Assembleia') {
      excel.rename(defaultSheet, 'Assembleia');
    }

    final sheet = excel['Assembleia'];

    final titulo = assembleia.titulo.trim().isEmpty
        ? 'Assembleia'
        : assembleia.titulo.trim();

    sheet.appendRow([TextCellValue('Ata de Assembleia')]);
    sheet.appendRow([
      TextCellValue(nomeCondominio.isEmpty ? 'Condomínio' : nomeCondominio),
    ]);
    sheet.appendRow([TextCellValue('')]);

    sheet.appendRow([TextCellValue('Título'), TextCellValue(titulo)]);
    sheet.appendRow([
      TextCellValue('Tipo'),
      TextCellValue(_formatTipo(assembleia.tipo)),
    ]);
    sheet.appendRow([
      TextCellValue('Status'),
      TextCellValue(_formatStatus(assembleia.status)),
    ]);
    sheet.appendRow([
      TextCellValue('Data da assembleia'),
      TextCellValue(_dfDataHora.format(assembleia.dataAssembleia)),
    ]);
    sheet.appendRow([
      TextCellValue('Início'),
      TextCellValue(
        assembleia.iniciadaEm != null
            ? _dfDataHora.format(assembleia.iniciadaEm!)
            : '-',
      ),
    ]);
    sheet.appendRow([
      TextCellValue('Final'),
      TextCellValue(
        assembleia.encerradaEm != null
            ? _dfDataHora.format(assembleia.encerradaEm!)
            : '-',
      ),
    ]);
    sheet.appendRow([
      TextCellValue('Local'),
      TextCellValue(
        assembleia.local.trim().isEmpty
            ? 'Não informado'
            : assembleia.local.trim(),
      ),
    ]);
    sheet.appendRow([
      TextCellValue('Descrição'),
      TextCellValue(
        assembleia.descricao.trim().isEmpty
            ? 'Sem descrição.'
            : assembleia.descricao.trim(),
      ),
    ]);
    sheet.appendRow([
      TextCellValue('Ata / O que foi falado'),
      TextCellValue(
        assembleia.resumoAta.trim().isEmpty
            ? 'Sem conteúdo registrado.'
            : assembleia.resumoAta.trim(),
      ),
    ]);

    sheet.appendRow([TextCellValue('')]);
    sheet.appendRow([TextCellValue('Lista de presença')]);
    sheet.appendRow([
      TextCellValue('Nome'),
      TextCellValue('Bloco'),
      TextCellValue('Apartamento'),
      TextCellValue('Origem'),
    ]);

    if (assembleia.presencas.isEmpty) {
      sheet.appendRow([
        TextCellValue('Nenhuma presença confirmada'),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
      ]);
    } else {
      for (final p in assembleia.presencas) {
        sheet.appendRow([
          TextCellValue(p.nome),
          TextCellValue(p.bloco.isEmpty ? '-' : p.bloco),
          TextCellValue(p.apartamento.isEmpty ? '-' : p.apartamento),
          TextCellValue(p.confirmadoPor == 'sindico' ? 'Síndico' : 'App'),
        ]);
      }
    }

    sheet.setColumnWidth(0, 28);
    sheet.setColumnWidth(1, 22);
    sheet.setColumnWidth(2, 18);
    sheet.setColumnWidth(3, 16);

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/ata_assembleia_${assembleia.id}.xlsx');
    final bytes = excel.save();
    if (bytes == null) {
      throw Exception('Falha ao gerar o Excel.');
    }

    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  String _formatTipo(String tipo) {
    switch (tipo) {
      case 'ordinaria':
        return 'Assembleia Ordinária';
      case 'extraordinaria':
        return 'Assembleia Extraordinária';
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
