import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/reserva_model.dart';

class ReservaPdfService {
  final DateFormat _dfData = DateFormat('dd/MM/yyyy');
  final DateFormat _dfDataHora = DateFormat('dd/MM/yyyy HH:mm');
  final DateFormat _dfMesAno = DateFormat('MMMM/yyyy', 'pt_BR');
  final NumberFormat _moeda = NumberFormat.simpleCurrency(locale: 'pt_BR');

  String _periodoLabel(ReservaModel r) {
    if (r.tipo == 'dia') return '00:00 até 23:59';

    final ini = (r.periodoInicio ?? '').trim();
    final fim = (r.periodoFim ?? '').trim();

    if (ini.isEmpty && fim.isEmpty) return '-';
    if (fim.isEmpty) return 'Início: $ini';

    return '$ini até $fim';
  }

  String _mesAnoLabel(DateTime mesReferencia) {
    final texto = _dfMesAno.format(
      DateTime(mesReferencia.year, mesReferencia.month),
    );
    return texto.isNotEmpty
        ? '${texto[0].toUpperCase()}${texto.substring(1)}'
        : '';
  }

  double _valorBaseReserva(ReservaModel r) => r.valorBase ?? 0;
  double _valorAdicionaisReserva(ReservaModel r) => r.valorAdicionais ?? 0;
  double _valorTotalReserva(ReservaModel r) => r.valorTotal ?? r.valor ?? 0;
  double _valorMultaReserva(ReservaModel r) => r.valorMultaCancelamento ?? 0;

  double _valorTotalComMultaReserva(ReservaModel r) {
    final total = _valorTotalReserva(r);
    final multa = _valorMultaReserva(r);

    if (r.valorTotalComMulta != null) {
      return r.valorTotalComMulta!;
    }

    if (_temMulta(r)) {
      return total + multa;
    }

    return total;
  }

  String _statusReserva(ReservaModel r) {
    return (r.status).toString().trim().toLowerCase() == 'cancelada'
        ? 'Cancelada'
        : 'Reservada';
  }

  bool _temMulta(ReservaModel r) {
    return r.geraMultaCancelamento == true && _valorMultaReserva(r) > 0;
  }

  double _somarValoresBase(List<ReservaModel> reservas) {
    return reservas.fold<double>(0, (acc, r) => acc + _valorBaseReserva(r));
  }

  double _somarValoresAdicionais(List<ReservaModel> reservas) {
    return reservas.fold<double>(
      0,
      (acc, r) => acc + _valorAdicionaisReserva(r),
    );
  }

  double _somarValoresTotais(List<ReservaModel> reservas) {
    return reservas.fold<double>(0, (acc, r) => acc + _valorTotalReserva(r));
  }

  double _somarValoresTotaisComMulta(List<ReservaModel> reservas) {
    return reservas.fold<double>(
      0,
      (acc, r) => acc + _valorTotalComMultaReserva(r),
    );
  }

  double _somarMultas(List<ReservaModel> reservas) {
    return reservas.fold<double>(0, (acc, r) => acc + _valorMultaReserva(r));
  }

  int _qtdComAdicionais(List<ReservaModel> reservas) {
    return reservas.where((r) => r.adicionaisSelecionados.isNotEmpty).length;
  }

  int _qtdFimSemanaOuFeriado(List<ReservaModel> reservas) {
    return reservas.where((r) => r.fimSemanaOuFeriado == true).length;
  }

  int _qtdCanceladas(List<ReservaModel> reservas) {
    return reservas.where((r) => _statusReserva(r) == 'Cancelada').length;
  }

  int _qtdComMulta(List<ReservaModel> reservas) {
    return reservas.where(_temMulta).length;
  }

  String _tipoCobrancaLabel(ReservaModel r) {
    return r.fimSemanaOuFeriado == true ? 'FDS/Feriado' : 'Dia útil';
  }

  String _adicionaisResumo(ReservaModel r) {
    if (r.adicionaisSelecionados.isEmpty) return '-';

    return r.adicionaisSelecionados
        .map((a) => '${a.nome} (${_moeda.format(a.valor)})')
        .join(', ');
  }

  Future<File> gerarPdfReservas({
    required List<ReservaModel> reservas,
    required String tituloRelatorio,
    required DateTime mesReferencia,
    String? nomeCondominio,
  }) async {
    final regularFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );

    final boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
    );

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
    );

    final inicioMes = DateTime(mesReferencia.year, mesReferencia.month, 1);
    final fimMes = DateTime(mesReferencia.year, mesReferencia.month + 1, 1);

    final reservasDoMes = reservas.where((r) {
      return !r.data.isBefore(inicioMes) && r.data.isBefore(fimMes);
    }).toList()..sort((a, b) => a.data.compareTo(b.data));

    final agora = DateTime.now();

    final realizadas = reservasDoMes
        .where(
          (r) => r.data.isBefore(agora) && _statusReserva(r) != 'Cancelada',
        )
        .toList();

    final proximas = reservasDoMes
        .where(
          (r) => !r.data.isBefore(agora) && _statusReserva(r) != 'Cancelada',
        )
        .toList();

    final canceladas = reservasDoMes
        .where((r) => _statusReserva(r) == 'Cancelada')
        .toList();

    final totalBase = _somarValoresBase(reservasDoMes);
    final totalAdicionais = _somarValoresAdicionais(reservasDoMes);
    final totalGeral = _somarValoresTotais(reservasDoMes);
    final totalGeralComMulta = _somarValoresTotaisComMulta(reservasDoMes);
    final totalMultas = _somarMultas(reservasDoMes);
    final dataEmissao = DateTime.now();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(22, 22, 22, 22),
        header: (context) => _buildHeader(
          tituloRelatorio: tituloRelatorio,
          nomeCondominio: nomeCondominio,
          dataEmissao: dataEmissao,
          mesReferencia: mesReferencia,
          boldFont: boldFont,
        ),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          pw.SizedBox(height: 8),
          _buildResumo(
            totalReservas: reservasDoMes.length,
            totalRealizadas: realizadas.length,
            totalProximas: proximas.length,
            totalCanceladas: canceladas.length,
            totalBase: totalBase,
            totalAdicionais: totalAdicionais,
            totalGeral: totalGeral,
            totalGeralComMulta: totalGeralComMulta,
            totalMultas: totalMultas,
            qtdComAdicionais: _qtdComAdicionais(reservasDoMes),
            qtdFimSemanaOuFeriado: _qtdFimSemanaOuFeriado(reservasDoMes),
            qtdComMulta: _qtdComMulta(reservasDoMes),
            boldFont: boldFont,
          ),
          pw.SizedBox(height: 16),
          _buildSecaoTitulo('Já realizadas no mês', boldFont),
          pw.SizedBox(height: 8),
          _buildTabelaReservas(realizadas, boldFont: boldFont),
          pw.SizedBox(height: 10),
          _buildDetalhesAdicionais(
            realizadas,
            titulo: 'Detalhamento de adicionais - realizadas',
            boldFont: boldFont,
          ),
          pw.SizedBox(height: 16),
          _buildSecaoTitulo('Próximas no mês', boldFont),
          pw.SizedBox(height: 8),
          _buildTabelaReservas(proximas, boldFont: boldFont),
          pw.SizedBox(height: 10),
          _buildDetalhesAdicionais(
            proximas,
            titulo: 'Detalhamento de adicionais - próximas',
            boldFont: boldFont,
          ),
          if (canceladas.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            _buildSecaoTitulo('Canceladas no mês', boldFont),
            pw.SizedBox(height: 8),
            _buildTabelaReservas(canceladas, boldFont: boldFont),
          ],
          pw.SizedBox(height: 16),
          _buildObservacoes(
            boldFont: boldFont,
            mesReferencia: mesReferencia,
            reservasDoMes: reservasDoMes,
          ),
        ],
      ),
    );

    final Uint8List bytes = await pdf.save();
    final dir = await getTemporaryDirectory();

    final nomeArquivo =
        'reservas_${mesReferencia.year}_${mesReferencia.month.toString().padLeft(2, '0')}.pdf';

    final file = File('${dir.path}/$nomeArquivo');
    await file.writeAsBytes(bytes, flush: true);

    return file;
  }

  pw.Widget _buildHeader({
    required String tituloRelatorio,
    required String? nomeCondominio,
    required DateTime dataEmissao,
    required DateTime mesReferencia,
    required pw.Font boldFont,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.8),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Container(
            width: 46,
            height: 46,
            decoration: pw.BoxDecoration(
              gradient: const pw.LinearGradient(
                colors: [PdfColors.deepPurple, PdfColors.purple300],
              ),
              borderRadius: pw.BorderRadius.circular(12),
            ),
            alignment: pw.Alignment.center,
            child: pw.Text(
              'R',
              style: pw.TextStyle(
                font: boldFont,
                color: PdfColors.white,
                fontSize: 22,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  tituloRelatorio.toUpperCase(),
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 17,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.black,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  nomeCondominio?.trim().isNotEmpty == true
                      ? nomeCondominio!.trim()
                      : 'Condomínio',
                  style: const pw.TextStyle(
                    fontSize: 10.8,
                    color: PdfColors.grey800,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Mês de referência: ${_mesAnoLabel(mesReferencia)}',
                  style: const pw.TextStyle(
                    fontSize: 9.8,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'Emitido em ${_dfDataHora.format(dataEmissao)}',
                  style: const pw.TextStyle(
                    fontSize: 9.5,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: pw.BoxDecoration(
              color: PdfColors.deepPurple50,
              borderRadius: pw.BorderRadius.circular(999),
              border: pw.Border.all(color: PdfColors.deepPurple100),
            ),
            child: pw.Text(
              'Condôminus',
              style: pw.TextStyle(
                font: boldFont,
                fontSize: 9.5,
                color: PdfColors.deepPurple,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 0.8),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Relatório gerado pelo sistema Condôminus',
            style: const pw.TextStyle(fontSize: 8.8, color: PdfColors.grey600),
          ),
          pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8.8, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildResumo({
    required int totalReservas,
    required int totalRealizadas,
    required int totalProximas,
    required int totalCanceladas,
    required double totalBase,
    required double totalAdicionais,
    required double totalGeral,
    required double totalGeralComMulta,
    required double totalMultas,
    required int qtdComAdicionais,
    required int qtdFimSemanaOuFeriado,
    required int qtdComMulta,
    required pw.Font boldFont,
  }) {
    pw.Widget card(
      String titulo,
      String valor, {
      PdfColor bg = PdfColors.grey100,
      PdfColor border = PdfColors.grey300,
      PdfColor valueColor = PdfColors.black,
    }) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: pw.BorderRadius.circular(12),
          border: pw.Border.all(color: border, width: 0.8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              titulo,
              style: const pw.TextStyle(
                fontSize: 8.6,
                color: PdfColors.grey700,
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Text(
              valor,
              style: pw.TextStyle(
                font: boldFont,
                fontSize: 12.4,
                fontWeight: pw.FontWeight.bold,
                color: valueColor,
              ),
            ),
          ],
        ),
      );
    }

    pw.Widget rowCards(List<pw.Widget> cards) {
      return pw.Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            pw.Expanded(child: cards[i]),
            if (i < cards.length - 1) pw.SizedBox(width: 8),
          ],
        ],
      );
    }

    return pw.Column(
      children: [
        rowCards([
          card('Total no mês', totalReservas.toString()),
          card('Já realizadas', totalRealizadas.toString()),
          card('Próximas', totalProximas.toString()),
        ]),
        pw.SizedBox(height: 8),
        rowCards([
          card('Canceladas', totalCanceladas.toString()),
          card('Com adicionais', qtdComAdicionais.toString()),
          card('Com multa', qtdComMulta.toString()),
        ]),
        pw.SizedBox(height: 8),
        rowCards([
          card('Total base', _moeda.format(totalBase)),
          card('Adicionais', _moeda.format(totalAdicionais)),
          card(
            'Total geral',
            _moeda.format(totalGeral),
            bg: PdfColors.deepPurple50,
            border: PdfColors.deepPurple100,
            valueColor: PdfColors.deepPurple,
          ),
        ]),
        pw.SizedBox(height: 8),
        rowCards([
          card(
            'Multas',
            _moeda.format(totalMultas),
            bg: PdfColors.red50,
            border: PdfColors.red100,
            valueColor: PdfColors.red700,
          ),
          card(
            'Total c/ multa',
            _moeda.format(totalGeralComMulta),
            bg: PdfColors.orange50,
            border: PdfColors.orange100,
            valueColor: PdfColors.orange800,
          ),
          card('FDS/Feriado', qtdFimSemanaOuFeriado.toString()),
        ]),
      ],
    );
  }

  pw.Widget _buildSecaoTitulo(String titulo, pw.Font boldFont) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: pw.BoxDecoration(
        gradient: const pw.LinearGradient(
          colors: [PdfColors.deepPurple50, PdfColors.purple50],
        ),
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: PdfColors.deepPurple100),
      ),
      child: pw.Text(
        titulo,
        style: pw.TextStyle(
          font: boldFont,
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.deepPurple,
        ),
      ),
    );
  }

  pw.Widget _buildTabelaReservas(
    List<ReservaModel> reservas, {
    required pw.Font boldFont,
  }) {
    if (reservas.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(16),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(10),
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Text(
          'Nenhuma reserva nesta seção.',
          style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
        ),
      );
    }

    final data = reservas.map((r) {
      final bloco = (r.bloco ?? '').trim();
      final apartamento = (r.apartamento ?? '').trim();

      final unidade = [
        if (bloco.isNotEmpty) 'Bloco $bloco',
        if (apartamento.isNotEmpty) 'Ap $apartamento',
      ].join(' | ');

      final totalOriginal = _valorTotalReserva(r);
      final multa = _valorMultaReserva(r);
      final totalComMulta = _valorTotalComMultaReserva(r);
      final temMulta = _temMulta(r);
      final status = _statusReserva(r);

      return [
        r.recursoNome,
        _dfData.format(r.data),
        _periodoLabel(r),
        r.moradorNome,
        unidade.isEmpty ? 'Não informado' : unidade,
        _tipoCobrancaLabel(r),
        status,
        _moeda.format(_valorBaseReserva(r)),
        _moeda.format(_valorAdicionaisReserva(r)),

        // 🔴 MULTA PRIMEIRO
        temMulta ? _moeda.format(multa) : '-',

        // 🟢 TOTAL FINAL DEPOIS (JÁ COM MULTA)
        _moeda.format(temMulta ? totalComMulta : totalOriginal),
      ];
    }).toList();

    return pw.TableHelper.fromTextArray(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      headerDecoration: const pw.BoxDecoration(
        gradient: pw.LinearGradient(
          colors: [PdfColors.deepPurple, PdfColors.purple300],
        ),
      ),
      headerStyle: pw.TextStyle(
        font: boldFont,
        color: PdfColors.white,
        fontSize: 8.5,
        fontWeight: pw.FontWeight.bold,
      ),
      cellStyle: const pw.TextStyle(fontSize: 7.9, color: PdfColors.black),
      cellAlignment: pw.Alignment.centerLeft,
      headerAlignment: pw.Alignment.centerLeft,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      headerPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 7),
      columnWidths: {
        0: const pw.FlexColumnWidth(1.5),
        1: const pw.FlexColumnWidth(0.82),
        2: const pw.FlexColumnWidth(1.02),
        3: const pw.FlexColumnWidth(1.05),
        4: const pw.FlexColumnWidth(1.0),
        5: const pw.FlexColumnWidth(0.84),
        6: const pw.FlexColumnWidth(0.82),
        7: const pw.FlexColumnWidth(0.75),
        8: const pw.FlexColumnWidth(0.75),
        9: const pw.FlexColumnWidth(0.82),
        10: const pw.FlexColumnWidth(0.78),
      },
      headers: const [
        'Recurso',
        'Data',
        'Período',
        'Morador',
        'Unidade',
        'Cobrança',
        'Status',
        'Base',
        'Adic.',
        'Multa',
        'Total',
      ],
      data: data,
      rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
    );
  }

  pw.Widget _buildDetalhesAdicionais(
    List<ReservaModel> reservas, {
    required String titulo,
    required pw.Font boldFont,
  }) {
    final comAdicionais = reservas
        .where((r) => r.adicionaisSelecionados.isNotEmpty)
        .toList();

    if (comAdicionais.isEmpty) {
      return pw.SizedBox.shrink();
    }

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            titulo,
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          ...comAdicionais.map((r) {
            final bloco = (r.bloco ?? '').trim();
            final apartamento = (r.apartamento ?? '').trim();
            final unidade = [
              if (bloco.isNotEmpty) 'Bloco $bloco',
              if (apartamento.isNotEmpty) 'Ap $apartamento',
            ].join(' | ');

            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 8),
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                borderRadius: pw.BorderRadius.circular(10),
                border: pw.Border.all(color: PdfColors.grey300),
                boxShadow: const [
                  pw.BoxShadow(
                    color: PdfColors.grey200,
                    blurRadius: 1,
                    offset: PdfPoint(0, 1),
                  ),
                ],
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '${r.recursoNome} • ${_dfData.format(r.data)} • ${_periodoLabel(r)}',
                    style: pw.TextStyle(
                      font: boldFont,
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Morador: ${r.moradorNome}${unidade.isEmpty ? '' : ' • $unidade'}',
                    style: const pw.TextStyle(fontSize: 9.1),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Adicionais escolhidos: ${_adicionaisResumo(r)}',
                    style: const pw.TextStyle(fontSize: 9.1),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Base: ${_moeda.format(_valorBaseReserva(r))}  |  '
                    'Adicionais: ${_moeda.format(_valorAdicionaisReserva(r))}  |  '
                    '${_temMulta(r) ? 'Total original' : 'Total'}: ${_moeda.format(_valorTotalReserva(r))}',
                    style: const pw.TextStyle(fontSize: 9.1),
                  ),
                  if (_temMulta(r))
                    pw.Container(
                      margin: const pw.EdgeInsets.only(top: 5),
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.red50,
                        borderRadius: pw.BorderRadius.circular(8),
                        border: pw.Border.all(color: PdfColors.red100),
                      ),
                      child: pw.Text(
                        'Multa: ${_moeda.format(_valorMultaReserva(r))}  |  '
                        'Total com multa: ${_moeda.format(_valorTotalComMultaReserva(r))}',
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 9.1,
                          color: PdfColors.red700,
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  pw.Widget _buildObservacoes({
    required pw.Font boldFont,
    required DateTime mesReferencia,
    required List<ReservaModel> reservasDoMes,
  }) {
    final qtdDiaInteiro = reservasDoMes.where((r) => r.tipo == 'dia').length;
    final qtdPeriodo = reservasDoMes.where((r) => r.tipo != 'dia').length;
    final qtdCanceladas = _qtdCanceladas(reservasDoMes);

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Observações',
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Bullet(
            text:
                'Este relatório considera as reservas do mês de ${_mesAnoLabel(mesReferencia)}.',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
          pw.Bullet(
            text:
                'Reservas canceladas aparecem com status e multa, quando houver.',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
          pw.Bullet(
            text:
                'No período: $qtdDiaInteiro reserva(s) de dia inteiro, $qtdPeriodo reserva(s) por período e $qtdCanceladas cancelada(s).',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
          pw.Bullet(
            text:
                'A coluna "Adic." representa a soma dos opcionais escolhidos na reserva.',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
          pw.Bullet(
            text:
                'Quando houver multa, a coluna "Total" da tabela já considera o total final da reserva.',
            style: const pw.TextStyle(fontSize: 9.5),
          ),
        ],
      ),
    );
  }
}
