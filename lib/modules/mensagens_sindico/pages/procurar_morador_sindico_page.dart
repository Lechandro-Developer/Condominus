import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/pages/chat_page.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/services/chat_services.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

Future<String?> _buscarCondUsuario() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return null;

  final doc = await FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .get();

  return doc.data()?['cond'];
}

class ProcurarMoradorSindico extends StatefulWidget {
  const ProcurarMoradorSindico({super.key});

  @override
  State<ProcurarMoradorSindico> createState() => _ProcurarMoradorSindicoState();
}

class _ProcurarMoradorSindicoState extends State<ProcurarMoradorSindico> {
  final TextEditingController _buscaController = TextEditingController();
  final ValueNotifier<String> _filtroNotifier = ValueNotifier('');
  final ValueNotifier<String> _tipoFiltroNotifier = ValueNotifier('todos');

  @override
  void dispose() {
    _filtroNotifier.dispose();
    _tipoFiltroNotifier.dispose();
    _buscaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F8),
      appBar: const AppBarPadrao(
        titulo: 'Moradores e Porteiros para Chat',
        titleWidget: Text("Usuários"),
      ),
      body: SafeArea(
        child: FutureBuilder<String?>(
          future: _buscarCondUsuario(),
          builder: (context, condSnapshot) {
            if (condSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final cond = condSnapshot.data;
            if (cond == null) {
              return const Center(child: Text('Condomínio não encontrado'));
            }

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('cond', isEqualTo: cond)
                  .where('ativo', isEqualTo: true)
                  .orderBy('nome')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final usuarios = snapshot.data?.docs ?? [];

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(3.0),
                      child: Column(
                        children: [
                          ValueListenableBuilder<String>(
                            valueListenable: _filtroNotifier,
                            builder: (_, filtro, __) {
                              final total = usuarios.where((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final role = (data['role'] ?? '').toString();
                                final nome = (data['nome'] ?? '')
                                    .toString()
                                    .toLowerCase();
                                final apartamento = (data['apartamento'] ?? '')
                                    .toString()
                                    .toLowerCase();
                                final bloco = (data['bloco'] ?? '')
                                    .toString()
                                    .toLowerCase();
                                final tipo = _tipoFiltroNotifier.value;

                                if (role == 'sindico') return false;

                                final tipoMatch =
                                    (tipo == 'todos' ||
                                    (tipo == 'morador' && role == 'morador') ||
                                    (tipo == 'porteiro' && role == 'porteiro'));

                                return tipoMatch &&
                                    (nome.contains(filtro) ||
                                        apartamento.contains(filtro) ||
                                        bloco.contains(filtro));
                              }).length;

                              return _contadorUsuarios(total);
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ValueListenableBuilder2(
                        filtro: _filtroNotifier,
                        tipo: _tipoFiltroNotifier,
                        builder: (filtro, tipo) {
                          final filtrados = usuarios.where((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final role = (data['role'] ?? '').toString();
                            final nome = (data['nome'] ?? '')
                                .toString()
                                .toLowerCase();
                            final apartamento = (data['apartamento'] ?? '')
                                .toString()
                                .toLowerCase();
                            final bloco = (data['bloco'] ?? '')
                                .toString()
                                .toLowerCase();

                            if (role == 'sindico') return false;

                            final tipoMatch =
                                (tipo == 'todos' ||
                                (tipo == 'morador' && role == 'morador') ||
                                (tipo == 'porteiro' && role == 'porteiro'));

                            return tipoMatch &&
                                (nome.contains(filtro) ||
                                    apartamento.contains(filtro) ||
                                    bloco.contains(filtro));
                          }).toList();

                          if (filtrados.isEmpty) {
                            return const Center(
                              child: Text('Nenhum usuário encontrado'),
                            );
                          }

                          return ListView.builder(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              MediaQuery.of(context).padding.bottom + 80,
                            ),
                            itemCount: filtrados.length,
                            itemBuilder: (context, index) {
                              final doc = filtrados[index];
                              final data = doc.data() as Map<String, dynamic>;
                              final role = (data['role'] ?? '').toString();

                              return _MoradorCard(
                                id: doc.id,
                                nome: data['nome'] ?? 'Sem nome',
                                apartamento: role == 'morador'
                                    ? data['apartamento']?.toString() ?? '-'
                                    : 'Porteiro',
                                bloco: data['bloco']?.toString(),
                                cond: cond,
                                isPorteiro: role == 'porteiro',
                                photoUrl: data['photoUrl']?.toString() ?? '',
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _contadorUsuarios(int total) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF6A5AE0), Color(0xFFA452BA)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.people, color: Colors.white, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Total de usuários: $total',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _buscaController,
            onChanged: (value) => _filtroNotifier.value = value.toLowerCase(),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              prefixIcon: const Icon(Icons.search),
              hintText: 'Buscar usuário, bloco ou apartamento...',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<String>(
            valueListenable: _tipoFiltroNotifier,
            builder: (_, tipoSelecionado, __) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: _botaoFiltro('Todos', 'todos', tipoSelecionado),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _botaoFiltro('Morador', 'morador', tipoSelecionado),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _botaoFiltro(
                      'Porteiro',
                      'porteiro',
                      tipoSelecionado,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _botaoFiltro(String texto, String valor, String tipoSelecionado) {
    final bool ativo = valor == tipoSelecionado;
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: ativo ? Colors.deepPurple : Colors.grey.shade300,
        foregroundColor: ativo ? Colors.white : Colors.black,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: () {
        _tipoFiltroNotifier.value = valor;
      },
      child: Text(texto),
    );
  }
}

class _MoradorCard extends StatelessWidget {
  final String id;
  final String nome;
  final String apartamento;
  final String cond;
  final bool isPorteiro;
  final String? bloco;
  final String photoUrl;

  const _MoradorCard({
    required this.id,
    required this.nome,
    required this.apartamento,
    required this.cond,
    required this.photoUrl,
    this.bloco,
    this.isPorteiro = false,
  });

  @override
  Widget build(BuildContext context) {
    final temFoto = photoUrl.trim().isNotEmpty;
    final inicial = nome.isNotEmpty ? nome[0].toUpperCase() : '?';

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: isPorteiro
              ? Colors.orange.shade300
              : Colors.deepPurple.shade100,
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
                          fontWeight: FontWeight.w800,
                          color: isPorteiro ? Colors.white : Colors.deepPurple,
                        ),
                      );
                    },
                  )
                : Text(
                    inicial,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: isPorteiro ? Colors.white : Colors.deepPurple,
                    ),
                  ),
          ),
        ),
        title: Text(nome, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          isPorteiro
              ? 'Porteiro'
              : [
                  if ((bloco ?? '').trim().isNotEmpty) 'Bloco $bloco',
                  if (apartamento.trim().isNotEmpty) 'Ap $apartamento',
                ].join(' • '),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () async {
          final sindicoId = FirebaseAuth.instance.currentUser!.uid;

          final chatId = await ChatService().criarOuPegarChat(
            remetenteId: sindicoId,
            moradorId: id,
            moradorNome: nome,
            apartamento: apartamento,
            bloco: isPorteiro ? null : bloco,
            cond: cond,
            status: 'ativo',
          );

          if (!context.mounted) return;

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatPage(chatId: chatId, remetenteId: id),
            ),
          );
        },
      ),
    );
  }
}

class ValueListenableBuilder2 extends StatelessWidget {
  final ValueNotifier<String> filtro;
  final ValueNotifier<String> tipo;
  final Widget Function(String filtro, String tipo) builder;

  const ValueListenableBuilder2({
    super.key,
    required this.filtro,
    required this.tipo,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: filtro,
      builder: (_, f, __) {
        return ValueListenableBuilder<String>(
          valueListenable: tipo,
          builder: (_, t, __) {
            return builder(f, t);
          },
        );
      },
    );
  }
}
