import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/services/users_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import 'arquivos_pasta_condominio_page.dart';

class PastasDocumentosCondominioPage extends StatefulWidget {
  const PastasDocumentosCondominioPage({super.key});

  @override
  State<PastasDocumentosCondominioPage> createState() =>
      _PastasDocumentosCondominioPageState();
}

class _PastasDocumentosCondominioPageState
    extends State<PastasDocumentosCondominioPage> {
  bool _carregando = true;
  bool _isSindico = false;
  String _cond = '';

  // ================= BUSCA (PASTAS) =================
  final _buscaPastasCtrl = TextEditingController();
  String _qPastas = '';

  CollectionReference<Map<String, dynamic>> get _pastasRef => FirebaseFirestore
      .instance
      .collection('condominios')
      .doc(_cond)
      .collection('documentos_pastas');

  @override
  void initState() {
    super.initState();
    _init();

    _buscaPastasCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _buscaPastasCtrl.dispose();
    super.dispose();
  }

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

  Future<void> _init() async {
    final usuario = await UserService.buscarUsuarioAtual();
    if (!mounted) return;

    setState(() {
      _carregando = false;
      _isSindico = (usuario?.role == 'sindico');
      _cond = usuario?.cond ?? '';
    });
  }

  // ⚠️ Se você usa subpastas agora, esse contador pode estar apontando pra coleção errada.
  // Mantive do jeito que você mandou.
  Stream<int> _countSubpastas(String pastaId) {
    return _pastasRef
        .doc(pastaId)
        .collection('subpastas')
        .where('ativo', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.size);
  }

  Future<void> _criarPasta() async {
    if (!_isSindico) return;

    final tituloCtrl = TextEditingController();
    final subtituloCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Criar pasta'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              maxLines: 1,
              maxLength: 20,
              controller: tituloCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nome da pasta'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: subtituloCtrl,
              maxLines: 1,
              maxLength: 24,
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
    final subtitulo = subtituloCtrl.text.trim();
    if (titulo.isEmpty) return;

    await _pastasRef.add({
      'titulo': titulo,
      'subtitulo': subtitulo.isEmpty ? 'Pasta do condomínio' : subtitulo,
      'ativo': true,
      'ordem': 999,
      'criadoEm': FieldValue.serverTimestamp(),
      'criadoPor': FirebaseAuth.instance.currentUser?.uid ?? '',
    });
  }

  Future<void> _excluirPasta({
    required String pastaId,
    required String titulo,
  }) async {
    if (!_isSindico) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir pasta?'),
        content: Text(
          'A pasta “$titulo” será ocultada.\n'
          'Os arquivos não serão apagados (segurança).',
        ),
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

    await _pastasRef.doc(pastaId).set({
      'ativo': false,
      'excluidoEm': FieldValue.serverTimestamp(),
      'excluidoPor': FirebaseAuth.instance.currentUser?.uid ?? '',
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando) {
      return const Scaffold(
        backgroundColor: Color(0xFFF6F7FB),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_cond.trim().isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF6F7FB),
        appBar: AppBarPadrao(
          titleWidget: const Text('Documentos do Condomínio'),
        ),
        body: const Center(child: Text('Condomínio não encontrado.')),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBarPadrao(titleWidget: const Text('Documentos do Condomínio')),
      floatingActionButton: _isSindico
          ? FloatingActionButton.extended(
              onPressed: _criarPasta,
              icon: const Icon(Icons.create_new_folder_outlined),
              label: const Text('Criar pasta'),
            )
          : null,
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _pastasRef
              .where('ativo', isEqualTo: true)
              .orderBy('ordem')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text(snapshot.error.toString()));
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final docsAll = snapshot.data?.docs ?? const [];

            // ✅ filtro de pastas (por titulo/subtitulo)
            final docs = _qPastas.isEmpty
                ? docsAll
                : docsAll.where((d) {
                    final data = d.data();
                    final t = (data['titulo'] ?? '').toString().toLowerCase();
                    final s = (data['subtitulo'] ?? '')
                        .toString()
                        .toLowerCase();
                    return t.contains(_qPastas) || s.contains(_qPastas);
                  }).toList();

            if (docsAll.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.folder_open_rounded,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Nenhuma pasta criada',
                        style: TextStyle(fontSize: 16, color: Colors.grey[800]),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isSindico
                            ? 'Crie uma pasta (ex.: “Financeiro”, “Atas”, “Contratos”).\nDepois, dentro dela, crie subpastas para organizar os arquivos.'
                            : 'Aguarde o síndico criar as pastas e enviar documentos.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey[600], height: 1.35),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                // ✅ BUSCADOR DE PASTAS
                _campoBusca(
                  controller: _buscaPastasCtrl,
                  hint: 'Buscar pasta...',
                  onChanged: (v) => setState(() {
                    _qPastas = v.trim().toLowerCase();
                  }),
                ),
                const SizedBox(height: 12),

                const Text(
                  'Pastas',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                const SizedBox(height: 10),

                if (_isSindico) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.deepPurple.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.deepPurple.withOpacity(0.12),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: Colors.deepPurple.withOpacity(0.9),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Dica: para enviar arquivos, entre na pasta e crie uma subpasta (ex.: “2026”, “Fevereiro”, “Relatórios”).',
                            style: TextStyle(
                              color: Colors.grey[800],
                              height: 1.25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                if (docs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Nenhuma pasta encontrada.',
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                  )
                else
                  ...List.generate(docs.length, (i) {
                    final d = docs[i];
                    final data = d.data();

                    final pastaId = d.id;
                    final titulo = (data['titulo'] ?? 'Pasta').toString();
                    final subtitulo = (data['subtitulo'] ?? '').toString();

                    return AppAnimations.fadeSlide(
                      index: i,
                      child: _PastaCard(
                        titulo: titulo,
                        subtitulo: subtitulo,
                        countStream: _countSubpastas(pastaId),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ArquivosPastaCondominioPage(
                                cond: _cond,
                                pastaId: pastaId,
                                tituloPasta: titulo,
                                podeGerenciar: _isSindico,
                              ),
                            ),
                          );
                        },
                        onDelete: _isSindico
                            ? () => _excluirPasta(
                                pastaId: pastaId,
                                titulo: titulo,
                              )
                            : null,
                      ),
                    );
                  }),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PastaCard extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final Stream<int> countStream;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _PastaCard({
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
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitulo,
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              StreamBuilder<int>(
                stream: countStream,
                builder: (_, snap) {
                  final count = snap.data ?? 0;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$count',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
              if (onDelete != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: onDelete,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
