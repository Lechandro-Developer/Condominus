import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_cached_pdfview/flutter_cached_pdfview.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:share_plus/share_plus.dart';

class PdfViewerPage extends StatefulWidget {
  final String url;
  final String titulo;

  const PdfViewerPage({super.key, required this.url, required this.titulo});

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  int _reloadKey = 0;
  String? _downloadedPath;
  bool _baixando = false;

  bool get _isRemoteUrl {
    final value = widget.url.trim().toLowerCase();
    return value.startsWith('http://') || value.startsWith('https://');
  }

  bool get _isLocalFile {
    if (widget.url.trim().isEmpty) return false;
    return !_isRemoteUrl;
  }

  Future<String> _ensureDownloaded() async {
    if (_isLocalFile) {
      final file = File(widget.url);
      if (!file.existsSync()) {
        throw Exception('Arquivo local não encontrado.');
      }
      return file.path;
    }

    if (_downloadedPath != null && File(_downloadedPath!).existsSync()) {
      return _downloadedPath!;
    }

    final dir = await getTemporaryDirectory();
    final fileName = _safeFileName('${widget.titulo}.pdf');
    final file = File('${dir.path}/$fileName');

    final uri = Uri.parse(widget.url);
    final client = HttpClient();
    final request = await client.getUrl(uri);
    final response = await request.close();

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Falha no download (${response.statusCode})');
    }

    final bytes = await response.fold<List<int>>(
      <int>[],
      (prev, element) => prev..addAll(element),
    );

    await file.writeAsBytes(bytes, flush: true);
    _downloadedPath = file.path;
    return file.path;
  }

  String _safeFileName(String name) {
    final cleaned = name
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ');
    return cleaned.isEmpty ? 'arquivo.pdf' : cleaned;
  }

  Future<void> _abrirExterno() async {
    try {
      setState(() => _baixando = true);
      final path = await _ensureDownloaded();
      setState(() => _baixando = false);

      await OpenFilex.open(path);
    } catch (e) {
      setState(() => _baixando = false);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Não foi possível abrir: $e')));
    }
  }

  Future<void> _compartilhar() async {
    try {
      setState(() => _baixando = true);
      final path = await _ensureDownloaded();
      setState(() => _baixando = false);

      await Share.shareXFiles([XFile(path)], text: widget.titulo);
    } catch (e) {
      setState(() => _baixando = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível compartilhar: $e')),
      );
    }
  }

  void _recarregar() {
    setState(() {
      _reloadKey++;
    });
  }

  Widget _buildPdfViewer() {
    if (_isLocalFile) {
      final file = File(widget.url);

      if (!file.existsSync()) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.picture_as_pdf_rounded, size: 42),
                const SizedBox(height: 12),
                const Text(
                  'Arquivo PDF local não encontrado.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _abrirExterno,
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('Abrir em outro app'),
                ),
              ],
            ),
          ),
        );
      }

      return PDF(
        enableSwipe: true,
        swipeHorizontal: false,
        autoSpacing: true,
        pageFling: true,
      ).fromPath(widget.url);
    }

    return PDF(
      enableSwipe: true,
      swipeHorizontal: false,
      autoSpacing: true,
      pageFling: true,
    ).cachedFromUrl(
      widget.url,
      placeholder: (progress) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text('Carregando... ${progress.toStringAsFixed(0)}%'),
          ],
        ),
      ),
      errorWidget: (error) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.picture_as_pdf_rounded, size: 42),
              const SizedBox(height: 12),
              Text('Erro ao abrir PDF:\n$error', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _abrirExterno,
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Abrir em outro app'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarPadrao(
        titleWidget: Text(widget.titulo),
        actions: [
          IconButton(
            tooltip: 'Compartilhar',
            onPressed: _baixando ? null : _compartilhar,
            icon: const Icon(Icons.share_rounded),
          ),
          IconButton(
            tooltip: 'Abrir em outro app',
            onPressed: _baixando ? null : _abrirExterno,
            icon: const Icon(Icons.open_in_new_rounded),
          ),
          IconButton(
            tooltip: 'Recarregar',
            onPressed: _recarregar,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          KeyedSubtree(key: ValueKey(_reloadKey), child: _buildPdfViewer()),
          if (_baixando)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.08),
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}
