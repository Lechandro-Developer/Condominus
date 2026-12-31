import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/models/chat_model.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/pages/chat_page.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/services/chat_services.dart';

class MensagensMoradorPage extends StatefulWidget {
  const MensagensMoradorPage({super.key});

  @override
  State<MensagensMoradorPage> createState() => _MensagensMoradorPageState();
}

class _MensagensMoradorPageState extends State<MensagensMoradorPage> {
  final chatService = ChatService();
  final _fire = FirebaseFirestore.instance;

  String? _chatId;
  String? _sindicoId;
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _initChatSindico();
  }

  Future<void> _initChatSindico() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _erro = 'Usuário não logado.';
          _carregando = false;
        });
        return;
      }

      final userDoc = await _fire.collection('users').doc(user.uid).get();
      final data = userDoc.data();

      if (data == null) {
        setState(() {
          _erro = 'Dados do usuário não encontrados.';
          _carregando = false;
        });
        return;
      }

      final cond = (data['cond'] ?? '').toString().trim();
      final moradorNome = (data['nome'] ?? '').toString().trim();
      final apartamento = (data['apartamento'] ?? '').toString().trim();
      final bloco = (data['bloco'] ?? '').toString().trim();

      if (cond.isEmpty) {
        setState(() {
          _erro = 'Usuário sem condomínio.';
          _carregando = false;
        });
        return;
      }

      final sindicoId = await chatService.buscarSindicoIdPorCond(cond);
      if (sindicoId == null) {
        setState(() {
          _erro = 'Nenhum síndico encontrado para este condomínio.';
          _carregando = false;
        });
        return;
      }

      final chatId = await chatService.criarOuPegarChat(
        remetenteId: sindicoId,
        moradorId: user.uid,
        moradorNome: moradorNome.isEmpty ? 'Morador' : moradorNome,
        apartamento: apartamento,
        bloco: bloco.isEmpty ? null : bloco,
        cond: cond,
        status: 'ativo',
      );

      if (!mounted) return;
      setState(() {
        _sindicoId = sindicoId;
        _chatId = chatId;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _erro = 'Erro ao preparar chat: $e';
        _carregando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const roxoApp = Color(0xFF5B2EFF);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        toolbarHeight: 105,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black),
        backgroundColor: Colors.white,
        elevation: 0.8,
        titleSpacing: 16,
        title: RichText(
          text: const TextSpan(
            text: 'Conversas ',
            style: TextStyle(
              color: Colors.black,
              fontSize: 22,
              fontWeight: FontWeight.w400,
              letterSpacing: -0.3,
            ),
            children: [
              TextSpan(
                text: '(1)',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : (_erro != null)
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_erro!, textAlign: TextAlign.center),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: StreamBuilder<ChatModel?>(
                      stream: chatService.streamChatPorId(_chatId!),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final chat = snapshot.data;
                        if (chat == null) {
                          return const Center(
                            child: Text('Chat não encontrado.'),
                          );
                        }

                        return ListView(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          children: [
                            Padding(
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
                                        chatId: chat.id,
                                        remetenteId: _sindicoId!,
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
                                        color: Colors.black.withOpacity(0.06),
                                        blurRadius: 6,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: StreamBuilder<DocumentSnapshot>(
                                          stream: FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(_sindicoId)
                                              .snapshots(),
                                          builder: (context, sindicoSnap) {
                                            String nomeSindico = 'Síndico';
                                            String photoUrl = '';

                                            if (sindicoSnap.hasData &&
                                                sindicoSnap.data!.exists) {
                                              final data =
                                                  sindicoSnap.data!.data()
                                                      as Map<String, dynamic>?;
                                              nomeSindico =
                                                  (data?['nome'] ?? 'Síndico')
                                                      .toString();
                                              photoUrl =
                                                  (data?['photoUrl'] ?? '')
                                                      .toString();
                                            }

                                            final temFoto = photoUrl
                                                .trim()
                                                .isNotEmpty;

                                            return Row(
                                              children: [
                                                CircleAvatar(
                                                  radius: 22,
                                                  backgroundColor: roxoApp
                                                      .withOpacity(0.12),
                                                  child: ClipOval(
                                                    child: temFoto
                                                        ? Image.network(
                                                            photoUrl,
                                                            width: 44,
                                                            height: 44,
                                                            fit: BoxFit.cover,
                                                            errorBuilder:
                                                                (_, __, ___) {
                                                                  return const Icon(
                                                                    Icons
                                                                        .apartment,
                                                                    color:
                                                                        roxoApp,
                                                                  );
                                                                },
                                                          )
                                                        : const Icon(
                                                            Icons.apartment,
                                                            color: roxoApp,
                                                          ),
                                                  ),
                                                ),
                                                const SizedBox(width: 14),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        nomeSindico,
                                                        style: const TextStyle(
                                                          fontSize: 16.5,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: Colors.black87,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        chat
                                                                .ultimaMensagem
                                                                .isEmpty
                                                            ? 'Inicie uma conversa com o síndico'
                                                            : chat.ultimaMensagem,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          color: Colors
                                                              .grey
                                                              .shade700,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                      Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          if (chat.naoLidasMorador > 0)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 6,
                                                    vertical: 2,
                                                  ),
                                              constraints: const BoxConstraints(
                                                minWidth: 20,
                                                minHeight: 20,
                                              ),
                                              decoration: const BoxDecoration(
                                                color: Colors.red,
                                                borderRadius: BorderRadius.all(
                                                  Radius.circular(999),
                                                ),
                                              ),
                                              child: Center(
                                                child: Text(
                                                  chat.naoLidasMorador > 99
                                                      ? '99+'
                                                      : '${chat.naoLidasMorador}',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          if (chat.naoLidasMorador > 0)
                                            const SizedBox(height: 6),
                                          Icon(
                                            Icons.chevron_right,
                                            color: Colors.grey.shade400,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
