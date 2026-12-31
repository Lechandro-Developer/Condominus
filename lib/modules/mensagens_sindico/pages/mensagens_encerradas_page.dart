import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/services/chat_services.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../models/chat_model.dart';
import 'chat_page.dart';

class MensagensEncerradasPage extends StatefulWidget {
  const MensagensEncerradasPage({super.key});

  @override
  State<MensagensEncerradasPage> createState() =>
      _MensagensEncerradasPageState();
}

class _MensagensEncerradasPageState extends State<MensagensEncerradasPage> {
  final chatService = ChatService();
  final TextEditingController _buscaController = TextEditingController();
  final ValueNotifier<String> _buscaNotifier = ValueNotifier<String>('');

  late Future<Map<String, dynamic>> _dadosUsuarioFuture;

  static const roxoApp = Color(0xFF5B2EFF);

  @override
  void initState() {
    super.initState();
    _dadosUsuarioFuture = _buscarDadosUsuario();
  }

  @override
  void dispose() {
    _buscaController.dispose();
    _buscaNotifier.dispose();
    super.dispose();
  }

  List<ChatModel> _filtrarChats(
    List<ChatModel> chats,
    String busca,
    bool isSindico,
  ) {
    final termo = busca.trim().toLowerCase();

    if (termo.isEmpty) return chats;

    return chats.where((chat) {
      final nomeExibido = (isSindico ? chat.moradorNome : 'Síndico')
          .toLowerCase();
      final ultimaMensagem = chat.ultimaMensagem.toLowerCase();
      final apartamento = chat.apartamento.toLowerCase();
      final bloco = (chat.bloco ?? '').toLowerCase();

      final apFormatado1 = 'ap $apartamento';
      final apFormatado2 = 'apartamento $apartamento';
      final blocoFormatado1 = 'bloco $bloco';

      return nomeExibido.contains(termo) ||
          ultimaMensagem.contains(termo) ||
          apartamento.contains(termo) ||
          bloco.contains(termo) ||
          apFormatado1.contains(termo) ||
          apFormatado2.contains(termo) ||
          blocoFormatado1.contains(termo);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;

    return FutureBuilder<Map<String, dynamic>>(
      future: _dadosUsuarioFuture,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final cond = snap.data!['cond'];
        final isSindico = snap.data!['isSindico'];

        return StreamBuilder<List<ChatModel>>(
          stream: chatService.chatsEncerradosUsuario(
            userId: user.uid,
            cond: cond,
            isSindico: isSindico,
          ),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final chats = snapshot.data!;

            return Scaffold(
              appBar: AppBarPadrao(
                titleWidget: ValueListenableBuilder<String>(
                  valueListenable: _buscaNotifier,
                  builder: (context, busca, _) {
                    final chatsFiltrados = _filtrarChats(
                      chats,
                      busca,
                      isSindico,
                    );

                    return Text(
                      'Conversas Encerradas (${chatsFiltrados.length})',
                    );
                  },
                ),
              ),
              body: SafeArea(
                child: ValueListenableBuilder<String>(
                  valueListenable: _buscaNotifier,
                  builder: (context, busca, _) {
                    final chatsFiltrados = _filtrarChats(
                      chats,
                      busca,
                      isSindico,
                    );

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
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

                        if (chats.isEmpty)
                          const Expanded(
                            child: Center(
                              child: Text('Nenhuma conversa encerrada'),
                            ),
                          ),

                        if (chats.isNotEmpty && chatsFiltrados.isEmpty)
                          const Expanded(child: _SemResultadoState()),

                        if (chatsFiltrados.isNotEmpty)
                          Expanded(
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              itemCount: chatsFiltrados.length,
                              itemBuilder: (_, i) {
                                final c = chatsFiltrados[i];
                                final nomeExibido = isSindico
                                    ? c.moradorNome
                                    : 'Síndico';

                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ChatPage(
                                            chatId: c.id,
                                            remetenteId: isSindico
                                                ? c.moradorId
                                                : c.sindicoId,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(
                                              0.06,
                                            ),
                                            blurRadius: 6,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 22,
                                            backgroundColor:
                                                Colors.grey.shade300,
                                            child: const Icon(
                                              Icons.chat_bubble_outline,
                                              color: Colors.black54,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  nomeExibido,
                                                  style: const TextStyle(
                                                    fontSize: 16.5,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  c.ultimaMensagem,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    color: Colors.grey.shade700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(
                                            Icons.lock_outline,
                                            color: roxoApp,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<Map<String, dynamic>> _buscarDadosUsuario() async {
    final user = FirebaseAuth.instance.currentUser!;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final data = doc.data()!;
    return {'cond': data['cond'], 'isSindico': data['role'] == 'sindico'};
  }
}

class _BuscaConversaField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _BuscaConversaField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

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
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          return TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Buscar por nome, bloco, ap ou mensagem...',
              hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: _MensagensEncerradasPageState.roxoApp,
              ),
              suffixIcon: value.text.isNotEmpty
                  ? IconButton(
                      onPressed: onClear,
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SemResultadoState extends StatelessWidget {
  const _SemResultadoState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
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
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                'Tente buscar por nome, bloco, apartamento ou trecho da mensagem.',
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
