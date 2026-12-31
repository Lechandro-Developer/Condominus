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

import '../../../../models/users_model.dart';

class DocumentosMoradorPage extends StatefulWidget {
  final UsersModel morador;
  final String pasta; // 'financeiros' | 'contratos' | 'multas'
  final String tituloPasta;

  const DocumentosMoradorPage({
    super.key,
    required this.morador,
    required this.pasta,
    required this.tituloPasta,
  });

  @override
  State<DocumentosMoradorPage> createState() => _DocumentosMoradorPageState();
}

class _DocumentosMoradorPageState extends State<DocumentosMoradorPage> {
  bool _enviando = false;

  /// Só libera ações se for síndico e do mesmo condomínio do morador
  bool _podeGerenciar = false;

  CollectionReference<Map<String, dynamic>> get _arquivosRef =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(widget.morador.id)
          .collection('documentos')
          .doc(widget.pasta)
          .collection('arquivos');

  @override
  void initState() {
    super.initState();
    _carregarPermissao();
  }

  Future<void> _carregarPermissao() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final data = doc.data() ?? {};
    final role = (data['role'] ?? '').toString();
    final cond = (data['cond'] ?? '').toString();

    // usuário alvo (morador) também tem cond
    final moradorCond = (widget.morador.cond).toString();

    if (!mounted) return;
    setState(() {
      _podeGerenciar =
          role == 'sindico' && cond.isNotEmpty && cond == moradorCond;
    });
  }

  @override
  Widget build(BuildContext context) {
    final titulo = '  ${widget.morador.nome}';

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBarPadrao(titleWidget: Text(titulo)),
      floatingActionButton: _podeGerenciar
          ? FloatingActionButton.extended(
              icon: _enviando
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_rounded),
              label: Text(_enviando ? 'Enviando...' : 'Adicionar'),
              onPressed: _enviando ? null : () => _mostrarOpcoesUpload(context),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            AppAnimations.fadeSlide(
              index: 0,
              beginOffset: const Offset(0, 0.08),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: _InfoCard(
                  titulo: widget.tituloPasta,
                  subtitulo: _podeGerenciar
                      ? 'Você pode enviar PDFs e imagens.'
                      : 'Apenas visualização.',
                ),
              ),
            ),

            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data?.docs ?? const [];
                  if (docs.isEmpty) return _estadoVazio();

                  return AppAnimations.animatedList(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: docs.length,
                    itemBuilder: (_, i) {
                      final snap = docs[i];
                      final data = snap.data();

                      final nome = (data['nome'] ?? '').toString();
                      final tipo = (data['tipo'] ?? '')
                          .toString(); // pdf | imagem
                      final url = (data['url'] ?? '').toString();
                      final storagePath = (data['storagePath'] ?? '')
                          .toString();

                      return AppAnimations.fadeSlide(
                        index: i,
                        child: _ArquivoCard(
                          nome: nome,
                          tipo: tipo,
                          onTap: () {
                            if (url.isEmpty) return;

                            if (tipo == 'pdf') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => PdfViewerPage(
                                    url: url,
                                    titulo: nome.isEmpty ? 'PDF' : nome,
                                  ),
                                ),
                              );
                            } else {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ImageViewerPage(
                                    url: url,
                                    titulo: nome.isEmpty ? 'Imagem' : nome,
                                  ),
                                ),
                              );
                            }
                          },
                          onDelete: _podeGerenciar
                              ? () => _confirmarDelete(
                                  docId: snap.id,
                                  storagePath: storagePath,
                                )
                              : null,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _estadoVazio() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_open_rounded, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text(
              'Nenhum documento enviado',
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),
            const SizedBox(height: 6),
            Text(
              _podeGerenciar
                  ? 'Toque em “Adicionar” para enviar PDF ou imagem.'
                  : 'Aguarde o síndico enviar documentos.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  // ================= UPLOAD =================

  void _mostrarOpcoesUpload(BuildContext context) {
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
                  print('BUCKET: ${FirebaseStorage.instance.ref().bucket}');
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
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    await _uploadArquivo(File(image.path), 'imagem');
  }

  Future<void> _uploadArquivo(File file, String tipo) async {
    if (_enviando) return;

    setState(() => _enviando = true);

    try {
      final fileName = file.path.split('/').last;

      final storagePath =
          'documentos/${widget.morador.id}/${widget.pasta}/${DateTime.now().millisecondsSinceEpoch}_$fileName';

      final ref = FirebaseStorage.instance.ref(storagePath);

      final metadata = SettableMetadata(
        contentType: tipo == 'pdf' ? 'application/pdf' : 'image/*',
      );

      await ref.putFile(file, metadata);

      final url = await ref.getDownloadURL();

      await _arquivosRef.add({
        'nome': fileName,
        'tipo': tipo, // pdf | imagem
        'url': url,
        'storagePath': storagePath,
        'criadoEm': FieldValue.serverTimestamp(),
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
}

// ================= UI =================

class _InfoCard extends StatelessWidget {
  final String titulo;
  final String subtitulo;

  const _InfoCard({required this.titulo, required this.subtitulo});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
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
              border: Border.all(color: Colors.deepPurple.withOpacity(0.18)),
            ),
            child: const Icon(Icons.folder_rounded, color: Colors.deepPurple),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 3),
                Text(subtitulo, style: TextStyle(color: Colors.grey.shade700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ArquivoCard extends StatelessWidget {
  final String nome;
  final String tipo;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _ArquivoCard({
    required this.nome,
    required this.tipo,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPdf = tipo == 'pdf';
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
                child: Text(
                  nome.isEmpty ? 'Documento' : nome,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (onDelete != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: onDelete,
                ),
              ] else ...[
                const SizedBox(width: 8),
                const Icon(Icons.open_in_new_rounded, color: Colors.grey),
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
