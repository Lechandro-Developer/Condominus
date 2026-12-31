import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:projeto_condomin/models/users_model.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/pdf_page.dart';
import 'package:projeto_condomin/modules/moradores/adicionar_morador_page.dart';
import 'package:projeto_condomin/modules/moradores/perfil_morador_page.dart';
import 'package:projeto_condomin/modules/portaria/perfil_morador_porteiro.dart';
import 'package:projeto_condomin/services/moradores_excel_service.dart';
import 'package:projeto_condomin/services/moradores_pdf_service.dart';
import 'package:projeto_condomin/services/user_cache_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/formatadores/text_formatters.dart';
import 'package:projeto_condomin/shared/widgets/inputs/app_inputs.dart';
import 'package:projeto_condomin/shared/widgets/sindico_only.dart';
import 'package:share_plus/share_plus.dart';

Future<String?> _buscarCondUsuario() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return null;

  final doc = await FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .get();
  return doc.data()?['cond'];
}

Future<UsersModel?> _buscarUsuarioLogado() async {
  final fbUser = FirebaseAuth.instance.currentUser;
  if (fbUser == null) return null;

  final doc = await FirebaseFirestore.instance
      .collection('users')
      .doc(fbUser.uid)
      .get();
  if (!doc.exists) return null;

  return UsersModel.fromFirestore(doc);
}

Future<String?> _buscarRoleUsuario() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return null;

  final doc = await FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .get();
  return doc.data()?['role'];
}

class MoradoresPage extends StatefulWidget {
  const MoradoresPage({super.key});

  @override
  State<MoradoresPage> createState() => _MoradoresPageState();
}

class _MoradoresPageState extends State<MoradoresPage> {
  final TextEditingController _buscaController = TextEditingController();
  final ValueNotifier<String> _filtroNotifier = ValueNotifier('');
  final ValueNotifier<String?> _blocoNotifier = ValueNotifier(null);
  final ValueNotifier<String> _statusNotifier = ValueNotifier('ativos');

  final _pdfService = MoradoresPdfService();
  final _excelService = MoradoresExcelService();

  @override
  void dispose() {
    _filtroNotifier.dispose();
    _blocoNotifier.dispose();
    _statusNotifier.dispose();
    _buscaController.dispose();
    super.dispose();
  }

  Widget _statusDropdown(String statusSelecionado) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: statusSelecionado,
          dropdownColor: const Color(0xFF8E58C7),
          borderRadius: BorderRadius.circular(16),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white,
          ),
          isExpanded: true,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          items: const [
            DropdownMenuItem(value: 'ativos', child: Text('Ativos')),
            DropdownMenuItem(value: 'inativos', child: Text('Inativos')),
            DropdownMenuItem(value: 'todos', child: Text('Todos')),
          ],
          onChanged: (value) {
            if (value != null) {
              _statusNotifier.value = value;
            }
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(titulo: 'Status', label: 'Ativos'),
              _buildDropdownSelected(titulo: 'Status', label: 'Inativos'),
              _buildDropdownSelected(titulo: 'Status', label: 'Todos'),
            ];
          },
        ),
      ),
    );
  }

  Widget _blocoDropdown(List<String> blocos, String? blocoSelecionado) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: blocoSelecionado,
          dropdownColor: const Color(0xFF8E58C7),
          borderRadius: BorderRadius.circular(16),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white,
          ),
          isExpanded: true,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          items: [
            const DropdownMenuItem(value: null, child: Text('Todos')),
            ...blocos.map(
              (b) => DropdownMenuItem(value: b, child: Text('Bloco $b')),
            ),
          ],
          onChanged: (value) {
            _blocoNotifier.value = value;
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(titulo: 'Blocos', label: 'Todos'),
              ...blocos.map(
                (b) =>
                    _buildDropdownSelected(titulo: 'Blocos', label: 'Bloco $b'),
              ),
            ];
          },
        ),
      ),
    );
  }

  Widget _buildDropdownSelected({
    required String titulo,
    required String label,
  }) {
    return Row(
      children: [
        Text(
          titulo,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.14),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  List<QueryDocumentSnapshot> _filtrarMoradores({
    required List<QueryDocumentSnapshot> moradores,
    required String filtro,
    required String? blocoSelecionado,
    required String statusSelecionado,
  }) {
    return moradores.where((doc) {
      final data = doc.data() as Map<String, dynamic>;

      final nome = (data['nome'] ?? '').toString().toLowerCase();
      final apt = (data['apartamento'] ?? '').toString().toLowerCase();
      final bloco = (data['bloco'] ?? '').toString().toLowerCase();
      final ativo = data['ativo'] != false;

      final termo = filtro.trim().toLowerCase();

      final matchBusca =
          termo.isEmpty ||
          nome.contains(termo) ||
          apt.contains(termo) ||
          bloco.contains(termo);

      final matchBloco = blocoSelecionado == null
          ? true
          : bloco == blocoSelecionado.toLowerCase();

      final matchStatus = switch (statusSelecionado) {
        'ativos' => ativo,
        'inativos' => !ativo,
        _ => true,
      };

      return matchBusca && matchBloco && matchStatus;
    }).toList();
  }

  Future<void> _mostrarAcoesArquivo({
    required File arquivo,
    required String titulo,
    required bool isPdf,
  }) async {
    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                if (isPdf)
                  ListTile(
                    leading: const Icon(Icons.visibility_rounded),
                    title: const Text('Visualizar no app'),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        this.context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PdfViewerPage(url: arquivo.path, titulo: titulo),
                        ),
                      );
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.open_in_new_rounded),
                  title: const Text('Abrir em outro app'),
                  onTap: () async {
                    Navigator.pop(context);
                    await OpenFilex.open(arquivo.path);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.share_rounded),
                  title: const Text('Compartilhar'),
                  onTap: () async {
                    Navigator.pop(context);
                    await Share.shareXFiles(
                      [XFile(arquivo.path)],
                      text: titulo,
                      subject: titulo,
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _exportarPdf({
    required List<QueryDocumentSnapshot> docs,
    required String cond,
  }) async {
    if (docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhum morador para exportar')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return const PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.6),
                ),
                SizedBox(width: 16),
                Expanded(child: Text('Gerando PDF, aguarde...')),
              ],
            ),
          ),
        );
      },
    );

    try {
      final moradores = docs
          .map((doc) => UsersModel.fromFirestore(doc))
          .toList();

      final arquivo = await _pdfService.gerarPdfMoradores(
        moradores: moradores,
        tituloRelatorio: 'Relatório de Moradores',
        nomeCondominio: cond,
        filtroBloco: _blocoNotifier.value,
        filtroStatus: _statusNotifier.value,
        filtroBusca: _filtroNotifier.value,
      );

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('PDF gerado com sucesso')));

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo: 'Moradores',
        isPdf: true,
      );
    } catch (e) {
      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao gerar PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _exportarExcel({
    required List<QueryDocumentSnapshot> docs,
    required String cond,
  }) async {
    if (docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nenhum morador para exportar')),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return const PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.6),
                ),
                SizedBox(width: 16),
                Expanded(child: Text('Gerando Excel, aguarde...')),
              ],
            ),
          ),
        );
      },
    );

    try {
      final moradores = docs
          .map((doc) => UsersModel.fromFirestore(doc))
          .toList();

      final arquivo = await _excelService.gerarExcelMoradores(
        moradores: moradores,
        nomeCondominio: cond,
      );

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Excel gerado com sucesso')));

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo: 'Moradores Excel',
        isPdf: false,
      );
    } catch (e) {
      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao gerar Excel: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _header({
    required BuildContext context,
    required int total,
    required List<String> blocos,
    required String? blocoSelecionado,
    required String roleUsuario,
    required String statusSelecionado,
    required List<QueryDocumentSnapshot> filtrados,
    required String cond,
  }) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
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
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.people, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Moradores',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  Text(
                    '$total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const Spacer(),

              // 🔥 AQUI FICA IGUAL RESERVAS
              if (roleUsuario == 'sindico')
                Row(
                  children: [
                    InkWell(
                      onTap: () async {
                        await _exportarPdf(docs: filtrados, cond: cond);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.picture_as_pdf_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    InkWell(
                      onTap: () async {
                        await _exportarExcel(docs: filtrados, cond: cond);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1D6F42),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Image.asset(
                            'assets/images/excel.png',
                            width: 26,
                            height: 26,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _buscaController,
            decoration: InputDecoration(
              hintText: 'Buscar morador ou apartamento...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (v) => _filtroNotifier.value = v.toLowerCase(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _statusDropdown(statusSelecionado)),
              const SizedBox(width: 10),
              Expanded(child: _blocoDropdown(blocos, blocoSelecionado)),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  void _abrirAutorizarEmail(BuildContext context) {
    final emailController = TextEditingController();
    final aptController = TextEditingController();
    final blocoController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.55,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 20,
                    right: 20,
                    top: 10,
                    bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                  ),
                  child: ListView(
                    controller: scrollController,
                    children: [
                      Center(
                        child: Container(
                          width: 45,
                          height: 5,
                          margin: const EdgeInsets.only(bottom: 18),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                      const Text(
                        "Autorizar morador",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Digite o email usado no cadastro e o apartamento para liberar o acesso.",
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 28),
                      AppEmailField(controller: emailController),
                      const SizedBox(height: 18),
                      AppApartamentoField(controller: aptController),
                      const SizedBox(height: 18),
                      AppBlocoField(controller: blocoController),
                      const SizedBox(height: 30),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          "Autorizar acesso",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () async {
                          final cond = await _buscarCondUsuario();

                          final query = await FirebaseFirestore.instance
                              .collection('users')
                              .where(
                                'email',
                                isEqualTo: emailController.text
                                    .trim()
                                    .toLowerCase(),
                              )
                              .limit(1)
                              .get();

                          if (query.docs.isEmpty) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Usuário não encontrado"),
                              ),
                            );
                            return;
                          }

                          final bloco = blocoController.text.trim().isEmpty
                              ? null
                              : AppTextFormatters.toUpperCase(
                                  blocoController.text,
                                );

                          await query.docs.first.reference.update({
                            'role': 'morador',
                            'cond': cond,
                            'bloco': bloco,
                            'apartamento': aptController.text.trim(),
                            'ativo': true,
                          });

                          if (!mounted) return;

                          Navigator.pop(context);

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Morador autorizado com sucesso"),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: Future.wait([
        _buscarCondUsuario(),
        _buscarRoleUsuario(),
        _buscarUsuarioLogado(),
      ]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final cond = snapshot.data?[0] as String?;
        final roleUsuario = snapshot.data?[1] as String?;
        final usuarioLogado = snapshot.data?[2] as UsersModel?;

        if (cond == null || roleUsuario == null || usuarioLogado == null) {
          return const Scaffold(
            body: Center(child: Text('Erro ao carregar dados do usuário')),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF2F4F8),
          appBar: AppBarPadrao(
            titulo: 'Moradores',
            titleWidget: const Text("Moradores"),
            actions: [
              SindicoOnly(
                child: PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (value) async {
                    if (value == 'autorizar') {
                      _abrirAutorizarEmail(context);
                    }

                    if (value == 'adicionar') {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AdicionarMoradorPage(),
                        ),
                      );
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'autorizar',
                      child: Row(
                        children: [
                          Icon(
                            Icons.mark_email_read_outlined,
                            color: Colors.green,
                          ),
                          SizedBox(width: 8),
                          Text('Autorizar morador'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'adicionar',
                      child: Row(
                        children: [
                          Icon(Icons.person_add, color: Colors.deepPurple),
                          SizedBox(width: 8),
                          Text('Adicionar morador'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('cond', isEqualTo: cond)
                  .where('role', isEqualTo: 'morador')
                  .orderBy('apartamento')
                  .snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final moradores = snap.data!.docs;

                final blocos =
                    moradores
                        .map(
                          (doc) => (doc.data() as Map<String, dynamic>)['bloco']
                              ?.toString(),
                        )
                        .where((b) => b != null && b.isNotEmpty)
                        .map((b) => b!)
                        .toSet()
                        .toList()
                      ..sort();

                return Column(
                  children: [
                    ValueListenableBuilder<String>(
                      valueListenable: _filtroNotifier,
                      builder: (_, filtro, __) {
                        return ValueListenableBuilder<String?>(
                          valueListenable: _blocoNotifier,
                          builder: (_, blocoSelecionado, __) {
                            return ValueListenableBuilder<String>(
                              valueListenable: _statusNotifier,
                              builder: (_, statusSelecionado, __) {
                                final filtrados = _filtrarMoradores(
                                  moradores: moradores,
                                  filtro: filtro,
                                  blocoSelecionado: blocoSelecionado,
                                  statusSelecionado: statusSelecionado,
                                );

                                return _header(
                                  context: context,
                                  total: filtrados.length,
                                  blocos: blocos,
                                  blocoSelecionado: blocoSelecionado,
                                  roleUsuario: roleUsuario,
                                  statusSelecionado: statusSelecionado,
                                  filtrados: filtrados,
                                  cond: cond,
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                    Expanded(
                      child: ValueListenableBuilder<String>(
                        valueListenable: _filtroNotifier,
                        builder: (_, filtro, __) {
                          return ValueListenableBuilder<String?>(
                            valueListenable: _blocoNotifier,
                            builder: (_, blocoSelecionado, __) {
                              return ValueListenableBuilder<String>(
                                valueListenable: _statusNotifier,
                                builder: (_, statusSelecionado, __) {
                                  final filtrados = _filtrarMoradores(
                                    moradores: moradores,
                                    filtro: filtro,
                                    blocoSelecionado: blocoSelecionado,
                                    statusSelecionado: statusSelecionado,
                                  );

                                  if (filtrados.isEmpty) {
                                    return const Center(
                                      child: Text('Nenhum morador encontrado'),
                                    );
                                  }

                                  return ListView.builder(
                                    padding: const EdgeInsets.all(16),
                                    itemCount: filtrados.length,
                                    itemBuilder: (_, index) {
                                      final doc = filtrados[index];
                                      final data =
                                          doc.data() as Map<String, dynamic>;

                                      return _MoradorCard(
                                        id: doc.id,
                                        nome: data['nome'] ?? 'Sem nome',
                                        apartamento:
                                            data['apartamento']?.toString() ??
                                            '-',
                                        bloco: data['bloco']?.toString(),
                                        ativo: data['ativo'] != false,
                                        roleUsuario: roleUsuario,
                                        usuarioLogado: usuarioLogado,
                                        fotoUrlFallback:
                                            (data['photoUrl'] ?? '').toString(),
                                      );
                                    },
                                  );
                                },
                              );
                            },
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
  }
}

class _MoradorCard extends StatelessWidget {
  final String id;
  final String nome;
  final String apartamento;
  final String roleUsuario;
  final UsersModel usuarioLogado;
  final String? bloco;
  final bool ativo;
  final String fotoUrlFallback;

  const _MoradorCard({
    required this.id,
    required this.nome,
    required this.apartamento,
    required this.roleUsuario,
    required this.usuarioLogado,
    required this.bloco,
    required this.ativo,
    required this.fotoUrlFallback,
  });

  @override
  Widget build(BuildContext context) {
    final cachedUser = UserCacheService.getCachedUser(id);
    final cachedPhotoUrl = (cachedUser?['photoUrl'] ?? '').toString().trim();
    final photoUrl = cachedPhotoUrl.isNotEmpty
        ? cachedPhotoUrl
        : fotoUrlFallback.trim();

    final temFoto = photoUrl.isNotEmpty;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: ativo
              ? Colors.deepPurple.shade100
              : Colors.red.shade50,
          backgroundImage: temFoto ? NetworkImage(photoUrl) : null,
          child: !temFoto
              ? Icon(
                  Icons.person,
                  color: ativo ? Colors.deepPurple : Colors.red,
                )
              : null,
        ),
        title: Text(nome, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              bloco != null && bloco!.isNotEmpty
                  ? 'Bloco $bloco • Apto $apartamento'
                  : 'Apartamento $apartamento',
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: ativo
                    ? Colors.green.withOpacity(0.12)
                    : Colors.red.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                ativo ? 'Ativo' : 'Inativo',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ativo ? Colors.green : Colors.red,
                ),
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          if (roleUsuario == 'porteiro') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PerfilMoradorPorteiro(
                  userId: id,
                  usuarioLogado: usuarioLogado,
                ),
              ),
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PerfilMoradorPage(userId: id)),
            );
          }
        },
      ),
    );
  }
}
