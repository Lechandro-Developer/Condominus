import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:projeto_condomin/modules/achados_perdidos/services/achados_storage.dart';

import '../../../shared/widgets/app_animations.dart';
import '../../../shared/widgets/app_bar_padrao.dart';
import '../services/achados_service.dart';

class CriarAchadoPage extends StatefulWidget {
  final String cond;
  const CriarAchadoPage({super.key, required this.cond});

  @override
  State<CriarAchadoPage> createState() => _CriarAchadoPageState();
}

class _CriarAchadoPageState extends State<CriarAchadoPage> {
  final _titulo = TextEditingController();
  final _desc = TextEditingController();
  final _local = TextEditingController();

  bool _salvando = false;

  Uint8List? _imgBytes;
  String? _imgName;

  @override
  void dispose() {
    _titulo.dispose();
    _desc.dispose();
    _local.dispose();
    super.dispose();
  }

  Future<void> _pickImagem() async {
    try {
      // Web/Desktop: FilePicker é mais estável
      if (kIsWeb) {
        final res = await FilePicker.platform.pickFiles(
          type: FileType.image,
          withData: true,
          allowMultiple: false,
        );
        if (res == null || res.files.isEmpty) return;

        final f = res.files.first;
        if (f.bytes == null) return;

        setState(() {
          _imgBytes = f.bytes!;
          _imgName = f.name;
        });
        return;
      }

      // Mobile: ImagePicker
      final picker = ImagePicker();
      final x = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (x == null) return;

      final bytes = await x.readAsBytes();
      setState(() {
        _imgBytes = bytes;
        _imgName = x.name;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível selecionar a foto.')),
      );
    }
  }

  void _removerImagem() {
    setState(() {
      _imgBytes = null;
      _imgName = null;
    });
  }

  Future<void> _salvar() async {
    final t = _titulo.text.trim();
    final d = _desc.text.trim();
    final l = _local.text.trim();

    if (t.isEmpty || d.isEmpty || l.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha título, descrição e local.')),
      );
      return;
    }

    setState(() => _salvando = true);

    try {
      String? url;

      // 1) upload (se tiver foto)
      if (_imgBytes != null) {
        url = await AchadosStorageService.uploadImagemAchado(
          cond: widget.cond,
          bytes: _imgBytes!,
          fileName: _imgName,
        );
      }

      // 2) cria registro
      await AchadosService.criarAchado(
        cond: widget.cond,
        titulo: t,
        descricao: d,
        local: l,
        imagemUrl: url,
      );

      if (!mounted) return;
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Erro ao registrar item.')));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBarPadrao(titulo: 'Registrar item'),
      body: AppAnimations.fadeSlide(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            children: [
              _card(
                title: 'Informações do item',
                child: Column(
                  children: [
                    _field(_titulo, 'Título', Icons.inventory_2_rounded),
                    const SizedBox(height: 12),
                    _field(_local, 'Local encontrado', Icons.place_rounded),
                    const SizedBox(height: 12),
                    _field(
                      _desc,
                      'Descrição',
                      Icons.notes_rounded,
                      maxLines: 4,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              _card(
                title: 'Foto (opcional)',
                child: Column(
                  children: [
                    if (_imgBytes == null)
                      Row(
                        children: [
                          Container(
                            width: 58,
                            height: 54,
                            decoration: BoxDecoration(
                              color: Colors.deepPurple.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              Icons.photo_camera_rounded,
                              color: Colors.deepPurple.withOpacity(0.85),
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Selecione uma foto para facilitar a identificação.',
                              style: TextStyle(
                                color: Colors.black.withOpacity(0.65),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: _pickImagem,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                            ),
                            child: const Text(
                              'Selecionar',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  color: Colors.deepPurple.withOpacity(0.06),
                                  child: Image.memory(
                                    _imgBytes!,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _imgName ?? 'foto selecionada',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.black.withOpacity(0.72),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _pickImagem,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Trocar'),
                              ),
                              TextButton.icon(
                                onPressed: _removerImagem,
                                icon: const Icon(Icons.delete_outline_rounded),
                                label: const Text('Remover'),
                              ),
                            ],
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              // espaço pra não ficar colado no botão
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),

      // botão inferior premium
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(color: Colors.black.withOpacity(0.08)),
            ),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _salvando ? null : _salvar,
              icon: _salvando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                _salvando ? 'Salvando...' : 'Registrar item',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.07)),
        boxShadow: [
          BoxShadow(
            blurRadius: 18,
            offset: const Offset(0, 8),
            color: Colors.black.withOpacity(0.05),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label,
    IconData icon, {
    int maxLines = 1,
  }) {
    return TextField(
      controller: c,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.deepPurple.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
