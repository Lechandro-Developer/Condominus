import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class FinalizarManutencaoPage extends StatefulWidget {
  final String manutencaoId;

  const FinalizarManutencaoPage({super.key, required this.manutencaoId});

  @override
  State<FinalizarManutencaoPage> createState() =>
      _FinalizarManutencaoPageState();
}

class _FinalizarManutencaoPageState extends State<FinalizarManutencaoPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController observacoesController = TextEditingController();

  bool _uploadando = false;
  double _progressoUpload = 0.0;

  static const int _maxImagemMB = 5;

  final ImagePicker _picker = ImagePicker();
  final List<File> fotoDepois = [];

  String _tituloManutencao = 'Finalizar Manutenção';
  bool _salvando = false;
  bool _isPreventiva = false;
  bool _lembreteAtivo = false;
  int _recorrenciaValor = 1;
  String _recorrenciaUnidade = 'meses';

  @override
  void initState() {
    super.initState();
    _carregarTitulo();
  }

  @override
  void dispose() {
    observacoesController.dispose();
    super.dispose();
  }

  Future<void> _carregarTitulo() async {
    final doc = await FirebaseFirestore.instance
        .collection('manutencao')
        .doc(widget.manutencaoId)
        .get();

    if (!mounted) return;

    if (doc.exists) {
      final data = doc.data() ?? {};
      setState(() {
        _tituloManutencao = (data['titulo'] ?? '').toString();
        _isPreventiva =
            (data['tipo'] ?? 'corretiva').toString() == 'preventiva';
        _lembreteAtivo = data['lembreteAtivo'] == true;
        _recorrenciaValor = (data['recorrenciaValor'] ?? 1) is int
            ? (data['recorrenciaValor'] ?? 1) as int
            : 1;
        _recorrenciaUnidade = (data['recorrenciaUnidade'] ?? 'meses')
            .toString();
      });
    }
  }

  DateTime _somarRecorrencia({
    required DateTime base,
    required int valor,
    required String unidade,
  }) {
    switch (unidade.toLowerCase()) {
      case 'dias':
        return base.add(Duration(days: valor));
      case 'semanas':
        return base.add(Duration(days: valor * 7));
      case 'meses':
        return DateTime(
          base.year,
          base.month + valor,
          base.day,
          base.hour,
          base.minute,
          base.second,
          base.millisecond,
          base.microsecond,
        );
      case 'trimestres':
        return DateTime(
          base.year,
          base.month + (valor * 3),
          base.day,
          base.hour,
          base.minute,
          base.second,
          base.millisecond,
          base.microsecond,
        );
      case 'anos':
        return DateTime(
          base.year + valor,
          base.month,
          base.day,
          base.hour,
          base.minute,
          base.second,
          base.millisecond,
          base.microsecond,
        );
      default:
        return base.add(Duration(days: valor));
    }
  }

  DateTime _calcularProximoLembreteBaseFixa({
    required DateTime dataBase,
    required int valor,
    required String unidade,
    required DateTime agora,
    DateTime? lembreteAtual,
  }) {
    DateTime proximo = dataBase;

    while (!proximo.isAfter(agora) ||
        (lembreteAtual != null && !proximo.isAfter(lembreteAtual))) {
      proximo = _somarRecorrencia(
        base: proximo,
        valor: valor,
        unidade: unidade,
      );
    }

    return proximo;
  }

  Future<List<String>> _uploadFotosDepois(String manutencaoId) async {
    final storage = FirebaseStorage.instance;
    final List<String> urls = [];

    setState(() {
      _uploadando = true;
      _progressoUpload = 0;
    });

    for (int i = 0; i < fotoDepois.length; i++) {
      final file = fotoDepois[i];
      final fileName = path.basename(file.path);

      final ref = storage.ref(
        'manutencoes/$manutencaoId/execucoes/${DateTime.now().millisecondsSinceEpoch}_$fileName',
      );

      final uploadTask = ref.putFile(file);

      uploadTask.snapshotEvents.listen((event) {
        if (!mounted) return;
        setState(() {
          _progressoUpload = event.totalBytes == 0
              ? 0
              : event.bytesTransferred / event.totalBytes;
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

  Future<void> _adicionarFoto() async {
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

    setState(() => fotoDepois.add(file));
  }

  Future<void> _finalizarManutencao() async {
    if (_salvando) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _salvando = true);

    try {
      List<String> fotoDepoisUrls = [];
      if (fotoDepois.isNotEmpty) {
        fotoDepoisUrls = await _uploadFotosDepois(widget.manutencaoId);
      }

      final docRef = FirebaseFirestore.instance
          .collection('manutencao')
          .doc(widget.manutencaoId);

      final snap = await docRef.get();
      final dataAtual = snap.data() ?? {};

      final tipo = (dataAtual['tipo'] ?? 'corretiva').toString();
      final agora = DateTime.now();

      final execucoes = List<Map<String, dynamic>>.from(
        dataAtual['execucoesPreventivas'] ?? const [],
      );

      Map<String, dynamic> update = {
        'observacoes': observacoesController.text.trim(),
        'fotoDepois': fotoDepoisUrls,
        'atualizadoEm': FieldValue.serverTimestamp(),
      };

      if (tipo == 'preventiva') {
        DateTime? novoProximo;

        if (_lembreteAtivo) {
          final dataBaseTs = dataAtual['dataBasePreventiva'];
          final proximoAtualTs = dataAtual['proximoLembreteEm'];

          final dataBase = dataBaseTs is Timestamp
              ? dataBaseTs.toDate()
              : agora;

          final proximoAtual = proximoAtualTs is Timestamp
              ? proximoAtualTs.toDate()
              : null;

          novoProximo = _calcularProximoLembreteBaseFixa(
            dataBase: dataBase,
            valor: _recorrenciaValor,
            unidade: _recorrenciaUnidade,
            agora: agora,
            lembreteAtual: proximoAtual,
          );
        }

        execucoes.add({
          'executadoEm': Timestamp.fromDate(agora),
          'observacoes': observacoesController.text.trim(),
          'fotos': fotoDepoisUrls,
          'proximoLembreteGeradoEm': novoProximo != null
              ? Timestamp.fromDate(novoProximo)
              : null,
        });

        update.addAll({
          'status': 'Em andamento',
          'ultimaExecucaoEm': Timestamp.fromDate(
            DateTime(agora.year, agora.month, agora.day),
          ),
          'execucoesPreventivas': execucoes,
          'ultimoCicloNotificadoEm': null,
          'ultimoAvisoUmDiaAntesEm': null,
          'ultimoAvisoNoDiaEm': null,
          'ultimoAvisoAtrasadoEm': null,
          'ultimoLembreteEnviadoEm': null,
        });

        if (novoProximo != null) {
          update['proximoLembreteEm'] = Timestamp.fromDate(novoProximo);
        } else {
          update['proximoLembreteEm'] = null;
        }
      }

      if (tipo != 'preventiva') {
        update.addAll({
          'status': 'Concluída',
          'finalizadoEm': Timestamp.fromDate(agora),
        });
      }

      await docRef.update(update);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isPreventiva
                ? 'Execução preventiva registrada com sucesso!'
                : 'Manutenção finalizada com sucesso!',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao finalizar: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
  }

  void _removerFoto(int index) {
    if (_uploadando) return;
    setState(() => fotoDepois.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBarPadrao(titleWidget: Text(_tituloManutencao)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppAnimations.fadeSlide(
                  index: 0,
                  beginOffset: const Offset(0, 0.08),
                  child: _Hero(
                    title: _isPreventiva
                        ? 'Registrar execução preventiva'
                        : 'Concluir manutenção',
                    subtitle: _isPreventiva
                        ? 'Registre o serviço realizado e as fotos desta execução.'
                        : 'Descreva o serviço realizado e adicione fotos.',
                  ),
                ),
                const SizedBox(height: 14),
                AppAnimations.fadeSlide(
                  index: 1,
                  child: _Card(
                    title: 'Descrição do serviço realizado',
                    child: TextFormField(
                      controller: observacoesController,
                      maxLines: 4,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
                      decoration: InputDecoration(
                        hintText: _isPreventiva
                            ? 'Ex: Limpeza realizada e sistema revisado'
                            : 'Ex: Troca de encanamento e vedação realizada',
                        filled: true,
                        fillColor: const Color(0xFFF7F8FA),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'A descrição é obrigatória';
                        }
                        return null;
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                AppAnimations.fadeSlide(
                  index: 2,
                  child: _Card(
                    title: _isPreventiva
                        ? 'Fotos desta execução'
                        : 'Fotos do serviço realizado',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _adicionarFoto,
                          icon: const Icon(Icons.add_photo_alternate_rounded),
                          label: const Text('Adicionar foto'),
                        ),
                        const SizedBox(height: 12),
                        if (fotoDepois.isEmpty)
                          Text(
                            'Nenhuma foto adicionada',
                            style: TextStyle(color: Colors.grey.shade600),
                          )
                        else
                          SizedBox(
                            height: 118,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: fotoDepois.length,
                              itemBuilder: (context, index) {
                                return AppAnimations.fadeSlide(
                                  index: index,
                                  child: Stack(
                                    children: [
                                      Container(
                                        width: 118,
                                        margin: const EdgeInsets.only(
                                          right: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          image: DecorationImage(
                                            image: FileImage(fotoDepois[index]),
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 6,
                                        right: 16,
                                        child: InkWell(
                                          onTap: () => _removerFoto(index),
                                          child: Container(
                                            padding: const EdgeInsets.all(5),
                                            decoration: const BoxDecoration(
                                              color: Colors.black54,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.close,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        if (_uploadando) ...[
                          const SizedBox(height: 12),
                          LinearProgressIndicator(
                            value: _progressoUpload == 0
                                ? null
                                : _progressoUpload,
                            backgroundColor: cs.surfaceContainerHighest,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _salvando ? null : _finalizarManutencao,
                    icon: _salvando
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_circle_outline_rounded),
                    label: Text(
                      _salvando
                          ? 'Salvando...'
                          : _isPreventiva
                          ? 'Registrar execução'
                          : 'Concluir manutenção',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepPurple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final String title;
  final String subtitle;

  const _Hero({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF6A5AE0), Color(0xFFA452BA)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6A5AE0).withOpacity(0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final Widget child;

  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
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
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
