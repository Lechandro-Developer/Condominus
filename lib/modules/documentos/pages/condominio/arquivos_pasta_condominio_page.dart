import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/imagem_page.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/pdf_page.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class ArquivosPastaCondominioPage extends StatefulWidget {
  final String cond;
  final String pastaId;
  final String tituloPasta;

  final String? subpastaId;
  final String? tituloSubpasta;

  final bool podeGerenciar;

  const ArquivosPastaCondominioPage({
    super.key,
    required this.cond,
    required this.pastaId,
    required this.tituloPasta,
    required this.podeGerenciar,
    this.subpastaId,
    this.tituloSubpasta,
  });

  @override
  State<ArquivosPastaCondominioPage> createState() =>
      _ArquivosPastaCondominioPageState();
}

class _ArquivosPastaCondominioPageState
    extends State<ArquivosPastaCondominioPage> {
  bool _enviando = false;

  bool get _isSubpasta => (widget.subpastaId ?? '').trim().isNotEmpty;

  DocumentReference<Map<String, dynamic>> get _pastaDoc => FirebaseFirestore
      .instance
      .collection('condominios')
      .doc(widget.cond)
      .collection('documentos_pastas')
      .doc(widget.pastaId);

  CollectionReference<Map<String, dynamic>> get _subpastasRef =>
      _pastaDoc.collection('subpastas');

  // ✅ Arquivos SEMPRE são da subpasta
  CollectionReference<Map<String, dynamic>> get _arquivosRef => _pastaDoc
      .collection('subpastas')
      .doc(widget.subpastaId)
      .collection('arquivos');

  // ================= BUSCA =================

  final _buscaSubpastasCtrl = TextEditingController();
  final _buscaArquivosCtrl = TextEditingController();

  String _qSubpastas = '';
  String _qArquivos = '';

  @override
  void initState() {
    super.initState();
    _buscaSubpastasCtrl.addListener(() => setState(() {}));
    _buscaArquivosCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _buscaSubpastasCtrl.dispose();
    _buscaArquivosCtrl.dispose();
    super.dispose();
  }

  // ================= HELPERS NOME/EXT =================

  String _extensao(String nome) {
    final i = nome.lastIndexOf('.');
    if (i <= 0 || i == nome.length - 1) return '';
    return nome.substring(i); // ".pdf"
  }

  String _semExtensao(String nome) {
    final i = nome.lastIndexOf('.');
    if (i <= 0) return nome;
    return nome.substring(0, i);
  }

  Future<void> _editarNomeArquivo({
    required String docId,
    required String nomeAtualComExt,
    required String nomeExibicaoAtual,
  }) async {
    if (!widget.podeGerenciar) return;

    final ext = _extensao(nomeAtualComExt);
    final ctrl = TextEditingController(text: nomeExibicaoAtual.trim());

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Renomear arquivo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctrl,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'Nome (sem extensão)',
                suffixText: ext.isEmpty ? null : ext,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              ext.isEmpty
                  ? 'A extensão será mantida.'
                  : 'A extensão $ext não pode ser alterada.',
              style: TextStyle(color: Colors.grey[700]),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    final novoNomeExibicao = ctrl.text.trim();
    if (novoNomeExibicao.isEmpty) return;

    await _arquivosRef.doc(docId).update({'nomeExibicao': novoNomeExibicao});
  }

  // ================= UI BUSCA =================

  Widget _campoBusca({
    required TextEditingController controller,
    required String hint,
    required ValueChanged<String> onChanged,
  }) {
    final hasText = controller.text.trim().isNotEmpty;

    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: !hasText
            ? null
            : IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  controller.clear();
                  onChanged('');
                  FocusScope.of(context).unfocus();
                },
              ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black.withOpacity(0.06)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.black.withOpacity(0.06)),
        ),
      ),
    );
  }

  // ================= CONTADORES =================

  Stream<int> _countArquivosSubpasta(String subId) {
    return _subpastasRef
        .doc(subId)
        .collection('arquivos')
        .snapshots()
        .map((snap) => snap.size);
  }

  Stream<int> _countSubpastasAtivas() {
    return _subpastasRef
        .where('ativo', isEqualTo: true)
        .snapshots()
        .map((s) => s.size);
  }

  // ================= SUBPASTA: EXCLUIR =================

  Future<void> _excluirSubpasta({
    required String subId,
    required String titulo,
  }) async {
    if (!widget.podeGerenciar) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir subpasta?'),
        content: Text('A subpasta “$titulo” será ocultada.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    await _subpastasRef.doc(subId).set({
      'ativo': false,
      'excluidoEm': FieldValue.serverTimestamp(),
      'excluidoPor': FirebaseAuth.instance.currentUser?.uid ?? '',
    }, SetOptions(merge: true));

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Subpasta removida.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  // ================= FAB =================

  Widget? _buildFab() {
    if (!widget.podeGerenciar) return null;

    if (!_isSubpasta) {
      return FloatingActionButton.extended(
        heroTag: 'fab_subpasta_${widget.pastaId}',
        onPressed: _enviando ? null : _criarSubpasta,
        icon: const Icon(Icons.create_new_folder_outlined),
        label: const Text('Criar subpasta'),
      );
    }

    return FloatingActionButton.extended(
      heroTag: 'fab_upload_${widget.pastaId}_${widget.subpastaId}',
      icon: _enviando
          ? const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.upload_rounded),
      label: Text(_enviando ? 'Enviando...' : 'Adicionar PDF/Imagem'),
      onPressed: _enviando ? null : () => _mostrarOpcoesUpload(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tituloApp = _isSubpasta
        ? '${widget.tituloPasta} • ${widget.tituloSubpasta ?? 'Subpasta'}'
        : '${widget.tituloPasta} • Condomínio';

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBarPadrao(titleWidget: Text(tituloApp)),
      floatingActionButton: _buildFab(),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),

                    // ================= RAIZ: SUBPASTAS =================
                    if (!_isSubpasta) ...[
                      _campoBusca(
                        controller: _buscaSubpastasCtrl,
                        hint: 'Buscar subpasta...',
                        onChanged: (v) => setState(
                          () => _qSubpastas = v.trim().toLowerCase(),
                        ),
                      ),
                      const SizedBox(height: 12),

                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: _subpastasRef
                            .where('ativo', isEqualTo: true)
                            .orderBy('ordem')
                            .snapshots(),
                        builder: (context, snap) {
                          if (snap.hasError) {
                            return Text(
                              'Erro ao carregar subpastas: ${snap.error}',
                            );
                          }
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const SizedBox.shrink();
                          }

                          final subDocsAll = snap.data?.docs ?? const [];

                          final subDocs = _qSubpastas.isEmpty
                              ? subDocsAll
                              : subDocsAll.where((d) {
                                  final data = d.data();
                                  final t = (data['titulo'] ?? '')
                                      .toString()
                                      .toLowerCase();
                                  final s = (data['subtitulo'] ?? '')
                                      .toString()
                                      .toLowerCase();
                                  return t.contains(_qSubpastas) ||
                                      s.contains(_qSubpastas);
                                }).toList();

                          final temSubpastas = subDocsAll.isNotEmpty;

                          if (!temSubpastas) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Text(
                                widget.podeGerenciar
                                    ? 'Nenhuma subpasta criada ainda.\nCrie uma subpasta para organizar e então envie os documentos dentro dela.'
                                    : 'Nenhuma subpasta criada ainda.\nAguarde o síndico criar uma subpasta.',
                                style: TextStyle(color: Colors.grey[700]),
                              ),
                            );
                          }

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 6),
                              StreamBuilder<int>(
                                stream: _countSubpastasAtivas(),
                                builder: (context, subSnap) {
                                  final qtdSubpastas = subSnap.data ?? 0;
                                  return Row(
                                    children: [
                                      const Text(
                                        'Subpastas',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      _ContadorPill(texto: '$qtdSubpastas'),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 10),
                              if (subDocs.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: 8,
                                    bottom: 8,
                                  ),
                                  child: Text(
                                    'Nenhuma subpasta encontrada.',
                                    style: TextStyle(color: Colors.grey[700]),
                                  ),
                                )
                              else
                                ...List.generate(subDocs.length, (i) {
                                  final d = subDocs[i];
                                  final data = d.data();
                                  final titulo = (data['titulo'] ?? 'Subpasta')
                                      .toString();
                                  final subtitulo = (data['subtitulo'] ?? '')
                                      .toString();

                                  return AppAnimations.fadeSlide(
                                    index: i,
                                    child: _SubpastaCard(
                                      titulo: titulo,
                                      subtitulo: subtitulo,
                                      countStream: _countArquivosSubpasta(d.id),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                ArquivosPastaCondominioPage(
                                                  cond: widget.cond,
                                                  pastaId: widget.pastaId,
                                                  tituloPasta:
                                                      widget.tituloPasta,
                                                  podeGerenciar:
                                                      widget.podeGerenciar,
                                                  subpastaId: d.id,
                                                  tituloSubpasta: titulo,
                                                ),
                                          ),
                                        );
                                      },
                                      onDelete: widget.podeGerenciar
                                          ? () => _excluirSubpasta(
                                              subId: d.id,
                                              titulo: titulo,
                                            )
                                          : null,
                                    ),
                                  );
                                }),
                              const SizedBox(height: 10),
                              Text(
                                widget.podeGerenciar
                                    ? 'Toque em uma subpasta para ver/enviar documentos.'
                                    : 'Toque em uma subpasta para visualizar documentos.',
                                style: TextStyle(color: Colors.grey[700]),
                              ),
                            ],
                          );
                        },
                      ),
                    ],

                    // ================= SUBPASTA: ARQUIVOS =================
                    if (_isSubpasta) ...[
                      _campoBusca(
                        controller: _buscaArquivosCtrl,
                        hint: 'Buscar documento...',
                        onChanged: (v) =>
                            setState(() => _qArquivos = v.trim().toLowerCase()),
                      ),
                      const SizedBox(height: 12),

                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: _arquivosRef.snapshots(),
                        builder: (context, snap) {
                          final total = snap.data?.size ?? 0;
                          return Row(
                            children: [
                              const Text(
                                'Arquivos da subpasta',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _ContadorPill(texto: '$total'),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 10),

                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: _arquivosRef
                            .orderBy('criadoEm', descending: true)
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return _ErroFirestore(
                              titulo: 'Não foi possível carregar documentos',
                              mensagem: snapshot.error.toString(),
                              onTentarNovamente: () => setState(() {}),
                            );
                          }

                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          final docsAll = snapshot.data?.docs ?? const [];

                          final docs = _qArquivos.isEmpty
                              ? docsAll
                              : docsAll.where((d) {
                                  final data = d.data();
                                  final nome = (data['nome'] ?? '')
                                      .toString()
                                      .toLowerCase();
                                  final tipo = (data['tipo'] ?? '')
                                      .toString()
                                      .toLowerCase();
                                  final nomeEx = (data['nomeExibicao'] ?? '')
                                      .toString()
                                      .toLowerCase();
                                  return nome.contains(_qArquivos) ||
                                      nomeEx.contains(_qArquivos) ||
                                      tipo.contains(_qArquivos);
                                }).toList();

                          if (docsAll.isEmpty) return _estadoVazio();

                          if (docs.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                'Nenhum documento encontrado.',
                                style: TextStyle(color: Colors.grey[700]),
                              ),
                            );
                          }

                          return Column(
                            children: List.generate(docs.length, (i) {
                              final docSnap = docs[i];
                              final data = docSnap.data();

                              final nomeOriginal = (data['nome'] ?? '')
                                  .toString();
                              final nomeExibicao = (data['nomeExibicao'] ?? '')
                                  .toString();

                              final tipo = (data['tipo'] ?? '').toString();
                              final url = (data['url'] ?? '').toString();
                              final storagePath = (data['storagePath'] ?? '')
                                  .toString();

                              final ext = _extensao(nomeOriginal);
                              final base =
                                  (nomeExibicao.trim().isEmpty
                                      ? _semExtensao(nomeOriginal)
                                      : nomeExibicao.trim()) +
                                  ext;

                              final criadoPor = (data['criadoPor'] ?? '')
                                  .toString();
                              final uid =
                                  FirebaseAuth.instance.currentUser?.uid ?? '';
                              final podeEditarEsse =
                                  widget.podeGerenciar && criadoPor == uid;

                              return AppAnimations.fadeSlide(
                                index: i,
                                child: _ArquivoCard(
                                  titulo: base.isEmpty ? 'Documento' : base,
                                  onTap: () {
                                    if (url.isEmpty) return;

                                    if (tipo == 'pdf') {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PdfViewerPage(
                                            url: url,
                                            titulo: base.isEmpty ? 'PDF' : base,
                                          ),
                                        ),
                                      );
                                    } else {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ImageViewerPage(
                                            url: url,
                                            titulo: base.isEmpty
                                                ? 'Imagem'
                                                : base,
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  mostrarEditar: podeEditarEsse,
                                  onEdit: () => _editarNomeArquivo(
                                    docId: docSnap.id,
                                    nomeAtualComExt: nomeOriginal,
                                    nomeExibicaoAtual:
                                        nomeExibicao.trim().isEmpty
                                        ? _semExtensao(nomeOriginal)
                                        : nomeExibicao,
                                  ),
                                  onDelete: widget.podeGerenciar
                                      ? () => _confirmarDelete(
                                          docId: docSnap.id,
                                          storagePath: storagePath,
                                        )
                                      : null,
                                ),
                              );
                            }),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _estadoVazio() {
    final isSindico = widget.podeGerenciar;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(60),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.insert_drive_file_outlined,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 12),
            Text(
              'Nenhum arquivo nesta subpasta',
              style: TextStyle(fontSize: 16, color: Colors.grey[800]),
            ),
            const SizedBox(height: 8),
            Text(
              isSindico
                  ? 'Use o botão “Adicionar PDF/Imagem” para enviar documentos aqui.\n\nDica: renomeie a subpasta por mês/ano (ex.: “02-2026”) para manter organizado.'
                  : 'Aguarde o síndico enviar documentos nesta subpasta.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], height: 1.35),
            ),
          ],
        ),
      ),
    );
  }

  // ================= UPLOAD =================

  void _mostrarOpcoesUpload(BuildContext context) {
    if (!_isSubpasta) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Envie documentos apenas dentro de uma subpasta.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BottomAction(
                icon: Icons.picture_as_pdf_rounded,
                title: 'Upload PDF',
                subtitle: 'Enviar arquivo PDF',
                onTap: () {
                  Navigator.pop(context);
                  _uploadPdf();
                },
              ),
              _BottomAction(
                icon: Icons.image_rounded,
                title: 'Upload Imagem',
                subtitle: 'Enviar imagem da galeria',
                onTap: () {
                  Navigator.pop(context);
                  _uploadImagem();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadPdf() async {
    if (!_isSubpasta) return;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result == null) return;

    final path = result.files.single.path;
    if (path == null) return;

    await _uploadArquivo(File(path), 'pdf');
  }

  Future<void> _uploadImagem() async {
    if (!_isSubpasta) return;

    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    await _uploadArquivo(File(image.path), 'imagem');
  }

  Future<void> _uploadArquivo(File file, String tipo) async {
    if (!_isSubpasta) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Envie documentos apenas dentro de uma subpasta.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    if (_enviando) return;
    setState(() => _enviando = true);

    try {
      final fileName = file.path.split('/').last;
      final nomeExibicao = _semExtensao(fileName);

      final base = 'documentos_condominio/${widget.cond}/${widget.pastaId}';
      final storagePath =
          '$base/subpastas/${widget.subpastaId}/arquivos/${DateTime.now().millisecondsSinceEpoch}_$fileName';

      final ref = FirebaseStorage.instance.ref(storagePath);

      final metadata = SettableMetadata(
        contentType: tipo == 'pdf' ? 'application/pdf' : 'image/*',
      );

      await ref.putFile(file, metadata);
      final url = await ref.getDownloadURL();

      await _arquivosRef.add({
        'nome': fileName,
        'nomeExibicao': nomeExibicao,
        'tipo': tipo,
        'url': url,
        'storagePath': storagePath,
        'criadoEm': FieldValue.serverTimestamp(),
        'criadoPor': FirebaseAuth.instance.currentUser?.uid ?? '',
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Documento enviado com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao enviar: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  // ================= DELETE =================

  Future<void> _confirmarDelete({
    required String docId,
    required String storagePath,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remover documento?'),
        content: const Text('Essa ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Remover'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await _deletarDocumento(docId: docId, storagePath: storagePath);
    }
  }

  Future<void> _deletarDocumento({
    required String docId,
    required String storagePath,
  }) async {
    try {
      if (storagePath.trim().isNotEmpty) {
        await FirebaseStorage.instance.ref(storagePath).delete();
      }
      await _arquivosRef.doc(docId).delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Documento removido.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao remover: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ================= SUBPASTA =================

  Future<void> _criarSubpasta() async {
    if (!widget.podeGerenciar) return;

    final tituloCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Criar subpasta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: tituloCtrl,
              maxLines: 1,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nome da subpasta'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: descCtrl,
              maxLines: 1, // ✅ 1 linha
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descrição (opcional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.create_new_folder_outlined),
            label: const Text('Criar'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    final titulo = tituloCtrl.text.trim();
    final desc = descCtrl.text.trim();
    if (titulo.isEmpty) return;

    try {
      await _subpastasRef.add({
        'titulo': titulo,
        'subtitulo': desc,
        'ativo': true,
        'ordem': 999,
        'criadoEm': FieldValue.serverTimestamp(),
        'criadoPor': FirebaseAuth.instance.currentUser?.uid ?? '',
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Subpasta criada com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao criar subpasta: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// ================= UI =================

class _SubpastaCard extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final Stream<int> countStream;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _SubpastaCard({
    required this.titulo,
    required this.subtitulo,
    required this.countStream,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.deepPurple.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.deepPurple.withOpacity(0.18),
                  ),
                ),
                child: const Icon(
                  Icons.folder_rounded,
                  color: Colors.deepPurple,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    if (subtitulo.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              StreamBuilder<int>(
                stream: countStream,
                builder: (_, snap) {
                  final count = snap.data ?? 0;
                  return _ContadorPill(
                    icon: Icons.description_rounded,
                    texto: '$count',
                  );
                },
              ),
              const SizedBox(width: 8),
              if (onDelete != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: onDelete,
                )
              else
                const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArquivoCard extends StatelessWidget {
  final String titulo;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  final bool mostrarEditar;
  final VoidCallback? onEdit;

  const _ArquivoCard({
    required this.titulo,
    required this.onTap,
    this.onDelete,
    this.mostrarEditar = false,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final isPdf = titulo.toLowerCase().endsWith('.pdf');
    final color = isPdf ? Colors.red : Colors.blue;
    final icon = isPdf ? Icons.picture_as_pdf_rounded : Icons.image_rounded;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withOpacity(0.18)),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo.isEmpty ? 'Documento' : titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Toque para abrir',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (mostrarEditar && onEdit != null) ...[
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'Renomear',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
              if (onDelete != null) ...[
                const SizedBox(width: 2),
                IconButton(
                  tooltip: 'Excluir',
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: onDelete,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _BottomAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.deepPurple.withOpacity(0.12),
        child: Icon(icon, color: Colors.deepPurple),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(subtitle),
      onTap: onTap,
    );
  }
}

class _ErroFirestore extends StatelessWidget {
  final String titulo;
  final String mensagem;
  final VoidCallback onTentarNovamente;

  const _ErroFirestore({
    required this.titulo,
    required this.mensagem,
    required this.onTentarNovamente,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              size: 56,
              color: Colors.orange[700],
            ),
            const SizedBox(height: 12),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              mensagem,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700),
              maxLines: 6,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: onTentarNovamente,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContadorPill extends StatelessWidget {
  final IconData? icon;
  final String texto;

  const _ContadorPill({this.icon, required this.texto});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon!, size: 14, color: Colors.black.withOpacity(0.75)),
            const SizedBox(width: 6),
          ],
          Text(
            texto,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
