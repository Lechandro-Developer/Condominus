import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show NetworkAssetBundle, rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:projeto_condomin/modules/manutencoes/models/manutencao_model.dart';

class ManutencoesPdfService {
  final DateFormat _dfDataHora = DateFormat('dd/MM/yyyy HH:mm');
  final DateFormat _dfData = DateFormat('dd/MM/yyyy');

  Future<File> gerarPdfManutencoes({
    required List<ManutencaoModel> manutencoes,
    required String tituloRelatorio,
    required String? nomeCondominio,
    required String filtroStatus,
    required String filtroPrioridade,
    String? filtroBusca,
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

    final dataEmissao = DateTime.now();

    final emAndamento = [...manutencoes]
      ..removeWhere((m) => m.status == 'Concluída');
    final concluidas = manutencoes
        .where((m) => m.status == 'Concluída')
        .toList();

    _ordenarPorPrioridade(emAndamento);
    _ordenarPorPrioridade(concluidas);

    final blocoEmAndamento = await _buildBlocoManutencoes(
      titulo: 'Manutenções em andamento (${emAndamento.length})',
      manutencoes: emAndamento,
      boldFont: boldFont,
    );

    final blocoConcluidas = await _buildBlocoManutencoes(
      titulo: 'Manutenções concluídas (${concluidas.length})',
      manutencoes: concluidas,
      boldFont: boldFont,
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        maxPages: 200,
        margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 28),
        header: (context) => _buildHeader(
          tituloRelatorio: tituloRelatorio,
          nomeCondominio: nomeCondominio,
          dataEmissao: dataEmissao,
          boldFont: boldFont,
        ),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          pw.SizedBox(height: 12),
          _buildFiltrosAplicados(
            filtroStatus: filtroStatus,
            filtroPrioridade: filtroPrioridade,
            filtroBusca: filtroBusca,
            boldFont: boldFont,
          ),
          pw.SizedBox(height: 18),
          ...blocoEmAndamento,
          pw.SizedBox(height: 18),
          ...blocoConcluidas,
        ],
      ),
    );

    final Uint8List bytes = await pdf.save();
    final dir = await getTemporaryDirectory();

    final file = File(
      '${dir.path}/manutencoes_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );

    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  void _ordenarPorPrioridade(List<ManutencaoModel> lista) {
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

    lista.sort((a, b) {
      final cmpPrioridade = peso(a.prioridade).compareTo(peso(b.prioridade));
      if (cmpPrioridade != 0) return cmpPrioridade;
      return b.criadoEm.compareTo(a.criadoEm);
    });
  }

  pw.Widget _buildHeader({
    required String tituloRelatorio,
    required String? nomeCondominio,
    required DateTime dataEmissao,
    required pw.Font boldFont,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 1),
        ),
      ),
      child: pw.Stack(
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                width: 42,
                height: 42,
                decoration: pw.BoxDecoration(
                  color: PdfColors.deepPurple,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                alignment: pw.Alignment.center,
                child: pw.Text(
                  'M',
                  style: pw.TextStyle(
                    font: boldFont,
                    color: PdfColors.white,
                    fontSize: 20,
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
                        fontSize: 18,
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
                        fontSize: 11,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Emitido em ${_dfDataHora.format(dataEmissao)}',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          pw.Positioned(
            right: 0,
            top: 0,
            child: pw.Text(
              'Gerado por Condominus',
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 1),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Condominus • Gestão de condomínios',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
          pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFiltrosAplicados({
    required String filtroStatus,
    required String filtroPrioridade,
    String? filtroBusca,
    required pw.Font boldFont,
  }) {
    final statusLabel = filtroStatus.trim().isEmpty
        ? 'Todas'
        : filtroStatus.trim();

    final prioridadeLabel = filtroPrioridade.trim().isEmpty
        ? 'Todas'
        : filtroPrioridade.trim();

    final buscaLabel = (filtroBusca ?? '').trim().isEmpty
        ? 'Sem busca'
        : filtroBusca!.trim();

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(10),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Filtros aplicados',
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip('Status: $statusLabel', boldFont),
              _chip('Prioridade: $prioridadeLabel', boldFont),
              _chip('Busca: $buscaLabel', boldFont),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _chip(String texto, pw.Font boldFont) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: pw.BoxDecoration(
        color: PdfColors.deepPurple50,
        borderRadius: pw.BorderRadius.circular(20),
        border: pw.Border.all(color: PdfColors.deepPurple100),
      ),
      child: pw.Text(
        texto,
        style: pw.TextStyle(
          font: boldFont,
          fontSize: 9.5,
          color: PdfColors.deepPurple,
        ),
      ),
    );
  }

  pw.Widget _buildSectionTitle(String titulo, pw.Font boldFont) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: pw.BoxDecoration(
        color: PdfColors.deepPurple,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Text(
        titulo,
        style: pw.TextStyle(
          font: boldFont,
          color: PdfColors.white,
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  Future<List<pw.Widget>> _buildBlocoManutencoes({
    required String titulo,
    required List<ManutencaoModel> manutencoes,
    required pw.Font boldFont,
  }) async {
    final widgets = <pw.Widget>[
      _buildSectionTitle(titulo, boldFont),
      pw.SizedBox(height: 8),
    ];

    if (manutencoes.isEmpty) {
      widgets.add(
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: PdfColors.grey100,
            borderRadius: pw.BorderRadius.circular(8),
            border: pw.Border.all(color: PdfColors.grey300),
          ),
          child: pw.Text(
            'Nenhuma manutenção encontrada.',
            style: const pw.TextStyle(fontSize: 10),
          ),
        ),
      );
      return widgets;
    }

    final cards = await _buildListaManutencoes(manutencoes, boldFont: boldFont);

    widgets.addAll(cards);
    return widgets;
  }

  Future<List<pw.Widget>> _buildListaManutencoes(
    List<ManutencaoModel> manutencoes, {
    required pw.Font boldFont,
  }) async {
    final widgets = <pw.Widget>[];

    for (final m in manutencoes) {
      final card = await _buildCardManutencaoCompleto(m, boldFont: boldFont);
      widgets.add(card);
      widgets.add(pw.SizedBox(height: 10));
    }

    return widgets;
  }

  Future<pw.Widget> _buildCardManutencaoCompleto(
    ManutencaoModel m, {
    required pw.Font boldFont,
  }) async {
    final tipo = (m.tipo ?? 'corretiva').trim().toLowerCase();

    final imagensAntes = <pw.MemoryImage>[];
    final imagensDepois = <pw.MemoryImage>[];
    final imagensPreventiva = <pw.MemoryImage>[];

    if (tipo == 'corretiva') {
      final urlsAntes = _normalizarListaFotos(m.fotoAntes).take(2).toList();
      final urlsDepois = _normalizarListaFotos(m.fotoDepois).take(2).toList();

      imagensAntes.addAll(await _carregarListaImagens(urlsAntes));
      imagensDepois.addAll(await _carregarListaImagens(urlsDepois));
    } else {
      final ultimaFoto = _obterUltimaFotoPreventiva(m);
      if (ultimaFoto != null) {
        final img = await _carregarImagem(ultimaFoto);
        if (img != null) {
          imagensPreventiva.add(img);
        }
      }
    }

    final temFotos =
        imagensAntes.isNotEmpty ||
        imagensDepois.isNotEmpty ||
        imagensPreventiva.isNotEmpty;

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            m.titulo.trim().isEmpty ? 'Sem título' : m.titulo.trim(),
            style: pw.TextStyle(
              font: boldFont,
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              _infoText('Local', m.local),
              _infoText('Prioridade', m.prioridade),
              _infoText('Status', m.status),
              _infoText(
                'Tipo',
                tipo == 'preventiva' ? 'Preventiva' : 'Corretiva',
              ),
              _infoText('Criado', _dfData.format(m.criadoEm)),
              if ((m.responsavel ?? '').trim().isNotEmpty)
                _infoText('Responsável', m.responsavel!.trim()),
              if (m.concluidaEm != null)
                _infoText('Concluído', _dfData.format(m.concluidaEm!)),
            ],
          ),
          if (temFotos) ...[
            pw.SizedBox(height: 8),
            if (tipo == 'preventiva' && imagensPreventiva.isNotEmpty) ...[
              pw.Text(
                'Última foto atualizada',
                style: pw.TextStyle(
                  font: boldFont,
                  fontSize: 9,
                  color: PdfColors.deepPurple,
                ),
              ),
              pw.SizedBox(height: 6),
              _buildGridImagens(imagensPreventiva),
            ],
            if (tipo == 'corretiva' &&
                (imagensAntes.isNotEmpty || imagensDepois.isNotEmpty)) ...[
              pw.SizedBox(height: 8),

              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // 🔵 ANTES
                  if (imagensAntes.isNotEmpty)
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'Antes',
                            style: pw.TextStyle(
                              font: boldFont,
                              fontSize: 9,
                              color: PdfColors.deepPurple,
                            ),
                          ),
                          pw.SizedBox(height: 6),
                          _buildGridImagens(imagensAntes),
                        ],
                      ),
                    ),

                  // espaço entre
                  if (imagensAntes.isNotEmpty && imagensDepois.isNotEmpty)
                    pw.SizedBox(width: 10),

                  // 🟢 DEPOIS
                  if (imagensDepois.isNotEmpty)
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'Depois',
                            style: pw.TextStyle(
                              font: boldFont,
                              fontSize: 9,
                              color: PdfColors.green800,
                            ),
                          ),
                          pw.SizedBox(height: 6),
                          _buildGridImagens(imagensDepois),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  pw.Widget _infoText(String label, String valor) {
    final texto = valor.trim().isEmpty ? '-' : valor.trim();

    return pw.Text('$label: $texto', style: const pw.TextStyle(fontSize: 9));
  }

  Future<pw.MemoryImage?> _carregarImagem(String? url) async {
    try {
      if (url == null || url.trim().isEmpty) return null;

      final uri = Uri.tryParse(url.trim());
      if (uri == null) return null;

      final data = await NetworkAssetBundle(uri).load(uri.toString());
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  Future<List<pw.MemoryImage>> _carregarListaImagens(List<String> urls) async {
    final imagens = <pw.MemoryImage>[];

    for (final url in urls) {
      final imagem = await _carregarImagem(url);
      if (imagem != null) {
        imagens.add(imagem);
      }
    }

    return imagens;
  }

  List<String> _normalizarListaFotos(dynamic value) {
    if (value == null) return [];

    if (value is List) {
      return value
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return [];
  }

  String? _obterUltimaFotoPreventiva(ManutencaoModel manutencao) {
    final fotosDepois = _normalizarListaFotos(manutencao.fotoDepois);
    if (fotosDepois.isNotEmpty) return fotosDepois.last;

    final fotosAntes = _normalizarListaFotos(manutencao.fotoAntes);
    if (fotosAntes.isNotEmpty) return fotosAntes.last;

    final execucoes = manutencao.execucoesPreventivas;
    if (execucoes.isEmpty) return null;

    final ultimaExecucao = execucoes.last;
    final fotos = ultimaExecucao.fotos;

    final lista = _normalizarListaFotos(fotos);
    if (lista.isNotEmpty) return lista.last;

    return null;
  }

  pw.Widget _buildGridImagens(List<pw.MemoryImage> imagens) {
    return pw.Wrap(
      spacing: 8,
      runSpacing: 8,
      children: imagens
          .map(
            (img) => pw.Container(
              width: 100,
              height: 100,
              decoration: pw.BoxDecoration(
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.ClipRRect(
                horizontalRadius: 6,
                verticalRadius: 6,
                child: pw.Image(img, fit: pw.BoxFit.cover),
              ),
            ),
          )
          .toList(),
    );
  }
}
