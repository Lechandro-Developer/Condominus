import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/pages/mensagens_encerradas_page.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/pages/procurar_morador_sindico_page.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/services/chat_services.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';

import '../models/chat_model.dart';
import 'chat_page.dart';

class MensagensSindicoPage extends StatefulWidget {
  const MensagensSindicoPage({super.key});

  static const roxoApp = Color(0xFF5B2EFF);

  @override
  State<MensagensSindicoPage> createState() => _MensagensSindicoPageState();
}

class _MensagensSindicoPageState extends State<MensagensSindicoPage> {
  final chatService = ChatService();
  final TextEditingController _buscaController = TextEditingController();
  final ValueNotifier<String> _buscaNotifier = ValueNotifier<String>('');

  late final Future<String?> _condFuture;

  @override
  void initState() {
    super.initState();
    _condFuture = _buscarCondUsuario();
  }

  @override
  void dispose() {
    _buscaController.dispose();
    _buscaNotifier.dispose();
    super.dispose();
  }

  List<ChatModel> _filtrarChats(List<ChatModel> chats, String busca) {
    final termo = busca.trim().toLowerCase();

    final chatsValidos = chats.where((chat) {
      return chat.ultimaMensagem.trim().isNotEmpty;
    }).toList();

    if (termo.isEmpty) return chatsValidos;

    return chatsValidos.where((chat) {
      final nome = chat.moradorNome.toLowerCase();
      final apartamento = chat.apartamento.toLowerCase();
      final bloco = (chat.bloco ?? '').toLowerCase();
      final ultimaMensagem = chat.ultimaMensagem.toLowerCase();

      final apFormatado1 = 'ap $apartamento';
      final apFormatado2 = 'apartamento $apartamento';
      final blocoFormatado1 = 'bloco $bloco';

      return nome.contains(termo) ||
          apartamento.contains(termo) ||
          bloco.contains(termo) ||
          ultimaMensagem.contains(termo) ||
          apFormatado1.contains(termo) ||
          apFormatado2.contains(termo) ||
          blocoFormatado1.contains(termo);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;

    return FutureBuilder<String?>(
      future: _condFuture,
      builder: (context, condSnap) {
        if (condSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFFF4F6F8),
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final cond = condSnap.data;
        if (cond == null) {
          return const Scaffold(
            backgroundColor: Color(0xFFF4F6F8),
            body: Center(child: Text('Condomínio não encontrado')),
          );
        }

        return StreamBuilder<List<ChatModel>>(
          stream: chatService.chatsDoSindico(user.uid, cond),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Scaffold(
                backgroundColor: Color(0xFFF4F6F8),
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final chats = snapshot.data!;

            return Scaffold(
              backgroundColor: const Color(0xFFF4F6F8),
              appBar: AppBar(
                toolbarHeight: 105,
                iconTheme: const IconThemeData(color: Colors.black),
                backgroundColor: Colors.white,
                elevation: 0.8,
                titleSpacing: 16,
                title: AppAnimations.fadeSlide(
                  index: 0,
                  beginOffset: const Offset(0, 0.08),
                  child: ValueListenableBuilder<String>(
                    valueListenable: _buscaNotifier,
                    builder: (context, busca, _) {
                      final chatsFiltrados = _filtrarChats(chats, busca);

                      return RichText(
                        text: TextSpan(
                          text: 'Conversas ',
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 22,
                            fontWeight: FontWeight.w400,
                            letterSpacing: -0.2,
                          ),
                          children: [
                            TextSpan(
                              text: '(${chatsFiltrados.length})',
                              style: const TextStyle(
                                color: Colors.black,
                                fontSize: 18,
                                fontWeight: FontWeight.w300,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: _NovaConversaButton(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ProcurarMoradorSindico(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              body: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                      child: AppAnimations.fadeSlide(
                        index: 0,
                        beginOffset: const Offset(0, 0.08),
                        child: _BuscaConversaField(
                          controller: _buscaController,
                          onChanged: (value) {
                            _buscaNotifier.value = value;
                          },
                          onClear: () {
                            _buscaController.clear();
                            _buscaNotifier.value = '';
                          },
                        ),
                      ),
                    ),
                    Expanded(
                      child: ValueListenableBuilder<String>(
                        valueListenable: _buscaNotifier,
                        builder: (context, busca, _) {
                          final chatsFiltrados = _filtrarChats(chats, busca);

                          if (chatsFiltrados.isEmpty) {
                            return AppAnimations.fadeSlide(
                              index: 1,
                              beginOffset: const Offset(0, 0.08),
                              child: _EmptyState(
                                onNovaConversa: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const ProcurarMoradorSindico(),
                                    ),
                                  );
                                },
                              ),
                            );
                          }

                          if (chatsFiltrados.isEmpty) {
                            return AppAnimations.fadeSlide(
                              index: 2,
                              beginOffset: const Offset(0, 0.08),
                              child: const _SemResultadoState(),
                            );
                          }

                          return AppAnimations.animatedList(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                            itemCount: chatsFiltrados.length,
                            itemBuilder: (_, i) {
                              final chat = chatsFiltrados[i];
                              return AppAnimations.fadeSlide(
                                index: i,
                                child: _ChatCard(
                                  chat: chat,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ChatPage(
                                          chatId: chat.id,
                                          remetenteId: chat.moradorId,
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
                    SafeArea(
                      top: false,
                      left: false,
                      right: false,
                      bottom: true,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
                        child: AppAnimations.fadeSlide(
                          index: 20,
                          beginOffset: const Offset(0, 0.08),
                          child: _EncerradasCard(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MensagensEncerradasPage(),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<String?> _buscarCondUsuario() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    return doc.data()?['cond'];
  }
}

// ================= UI =================

class _BuscaConversaField extends StatefulWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _BuscaConversaField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  State<_BuscaConversaField> createState() => _BuscaConversaFieldState();
}

class _BuscaConversaFieldState extends State<_BuscaConversaField> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant _BuscaConversaField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: TextField(
        controller: widget.controller,
        onChanged: widget.onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Buscar por nome, bloco, ap ou mensagem...',
          hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: MensagensSindicoPage.roxoApp,
          ),
          suffixIcon: widget.controller.text.isNotEmpty
              ? IconButton(
                  onPressed: widget.onClear,
                  icon: const Icon(Icons.close_rounded),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
        ),
      ),
    );
  }
}

class _NovaConversaButton extends StatelessWidget {
  final VoidCallback onTap;

  const _NovaConversaButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: MensagensSindicoPage.roxoApp,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 10,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Row(
            children: [
              Icon(Icons.add_comment_rounded, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text(
                'Nova',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onNovaConversa;

  const _EmptyState({required this.onNovaConversa});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: MensagensSindicoPage.roxoApp.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: MensagensSindicoPage.roxoApp.withOpacity(0.18),
                  ),
                ),
                child: const Icon(
                  Icons.forum_rounded,
                  color: MensagensSindicoPage.roxoApp,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Nenhuma conversa iniciada',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                'Inicie uma conversa com um morador para organizar demandas e retornos.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700, height: 1.25),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onNovaConversa,
                  icon: const Icon(Icons.add_comment_rounded),
                  label: const Text('Iniciar conversa'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MensagensSindicoPage.roxoApp,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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

class _SemResultadoState extends StatelessWidget {
  const _SemResultadoState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 14,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.search_off_rounded,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Nenhuma conversa encontrada',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                'Tente buscar por nome do morador, bloco, apartamento ou trecho da mensagem.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700, height: 1.25),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatCard extends StatelessWidget {
  final ChatModel chat;
  final VoidCallback onTap;

  const _ChatCard({required this.chat, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final inicial = chat.moradorNome.isNotEmpty
        ? chat.moradorNome[0].toUpperCase()
        : '?';

    final bool isPorteiro =
        (chat.apartamento.isEmpty) &&
        (chat.bloco == null || chat.bloco!.isEmpty);

    final cardColor = isPorteiro
        ? const Color.fromARGB(255, 255, 248, 238)
        : Colors.white;

    String linhaInfo;

    if (isPorteiro) {
      linhaInfo = 'Porteiro • ${chat.ultimaMensagem}';
    } else {
      final blocoTexto = (chat.bloco != null && chat.bloco!.isNotEmpty)
          ? 'Bloco ${chat.bloco} • '
          : '';

      linhaInfo =
          '${blocoTexto}Ap ${chat.apartamento} • ${chat.ultimaMensagem}';
    }

    final naoLidas = chat.naoLidasSindico;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(chat.moradorId)
                    .snapshots(),
                builder: (context, snapshot) {
                  String photoUrl = '';

                  if (snapshot.hasData && snapshot.data!.exists) {
                    final data = snapshot.data!.data() as Map<String, dynamic>?;
                    photoUrl = (data?['photoUrl'] ?? '').toString();
                  }

                  final temFoto = photoUrl.trim().isNotEmpty;

                  return CircleAvatar(
                    radius: 22,
                    backgroundColor: isPorteiro
                        ? Colors.orange.shade100
                        : MensagensSindicoPage.roxoApp.withOpacity(0.12),
                    child: ClipOval(
                      child: temFoto
                          ? Image.network(
                              photoUrl,
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) {
                                return Text(
                                  inicial,
                                  style: TextStyle(
                                    color: isPorteiro
                                        ? Colors.orange.shade900
                                        : MensagensSindicoPage.roxoApp,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 18,
                                  ),
                                );
                              },
                            )
                          : Text(
                              inicial,
                              style: TextStyle(
                                color: isPorteiro
                                    ? Colors.orange.shade900
                                    : MensagensSindicoPage.roxoApp,
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                              ),
                            ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chat.moradorNome,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      linhaInfo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (naoLidas > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 20,
                        minHeight: 20,
                      ),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.all(Radius.circular(999)),
                      ),
                      child: Center(
                        child: Text(
                          naoLidas > 99 ? '99+' : '$naoLidas',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  if (naoLidas > 0) const SizedBox(height: 6),
                  Icon(Icons.chevron_right, color: Colors.grey.shade400),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EncerradasCard extends StatelessWidget {
  final VoidCallback onTap;

  const _EncerradasCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 14,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Conversas encerradas',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Acesse conversas finalizadas e histórico.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: MensagensSindicoPage.roxoApp.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: MensagensSindicoPage.roxoApp.withOpacity(0.18),
                  ),
                ),
                child: const Icon(
                  Icons.folder_open_rounded,
                  color: MensagensSindicoPage.roxoApp,
                  size: 26,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
