import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/imagem_page.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/pdf_page.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/services/chat_services.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/services/chat_storage_service.dart';
import 'package:projeto_condomin/modules/moradores/perfil_morador_page.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/mensagem_model.dart';
import '../services/mensagem_service.dart';

class ChatPage extends StatefulWidget {
  final String chatId;
  final String remetenteId;

  const ChatPage({required this.chatId, required this.remetenteId, super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final ImagePicker _picker = ImagePicker();
  final MensagemService service = MensagemService();
  final ChatService chatService = ChatService();
  final ChatStorageService chatStorageService = ChatStorageService();

  final TextEditingController controller = TextEditingController();
  final ScrollController scrollController = ScrollController();

  bool enviandoArquivo = false;
  String textoUpload = '';

  bool isSindico = false;
  bool enviando = false;

  late String userId;
  String remetenteNome = 'Síndico';
  String remetenteRole = '';

  Timestamp? _ultimoLidoEm;
  bool _scrollInicialFeito = false;
  bool _dadosIniciaisCarregados = false;

  @override
  void initState() {
    super.initState();
    userId = FirebaseAuth.instance.currentUser!.uid;
    _carregarDados();
    marcarChatComoLido(widget.chatId);
  }

  Future<void> marcarChatComoLido(String chatId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance.collection('chats').doc(chatId).set({
      'ultimoLidoEm.${user.uid}': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _marcarComoLido() async {
    await service.marcarComoLido(chatId: widget.chatId, userId: userId);
  }

  Future<void> _carregarDados() async {
    final meuDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .get();

    final meuData = meuDoc.data() ?? {};
    final meuRole = (meuData['role'] ?? '').toString().trim().toLowerCase();
    final souSindico = meuRole == 'sindico';

    final remetenteDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.remetenteId)
        .get();

    final remetenteData = remetenteDoc.data() ?? {};

    final chatDoc = await FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId)
        .get();

    final chatData = chatDoc.data() ?? {};

    final Map<String, dynamic> ultimoLidoMap = Map<String, dynamic>.from(
      chatData['ultimoLidoEm'] ?? {},
    );

    final Timestamp? ultimoLido = ultimoLidoMap[userId] as Timestamp?;

    if (!mounted) return;

    setState(() {
      isSindico = souSindico;
      remetenteNome = (remetenteData['nome'] ?? 'Usuário').toString();
      remetenteRole = (remetenteData['role'] ?? '').toString();
      _ultimoLidoEm = ultimoLido;
      _dadosIniciaisCarregados = true;
    });
  }

  int _primeiroIndiceNaoLido(List<MensagemModel> msgs) {
    if (_ultimoLidoEm == null) return -1;

    for (int i = 0; i < msgs.length; i++) {
      final m = msgs[i];
      final isMinha = m.senderId == userId;
      if (isMinha) continue;
      if (m.isSistema) continue;

      if (m.createdAt.compareTo(_ultimoLidoEm!) > 0) {
        return i;
      }
    }

    return -1;
  }

  void _executarScrollInicial(List<MensagemModel> msgs) {
    if (_scrollInicialFeito || !_dadosIniciaisCarregados) return;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !scrollController.hasClients) return;

      final idxNaoLido = _primeiroIndiceNaoLido(msgs);

      if (idxNaoLido >= 0) {
        const alturaMediaItem = 110.0;
        final offset = idxNaoLido * alturaMediaItem;
        final max = scrollController.position.maxScrollExtent;
        final destino = offset.clamp(0.0, max);

        scrollController.jumpTo(destino);
      } else {
        scrollController.jumpTo(scrollController.position.maxScrollExtent);
      }

      _scrollInicialFeito = true;

      await _marcarComoLido();

      final chatDoc = await FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId)
          .get();

      final chatData = chatDoc.data() ?? {};
      if (!mounted) return;

      final Map<String, dynamic> ultimoLidoMap = Map<String, dynamic>.from(
        chatData['ultimoLidoEm'] ?? {},
      );

      setState(() {
        _ultimoLidoEm = ultimoLidoMap[userId] as Timestamp?;
      });
    });
  }

  Future<void> enviar() async {
    final texto = controller.text.trim();
    if (texto.isEmpty || enviando) return;

    try {
      setState(() {
        enviando = true;
      });

      controller.clear();

      await chatService.reabrirChat(widget.chatId);

      await service.enviarMensagem(
        chatId: widget.chatId,
        senderId: userId,
        texto: texto,
        tipo: 'texto',
        status: 'ativo',
      );

      _scrollToBottom();
    } catch (_) {
      controller.text = texto;
    } finally {
      if (mounted) {
        setState(() {
          enviando = false;
        });
      }
    }
  }

  Future<void> abrirArquivoMensagem(MensagemModel m) async {
    final nome = m.arquivoNome.toLowerCase();
    final mime = m.arquivoMime.toLowerCase();
    final isPdf = nome.endsWith('.pdf') || mime.contains('pdf');

    if (isPdf) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfViewerPage(
            url: m.arquivoUrl,
            titulo: m.arquivoNome.isEmpty ? 'PDF' : m.arquivoNome,
          ),
        ),
      );
      return;
    }

    final uri = Uri.parse(m.arquivoUrl);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  IconData iconeArquivoMensagem(MensagemModel m) {
    final nome = m.arquivoNome.toLowerCase();
    final mime = m.arquivoMime.toLowerCase();

    if (nome.endsWith('.pdf') || mime.contains('pdf')) {
      return Icons.picture_as_pdf_rounded;
    }

    if (nome.endsWith('.doc') ||
        nome.endsWith('.docx') ||
        mime.contains('word')) {
      return Icons.description_rounded;
    }

    if (nome.endsWith('.xls') ||
        nome.endsWith('.xlsx') ||
        mime.contains('sheet') ||
        mime.contains('excel')) {
      return Icons.table_chart_rounded;
    }

    if (nome.endsWith('.txt') || mime.contains('text')) {
      return Icons.article_rounded;
    }

    if (mime.contains('zip') ||
        nome.endsWith('.zip') ||
        nome.endsWith('.rar')) {
      return Icons.folder_zip_rounded;
    }

    return Icons.insert_drive_file_rounded;
  }

  Color corIconeArquivoMensagem(MensagemModel m, bool isMe) {
    if (isMe) return Colors.white;

    final nome = m.arquivoNome.toLowerCase();
    final mime = m.arquivoMime.toLowerCase();

    if (nome.endsWith('.pdf') || mime.contains('pdf')) {
      return Colors.red.shade700;
    }

    if (nome.endsWith('.doc') ||
        nome.endsWith('.docx') ||
        mime.contains('word')) {
      return Colors.blue.shade700;
    }

    if (nome.endsWith('.xls') ||
        nome.endsWith('.xlsx') ||
        mime.contains('sheet') ||
        mime.contains('excel')) {
      return Colors.green.shade700;
    }

    return Colors.black87;
  }

  Future<void> mostrarOpcoesAnexo() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const Text(
                  'Enviar anexo',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _OpcaoAnexoCard(
                        icon: Icons.photo_library_rounded,
                        titulo: 'Imagem',
                        subtitulo: 'Abrir galeria',
                        onTap: () {
                          Navigator.pop(context);
                          anexarImagem();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _OpcaoAnexoCard(
                        icon: Icons.attach_file_rounded,
                        titulo: 'Arquivo',
                        subtitulo: 'Abrir documentos',
                        onTap: () {
                          Navigator.pop(context);
                          anexarDocumento();
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> anexarImagem() async {
    if (enviando) return;

    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );

    if (image == null) return;

    final file = File(image.path);

    try {
      setState(() {
        enviando = true;
        enviandoArquivo = true;
        textoUpload = 'Enviando imagem...';
      });

      await chatService.reabrirChat(widget.chatId);

      final up = await chatStorageService.uploadArquivoChat(
        chatId: widget.chatId,
        file: file,
        originalName: image.name,
        mimeType: 'image/jpeg',
      );

      await service.enviarMensagem(
        chatId: widget.chatId,
        senderId: userId,
        texto: up.nome,
        tipo: 'imagem',
        arquivoUrl: up.url,
        arquivoNome: up.nome,
        arquivoMime: up.tipoMime,
        arquivoTamanho: up.tamanho,
        status: 'ativo',
      );

      _scrollToBottom();
    } finally {
      if (mounted) {
        setState(() {
          enviando = false;
          enviandoArquivo = false;
          textoUpload = '';
        });
      }
    }
  }

  Future<void> anexarDocumento() async {
    if (enviando) return;

    final result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      withData: false,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'txt'],
    );

    if (result == null || result.files.isEmpty) return;

    final picked = result.files.first;
    if (picked.path == null) return;

    try {
      setState(() {
        enviando = true;
        enviandoArquivo = true;
        textoUpload = 'Enviando arquivo...';
      });

      await chatService.reabrirChat(widget.chatId);

      final file = File(picked.path!);

      final up = await chatStorageService.uploadArquivoChat(
        chatId: widget.chatId,
        file: file,
        originalName: picked.name,
        mimeType: null,
      );

      await service.enviarMensagem(
        chatId: widget.chatId,
        senderId: userId,
        texto: up.nome,
        tipo: 'arquivo',
        arquivoUrl: up.url,
        arquivoNome: up.nome,
        arquivoMime: up.tipoMime,
        arquivoTamanho: up.tamanho,
        status: 'ativo',
      );

      _scrollToBottom();
    } finally {
      if (mounted) {
        setState(() {
          enviando = false;
          enviandoArquivo = false;
          textoUpload = '';
        });
      }
    }
  }

  Future<void> encerrarConversa() async {
    if (!isSindico) return;

    await chatService.encerrarChat(
      chatId: widget.chatId,
      encerradoPor: 'sindico',
    );

    if (mounted) Navigator.pop(context);
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 120), () {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    const roxoApp = Color(0xFF5B2EFF);

    final nomeExibido = isSindico ? remetenteNome : 'Síndico';
    final podeVerPerfil =
        isSindico && remetenteRole.isNotEmpty && remetenteRole != 'porteiro';

    return Scaffold(
      appBar: AppBarPadrao(
        titleWidget: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(widget.remetenteId)
              .snapshots(),
          builder: (context, snapshot) {
            String nomeHeader = nomeExibido;
            String photoUrl = '';

            if (snapshot.hasData && snapshot.data!.exists) {
              final data = snapshot.data!.data() as Map<String, dynamic>?;
              nomeHeader = ((data?['nome'] ?? nomeExibido).toString()).trim();
              photoUrl = ((data?['photoUrl'] ?? '').toString()).trim();
            }

            final inicial = nomeHeader.isNotEmpty
                ? nomeHeader[0].toUpperCase()
                : '?';
            final temFoto = photoUrl.isNotEmpty;

            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: podeVerPerfil
                  ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PerfilMoradorPage(userId: widget.remetenteId),
                        ),
                      );
                    }
                  : null,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.white,
                    child: ClipOval(
                      child: temFoto
                          ? Image.network(
                              photoUrl,
                              width: 36,
                              height: 36,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) {
                                return Text(
                                  inicial,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: roxoApp,
                                  ),
                                );
                              },
                            )
                          : Text(
                              inicial,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: roxoApp,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nomeHeader,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (podeVerPerfil)
                          const Text(
                            'Clique para ver perfil',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.white,
                              height: 1.1,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          if (isSindico)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (value) async {
                if (value == 'encerrar') {
                  await encerrarConversa();
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'encerrar',
                  child: Row(
                    children: [
                      Icon(Icons.close, size: 18, color: Colors.black),
                      SizedBox(width: 8),
                      Text('Encerrar conversa'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<MensagemModel>>(
                stream: service.mensagens(widget.chatId),
                builder: (context, snap) {
                  if (!snap.hasData) return const SizedBox();

                  final msgs = snap.data!;
                  _executarScrollInicial(msgs);

                  final totalItens = msgs.length + (enviandoArquivo ? 1 : 0);

                  return ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: totalItens,
                    itemBuilder: (context, index) {
                      if (enviandoArquivo && index == totalItens - 1) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.78,
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade300,
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(18),
                                  topRight: Radius.circular(18),
                                  bottomLeft: Radius.circular(18),
                                  bottomRight: Radius.circular(4),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      textoUpload.isEmpty
                                          ? 'Enviando...'
                                          : textoUpload,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Colors.black87,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      final m = msgs[index];
                      final isSistema = m.isSistema;
                      final isMe = m.senderId == userId;

                      final currentDate = DateTime(
                        m.createdAt.toDate().year,
                        m.createdAt.toDate().month,
                        m.createdAt.toDate().day,
                      );

                      DateTime? previousDate;
                      if (index > 0) {
                        final prev = msgs[index - 1];
                        previousDate = DateTime(
                          prev.createdAt.toDate().year,
                          prev.createdAt.toDate().month,
                          prev.createdAt.toDate().day,
                        );
                      }

                      final showDate =
                          index == 0 || currentDate != previousDate;

                      return Column(
                        children: [
                          if (showDate)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade300,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  _formatarData(m.createdAt),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ),
                          if (isSistema)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 4,
                                horizontal: 12,
                              ),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade200,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  child: Text(
                                    m.texto,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade700,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            )
                          else
                            Align(
                              alignment: isMe
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.78,
                                ),
                                margin: const EdgeInsets.symmetric(
                                  vertical: 6,
                                  horizontal: 12,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  gradient: isMe
                                      ? const LinearGradient(
                                          colors: [
                                            Color(0xFF5B2EFF),
                                            Color(0xFF7B57FF),
                                          ],
                                        )
                                      : null,
                                  color: isMe ? null : Colors.grey.shade200,
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(18),
                                    topRight: const Radius.circular(18),
                                    bottomLeft: Radius.circular(isMe ? 18 : 4),
                                    bottomRight: Radius.circular(isMe ? 4 : 18),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: isMe
                                      ? CrossAxisAlignment.end
                                      : CrossAxisAlignment.start,
                                  children: [
                                    if (m.isImagem)
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          GestureDetector(
                                            onTap: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      ImageViewerPage(
                                                        url: m.arquivoUrl,
                                                        titulo:
                                                            m
                                                                .arquivoNome
                                                                .isEmpty
                                                            ? 'Imagem'
                                                            : m.arquivoNome,
                                                      ),
                                                ),
                                              );
                                            },
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              child: ConstrainedBox(
                                                constraints:
                                                    const BoxConstraints(
                                                      maxHeight: 220,
                                                      maxWidth: 250,
                                                    ),
                                                child: Image.network(
                                                  m.arquivoUrl,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      Container(
                                                        padding:
                                                            const EdgeInsets.all(
                                                              12,
                                                            ),
                                                        child: const Text(
                                                          'Não foi possível carregar a imagem.',
                                                        ),
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (m.arquivoNome.isNotEmpty) ...[
                                            const SizedBox(height: 8),
                                            Text(
                                              m.arquivoNome,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: isMe
                                                    ? Colors.white
                                                    : Colors.black87,
                                              ),
                                            ),
                                          ],
                                        ],
                                      )
                                    else if (m.isArquivo)
                                      InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: () => abrirArquivoMensagem(m),
                                        child: Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: isMe
                                                ? Colors.white.withOpacity(0.12)
                                                : Colors.white,
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            border: Border.all(
                                              color: isMe
                                                  ? Colors.white24
                                                  : Colors.grey.shade300,
                                            ),
                                            boxShadow: isMe
                                                ? []
                                                : [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withOpacity(0.04),
                                                      blurRadius: 4,
                                                      offset: const Offset(
                                                        0,
                                                        2,
                                                      ),
                                                    ),
                                                  ],
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 42,
                                                height: 42,
                                                decoration: BoxDecoration(
                                                  color: isMe
                                                      ? Colors.white
                                                            .withOpacity(0.12)
                                                      : Colors.grey.shade100,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Icon(
                                                  iconeArquivoMensagem(m),
                                                  color:
                                                      corIconeArquivoMensagem(
                                                        m,
                                                        isMe,
                                                      ),
                                                  size: 24,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Flexible(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      m.arquivoNome.isEmpty
                                                          ? 'Arquivo'
                                                          : m.arquivoNome,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        fontSize: 14,
                                                        color: isMe
                                                            ? Colors.white
                                                            : Colors.black87,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      _formatarTamanho(
                                                        m.arquivoTamanho,
                                                      ),
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: isMe
                                                            ? Colors.white70
                                                            : Colors.black54,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Icon(
                                                Icons.open_in_new_rounded,
                                                size: 18,
                                                color: isMe
                                                    ? Colors.white70
                                                    : Colors.black54,
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                    else
                                      Text(
                                        m.texto,
                                        softWrap: true,
                                        style: TextStyle(
                                          fontSize: 16.5,
                                          height: 1.35,
                                          color: isMe
                                              ? Colors.white
                                              : Colors.black87,
                                        ),
                                      ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _formatarHora(m.createdAt),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isMe
                                            ? Colors.white70
                                            : Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: enviando ? null : mostrarOpcoesAnexo,
                        icon: const Icon(Icons.attach_file_rounded),
                      ),
                      Expanded(
                        child: TextField(
                          controller: controller,
                          maxLines: 5,
                          minLines: 1,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => enviar(),
                          style: const TextStyle(fontSize: 16),
                          decoration: const InputDecoration(
                            hintText: 'Digite uma mensagem...',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: roxoApp,
                        child: IconButton(
                          icon: const Icon(
                            Icons.send,
                            size: 20,
                            color: Colors.white,
                          ),
                          onPressed: enviando ? null : enviar,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatarHora(Timestamp timestamp) {
  final date = timestamp.toDate();
  final h = date.hour.toString().padLeft(2, '0');
  final m = date.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

String _formatarData(Timestamp timestamp) {
  final date = timestamp.toDate();
  final hoje = DateTime.now();

  final hojeDate = DateTime(hoje.year, hoje.month, hoje.day);
  final msgDate = DateTime(date.year, date.month, date.day);

  if (msgDate == hojeDate) return 'Hoje';
  if (msgDate == hojeDate.subtract(const Duration(days: 1))) return 'Ontem';

  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

String _formatarTamanho(int bytes) {
  if (bytes <= 0) return '';

  final kb = bytes / 1024;
  final mb = kb / 1024;

  if (mb >= 1) return '${mb.toStringAsFixed(1)} MB';
  if (kb >= 1) return '${kb.toStringAsFixed(0)} KB';
  return '$bytes B';
}

class _OpcaoAnexoCard extends StatelessWidget {
  final IconData icon;
  final String titulo;
  final String subtitulo;
  final VoidCallback onTap;

  const _OpcaoAnexoCard({
    required this.icon,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const roxoApp = Color(0xFF5B2EFF);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: roxoApp.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: roxoApp, size: 26),
              ),
              const SizedBox(height: 10),
              Text(
                titulo,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitulo,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
