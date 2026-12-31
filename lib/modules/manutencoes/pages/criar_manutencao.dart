import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:projeto_condomin/modules/manutencoes/models/manutencao_model.dart';
import 'package:projeto_condomin/modules/manutencoes/services/manutencao_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class CriarManutencaoPage extends StatefulWidget {
  const CriarManutencaoPage({super.key});

  @override
  State<CriarManutencaoPage> createState() => _CriarManutencaoPageState();
}

class _CriarManutencaoPageState extends State<CriarManutencaoPage> {
  static const int _maxImagemMB = 5;

  final _formKey = GlobalKey<FormState>();

  bool _uploadando = false;
  double _progressoUpload = 0.0;

  String prioridade = 'Média';
  String status = 'Em andamento';
  DateTime? _dataExecucao;

  final ImagePicker _picker = ImagePicker();
  final List<File> _imagens = [];

  final _tituloController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _localController = TextEditingController();
  final _responsavelController = TextEditingController();
  final _observacoesController = TextEditingController();

  bool _salvando = false;

  @override
  void dispose() {
    _tituloController.dispose();
    _descricaoController.dispose();
    _localController.dispose();
    _responsavelController.dispose();
    _observacoesController.dispose();
    super.dispose();
  }

  InputDecoration _inputDeco(String label, {String? hint, Widget? prefixIcon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: const Color(0xFFF6F7FB),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.deepPurple, width: 1.4),
      ),
    );
  }

  Future<void> _adicionarImagem() async {
    if (_uploadando) return;

    final XFile? imagem = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (imagem == null) return;

    final file = File(imagem.path);
    final tamanhoMB = await file.length() / (1024 * 1024);

    if (tamanhoMB > _maxImagemMB) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Imagem maior que $_maxImagemMB MB'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _imagens.add(file));
  }

  void _removerImagem(int index) {
    if (_uploadando) return;
    setState(() => _imagens.removeAt(index));
  }

  Future<List<String>> _uploadImagens(String cond) async {
    final user = FirebaseAuth.instance.currentUser!;
    final List<String> urls = [];

    setState(() {
      _uploadando = true;
      _progressoUpload = 0;
    });

    for (final file in _imagens) {
      final fileName = path.basename(file.path);

      final ref = FirebaseStorage.instance.ref().child(
        'manutencoes/$cond/${user.uid}/${DateTime.now().millisecondsSinceEpoch}_$fileName',
      );

      final uploadTask = ref.putFile(file);

      uploadTask.snapshotEvents.listen((event) {
        final total = event.totalBytes == 0 ? 1 : event.totalBytes;
        if (!mounted) return;
        setState(() {
          _progressoUpload = event.bytesTransferred / total;
        });
      });

      final snapshot = await uploadTask;
      final url = await snapshot.ref.getDownloadURL();
      urls.add(url);
    }

    if (!mounted) return urls;

    setState(() {
      _uploadando = false;
      _progressoUpload = 0;
    });

    return urls;
  }

  Future<void> _salvarManutencao() async {
    if (_salvando || _uploadando) return;
    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) return;

    setState(() => _salvando = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Usuário não autenticado.');

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final cond = (userDoc.data()?['cond'] ?? '').toString().trim();
      if (cond.isEmpty) throw Exception('Condomínio não encontrado.');

      List<String> fotosUrls = [];
      if (_imagens.isNotEmpty) {
        fotosUrls = await _uploadImagens(cond);
      }

      final manutencao = ManutencaoModel(
        id: '',
        titulo: _tituloController.text.trim(),
        descricao: _descricaoController.text.trim(),
        local: _localController.text.trim(),
        prioridade: prioridade,
        status: status,
        responsavel: _responsavelController.text.trim(),
        observacoes: _observacoesController.text.trim(),
        fotoAntes: fotosUrls,
        fotoDepois: const [],
        cond: cond,
        criadoEm: DateTime.now(),
        tipo: 'corretiva',
        lembreteAtivo: false,
        execucoesPreventivas: const [],
        ultimaExecucaoEm: _dataExecucao,
      );

      await ManutencaoService.criarManutencao(manutencao);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Manutenção criada com sucesso'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao salvar: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6FA),
        appBar: const AppBarPadrao(titleWidget: Text('Nova Manutenção')),
        body: SafeArea(
          child: Stack(
            children: [
              Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
                  children: [
                    AppAnimations.fadeSlide(
                      index: 0,
                      beginOffset: const Offset(0, 0.08),
                      child: const _Header(
                        title: 'Abrir manutenção',
                        subtitle:
                            'Registre o problema e acompanhe o andamento.',
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppAnimations.fadeSlide(
                      index: 1,
                      beginOffset: const Offset(0, 0.08),
                      child: _SectionCard(
                        title: 'Informações principais',
                        icon: Icons.build_outlined,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _tituloController,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDeco(
                                'Título *',
                                hint: 'Ex: Vazamento no corredor',
                                prefixIcon: const Icon(Icons.title_rounded),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Campo obrigatório'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _descricaoController,
                              maxLines: 4,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
                              decoration: _inputDeco(
                                'Descrição *',
                                hint: 'Descreva o problema...',
                                prefixIcon: const Icon(
                                  Icons.description_outlined,
                                ),
                              ).copyWith(alignLabelWithHint: true),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Campo obrigatório'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _localController,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDeco(
                                'Local *',
                                hint: 'Ex: Bloco A, Hall de entrada',
                                prefixIcon: const Icon(Icons.place_outlined),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Campo obrigatório'
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppAnimations.fadeSlide(
                      index: 2,
                      beginOffset: const Offset(0, 0.08),
                      child: _SectionCard(
                        title: 'Detalhes',
                        icon: Icons.tune_rounded,
                        child: Column(
                          children: [
                            DropdownButtonFormField<String>(
                              initialValue: prioridade,
                              decoration: _inputDeco(
                                'Prioridade',
                                prefixIcon: const Icon(
                                  Icons.priority_high_rounded,
                                ),
                              ),
                              items: const ['Baixa', 'Média', 'Alta']
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => prioridade = v);
                              },
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: status,
                              decoration: _inputDeco(
                                'Status',
                                prefixIcon: const Icon(Icons.autorenew_rounded),
                              ),
                              items: const ['Em andamento', 'Concluída']
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setState(() => status = v);
                              },
                            ),
                            const SizedBox(height: 12),
                              InkWell(
                                onTap: () async {
                                  final data = await showDatePicker(
                                    context: context,
                                    initialDate: _dataExecucao ?? DateTime.now(),
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime.now(),
                                  );

                                  if (data != null) {
                                    setState(() {
                                      _dataExecucao = DateTime(
                                        data.year,
                                        data.month,
                                        data.day,
                                        12, // evita bug de 1 dia antes
                                      );
                                    });
                                  }
                                },
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF6F7FB),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: Colors.black.withOpacity(0.08)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.calendar_today),
                                      const SizedBox(width: 10),
                                      Text(
                                        _dataExecucao == null
                                            ? 'Selecionar data de execução'
                                            : 'Executado em: ${_dataExecucao!.day}/${_dataExecucao!.month}/${_dataExecucao!.year}',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _responsavelController,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDeco(
                                'Responsável *',
                                hint: 'Ex: João (terceirizado)',
                                prefixIcon: const Icon(
                                  Icons.person_outline_rounded,
                                ),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Campo obrigatório'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _observacoesController,
                              maxLines: 3,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
                              decoration: _inputDeco(
                                'Observações',
                                hint: 'Opcional',
                                prefixIcon: const Icon(Icons.notes_rounded),
                              ).copyWith(alignLabelWithHint: true),
                            ),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Observações são opcionais.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppAnimations.fadeSlide(
                      index: 3,
                      beginOffset: const Offset(0, 0.08),
                      child: _SectionCard(
                        title: 'Fotos',
                        icon: Icons.photo_library_outlined,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _uploadando
                                    ? null
                                    : _adicionarImagem,
                                icon: const Icon(
                                  Icons.add_photo_alternate_rounded,
                                ),
                                label: const Text('Adicionar imagens'),
                              ),
                            ),
                            if (_uploadando) ...[
                              const SizedBox(height: 10),
                              LinearProgressIndicator(
                                value: _progressoUpload <= 0
                                    ? null
                                    : _progressoUpload,
                              ),
                            ],
                            const SizedBox(height: 12),
                            if (_imagens.isEmpty)
                              Text(
                                'Nenhuma imagem adicionada',
                                style: TextStyle(color: Colors.grey.shade600),
                              )
                            else
                              SizedBox(
                                height: 118,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _imagens.length,
                                  itemBuilder: (context, index) {
                                    return AppAnimations.fadeSlide(
                                      index: index,
                                      beginOffset: const Offset(0.1, 0),
                                      child: _Thumb(
                                        file: _imagens[index],
                                        onRemove: () => _removerImagem(index),
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: (_salvando || _uploadando)
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_rounded),
                      label: Text(
                        (_salvando || _uploadando)
                            ? 'Salvando...'
                            : 'Salvar manutenção',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: (_salvando || _uploadando)
                          ? null
                          : _salvarManutencao,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  final String subtitle;

  const _Header({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: Colors.deepPurple.withOpacity(0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.build_rounded, color: Colors.deepPurple),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: Colors.grey.shade700,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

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
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Colors.grey.shade700),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  final File file;
  final VoidCallback onRemove;

  const _Thumb({required this.file, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          margin: const EdgeInsets.only(right: 10),
          width: 118,
          height: 118,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            image: DecorationImage(image: FileImage(file), fit: BoxFit.cover),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
          ),
        ),
        Positioned(
          top: 8,
          right: 16,
          child: GestureDetector(
            onTap: onRemove,
            child: const CircleAvatar(
              radius: 14,
              backgroundColor: Colors.black54,
              child: Icon(Icons.close_rounded, size: 16, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}
