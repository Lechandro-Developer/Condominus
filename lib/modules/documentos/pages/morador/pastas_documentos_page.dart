import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../../../../models/users_model.dart';
import 'documentos_morador_page.dart';

class PastasDocumentosPage extends StatefulWidget {
  final UsersModel user;

  const PastasDocumentosPage({super.key, required this.user});

  @override
  State<PastasDocumentosPage> createState() => _PastasDocumentosPageState();
}

class _PastasDocumentosPageState extends State<PastasDocumentosPage> {
  bool _podeGerenciar = false;

  CollectionReference<Map<String, dynamic>> get _pastasRef => FirebaseFirestore
      .instance
      .collection('users')
      .doc(widget.user.id)
      .collection('documentos');

  @override
  void initState() {
    super.initState();
    _carregarPermissao();
    _garantirPastasPadraoSeNaoExistirem();
  }

  Future<void> _carregarPermissao() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(u.uid)
        .get();
    final data = doc.data() ?? {};

    final role = (data['role'] ?? '').toString();
    final cond = (data['cond'] ?? '').toString();
    final moradorCond = (widget.user.cond).toString();

    if (!mounted) return;
    setState(() {
      _podeGerenciar =
          role == 'sindico' && cond.isNotEmpty && cond == moradorCond;
    });
  }

  /// Cria as 3 pastas "padrão" UMA VEZ, mas elas continuam sendo subPastas (dinâmicas)
  Future<void> _garantirPastasPadraoSeNaoExistirem() async {
    final snap = await _pastasRef.limit(1).get();
    if (snap.docs.isNotEmpty) return;

    final batch = FirebaseFirestore.instance.batch();

    void addPasta(
      String id,
      String titulo,
      String subtitulo,
      int ordem,
      IconData? icon,
    ) {
      batch.set(_pastasRef.doc(id), {
        'titulo': titulo,
        'subtitulo': subtitulo,
        'ordem': ordem,
        'ativo': true,
        'criadoEm': FieldValue.serverTimestamp(),
        'criadoPor': FirebaseAuth.instance.currentUser?.uid ?? '',
      }, SetOptions(merge: true));
    }

    addPasta(
      'financeiros',
      'Financeiros',
      'Boletos, taxas e comprovantes',
      1,
      null,
    );
    addPasta('contratos', 'Contratos', 'Acordos, termos e documentos', 2, null);
    addPasta('multas', 'Multas', 'Notificações e registros', 3, null);

    await batch.commit();
  }

  Stream<int> _countArquivos(String pastaId) {
    return _pastasRef
        .doc(pastaId)
        .collection('arquivos')
        .snapshots()
        .map((snap) => snap.size);
  }

  Future<void> _abrirCriarPasta() async {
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
              controller: tituloCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nome da pasta'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: subtituloCtrl,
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
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Criar'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    final titulo = tituloCtrl.text.trim();
    final subtitulo = subtituloCtrl.text.trim();

    if (titulo.isEmpty) return;

    // cria um id seguro (sem espaços) - simples e efetivo
    final idBase = titulo
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    final docRef = _pastasRef.doc(); // id aleatório evita colisão
    await docRef.set({
      'titulo': titulo,
      'subtitulo': subtitulo.isEmpty ? 'Pasta criada pelo síndico' : subtitulo,
      'slug': idBase,
      'ativo': true,
      'ordem': 999,
      'criadoEm': FieldValue.serverTimestamp(),
      'criadoPor': FirebaseAuth.instance.currentUser?.uid ?? '',
    });
  }

  Future<void> _confirmarExcluirPasta({
    required String pastaId,
    required String titulo,
  }) async {
    // ⚠️ Firestore não deleta subcoleção automaticamente.
    // A gente vai “desativar” a pasta (soft delete), assim não perde arquivos.
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir pasta?'),
        content: Text(
          'A pasta “$titulo” será ocultada, mas os arquivos não serão apagados.\n\n'
          'Se quiser apagar tudo mesmo, aí precisa fazer uma rotina de limpeza.',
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
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBarPadrao(titleWidget: Text('Pastas • ${widget.user.nome}')),
      floatingActionButton: _podeGerenciar
          ? FloatingActionButton.extended(
              onPressed: _abrirCriarPasta,
              icon: const Icon(Icons.create_new_folder_outlined),
              label: const Text('Criar pasta'),
            )
          : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAnimations.fadeSlide(
                index: 0,
                beginOffset: const Offset(0, 0.08),
                child: _HeroInfo(
                  nome: widget.user.nome,
                  apartamento: widget.user.apartamento,
                ),
              ),
              const SizedBox(height: 14),

              Expanded(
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

                    final docs = snapshot.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return Center(
                        child: Text(
                          _podeGerenciar
                              ? 'Nenhuma pasta criada.\nToque em “Criar pasta”.'
                              : 'Nenhuma pasta disponível.',
                          textAlign: TextAlign.center,
                        ),
                      );
                    }

                    return AppAnimations.animatedList(
                      padding: EdgeInsets.zero,
                      itemCount: docs.length,
                      itemBuilder: (_, i) {
                        final d = docs[i];
                        final data = d.data();

                        final pastaId = d.id;
                        final titulo = (data['titulo'] ?? 'Pasta').toString();
                        final subtitulo = (data['subtitulo'] ?? '').toString();

                        return AppAnimations.fadeSlide(
                          index: i + 1,
                          child: _PastaCardDinamica(
                            titulo: titulo,
                            subtitulo: subtitulo,
                            countStream: _countArquivos(pastaId),
                            podeExcluir: _podeGerenciar,
                            onExcluir: () => _confirmarExcluirPasta(
                              pastaId: pastaId,
                              titulo: titulo,
                            ),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => DocumentosMoradorPage(
                                    morador: widget.user,
                                    pasta: pastaId,
                                    tituloPasta: titulo,
                                  ),
                                ),
                              );
                            },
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
      ),
    );
  }
}

// ================= UI =================

class _HeroInfo extends StatelessWidget {
  final String nome;
  final String? apartamento;

  const _HeroInfo({required this.nome, this.apartamento});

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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: Colors.deepPurple.withOpacity(0.12),
            child: const Icon(Icons.person_outline, color: Colors.deepPurple),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nome,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  apartamento == null || apartamento!.isEmpty
                      ? 'Apartamento não informado'
                      : 'Apto $apartamento',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PastaCardDinamica extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final Stream<int> countStream;
  final VoidCallback onTap;

  final bool podeExcluir;
  final VoidCallback onExcluir;

  const _PastaCardDinamica({
    required this.titulo,
    required this.subtitulo,
    required this.countStream,
    required this.onTap,
    required this.podeExcluir,
    required this.onExcluir,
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
              if (podeExcluir)
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: onExcluir,
                )
              else
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
