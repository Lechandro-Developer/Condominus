import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:projeto_condomin/modules/achados_perdidos/pages/visualizar_imagem_page.dart';
import 'package:projeto_condomin/modules/advertencias/pages/advertencias_morador_page.dart';
import 'package:projeto_condomin/modules/correspondencias/pages/correspondencias_morador_page.dart';
import 'package:projeto_condomin/modules/documentos/pages/morador/pastas_documentos_page.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/pages/chat_page.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/services/chat_services.dart';
import 'package:projeto_condomin/modules/reclamacoes/pages/morador/reclamacoes_morador_page.dart';
import 'package:projeto_condomin/services/user_cache_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/formatadores/text_formatters.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/app_layout.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/responsive.dart';
import 'package:projeto_condomin/shared/widgets/sindico_only.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/users_model.dart';

class PerfilMoradorPage extends StatelessWidget {
  final String userId;

  const PerfilMoradorPage({super.key, required this.userId});

  String _formatarTelefone(String telefone) {
    final digits = telefone.replaceAll(RegExp(r'\D'), '');

    if (digits.length == 11) {
      return '(${digits.substring(0, 2)}) '
          '${digits.substring(2, 7)}-${digits.substring(7)}';
    }

    if (digits.length == 10) {
      return '(${digits.substring(0, 2)}) '
          '${digits.substring(2, 6)}-${digits.substring(6)}';
    }

    return telefone;
  }

  Future<void> _ligarParaMorador(BuildContext context, String telefone) async {
    final digits = telefone.replaceAll(RegExp(r'\D'), '');

    if (digits.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Telefone inválido')));
      return;
    }

    final uri = Uri.parse('tel:$digits');

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
      return;
    }

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Não foi possível abrir o discador')),
    );
  }

  Future<bool> _podeVerAcoesContato() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return false;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get();

    final role = (doc.data()?['role'] ?? '').toString().trim().toLowerCase();

    return role == 'sindico' || role == 'porteiro';
  }

  Future<void> _abrirWhatsApp(
    BuildContext context, {
    required String telefone,
    required String nome,
  }) async {
    final digits = telefone.replaceAll(RegExp(r'\D'), '');

    if (digits.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Telefone inválido')));
      return;
    }

    String numero = digits;

    if (numero.length == 10 || numero.length == 11) {
      numero = '55$numero';
    }

    final mensagem = Uri.encodeComponent('Olá, $nome! Tudo bem?');

    // 🔥 USE ESSE (IMPORTANTE)
    final uri = Uri.parse(
      'https://api.whatsapp.com/send?phone=$numero&text=$mensagem',
    );

    try {
      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication, // 🔥 ESSENCIAL
      );
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o WhatsApp')),
      );
    }
  }

  Future<void> _abrirChatComMorador(
    BuildContext context,
    UsersModel morador,
  ) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Usuário não autenticado')),
        );
        return;
      }

      final chatId = await ChatService().criarOuPegarChat(
        remetenteId: currentUser.uid,
        moradorId: morador.id,
        moradorNome: morador.nome,
        apartamento: (morador.apartamento ?? '').toString().trim(),
        bloco: (morador.bloco ?? '').toString().trim().isEmpty
            ? null
            : morador.bloco,
        cond: morador.cond,
        status: 'ativo',
      );

      if (!context.mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatPage(chatId: chatId, remetenteId: morador.id),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao abrir chat: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F8),
      appBar: AppBarPadrao(
        titulo: 'Perfil do Morador',
        titleWidget: const Text('Perfil do Morador'),
        actions: [
          SindicoOnly(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(userId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || !snapshot.data!.exists) {
                  return const SizedBox.shrink();
                }

                final data = snapshot.data!.data() as Map<String, dynamic>;
                final ativo = data['ativo'] != false;

                return PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (value) async {
                    if (value == 'toggle_ativo') {
                      final confirmar = await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: Text(
                            ativo ? 'Inativar conta' : 'Ativar conta',
                          ),
                          content: Text(
                            ativo
                                ? 'Deseja inativar esta conta? O morador perderá acesso ao app.'
                                : 'Deseja reativar esta conta?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancelar'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: Text(ativo ? 'Inativar' : 'Ativar'),
                            ),
                          ],
                        ),
                      );

                      if (confirmar != true) return;

                      try {
                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(userId)
                            .update({'ativo': !ativo});

                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              ativo
                                  ? 'Conta inativada com sucesso'
                                  : 'Conta ativada com sucesso',
                            ),
                          ),
                        );
                      } catch (_) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Erro ao alterar status da conta'),
                          ),
                        );
                      }
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem<String>(
                      value: 'toggle_ativo',
                      child: Row(
                        children: [
                          Icon(
                            ativo ? Icons.block : Icons.check_circle,
                            color: ativo ? Colors.red : Colors.green,
                          ),
                          const SizedBox(width: 10),
                          Text(ativo ? 'Inativar conta' : 'Ativar conta'),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final morador = UsersModel.fromFirestore(snapshot.data!);

          return AppLayout(
            scroll: true,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: r
                      .value(mobile: 640, tablet: 760, desktop: 920, wide: 980)
                      .toDouble(),
                ),
                child: Column(
                  children: [
                    FutureBuilder<bool>(
                      future: _podeVerAcoesContato(),
                      builder: (context, snapshot) {
                        final podeVer = snapshot.data ?? false;

                        return _cabecalho(
                          morador,
                          context,
                          podeVerAcoesContato: podeVer,
                        );
                      },
                    ),
                    SizedBox(height: r.gapXl),
                    _cardAcessos(context, morador),
                    SizedBox(height: r.gapXl),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _cabecalho(
    UsersModel morador,
    BuildContext context, {
    required bool podeVerAcoesContato,
  }) {
    final r = R.of(context);

    final cachedUser = UserCacheService.getCachedUser(morador.id);
    final photoUrl = (cachedUser?['photoUrl'] ?? morador.photoUrl ?? '')
        .toString()
        .trim();

    final temFoto = photoUrl.isNotEmpty;
    final heroTag = 'perfil_foto_${morador.id}';

    final telefoneValido = (morador.telefone ?? '').trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(
        r.value(mobile: 16, tablet: 18, desktop: 18, wide: 18).toDouble(),
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🔥 FOTO ESQUERDA
              GestureDetector(
                onTap: temFoto
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VisualizarImagemPage(
                              imageUrl: photoUrl,
                              heroTag: heroTag,
                              nome: morador.nome,
                            ),
                          ),
                        );
                      }
                    : null,
                child: Hero(
                  tag: heroTag,
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.deepPurple.shade100,
                    child: ClipOval(
                      child: temFoto
                          ? Image.network(
                              photoUrl,
                              fit: BoxFit.cover,
                              width: 80,
                              height: 80,
                            )
                          : const Icon(
                              Icons.person,
                              size: 40,
                              color: Colors.deepPurple,
                            ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // 🔥 INFOS AO LADO
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      morador.nome,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),

                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (morador.apartamento?.trim().isNotEmpty == true)
                          _infoChip(
                            icon: Icons.home_outlined,
                            label: morador.bloco?.trim().isNotEmpty == true
                                ? 'Bloco ${morador.bloco} • Ap ${morador.apartamento}'
                                : 'Ap ${morador.apartamento}',
                          ),

                        if (morador.telefone?.trim().isNotEmpty == true)
                          _infoChip(
                            icon: Icons.phone_outlined,
                            label: _formatarTelefone(morador.telefone!),
                          ),

                        if (morador.email?.trim().isNotEmpty == true)
                          SizedBox(
                            width: double.infinity,
                            child: _infoChip(
                              icon: Icons.mail_outline,
                              label: morador.email!,
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // STATUS
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: morador.ativo == false
                            ? Colors.red.withOpacity(0.1)
                            : Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            morador.ativo == false
                                ? Icons.block
                                : Icons.check_circle,
                            size: 14,
                            color: morador.ativo == false
                                ? Colors.red
                                : Colors.green,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            morador.ativo == false ? 'Inativo' : 'Ativo',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: morador.ativo == false
                                  ? Colors.red
                                  : Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // 🔥 BOTÃO EDITAR
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () => _editarMorador(context, morador),
              icon: const Icon(Icons.edit),
              label: const Text('Editar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // 🔥 BOTÕES LADO A LADO
          if (podeVerAcoesContato) ...[
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _abrirChatComMorador(context, morador),
                    icon: const Icon(Icons.chat_bubble_outline_rounded),
                    label: const Text('Chat'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.deepPurple,
                      side: const BorderSide(color: Colors.deepPurple),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 8),

                if (telefoneValido)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _ligarParaMorador(context, morador.telefone!),
                      icon: const Icon(Icons.call),
                      label: const Text('Ligar'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.green,
                        side: const BorderSide(color: Colors.green),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),

                const SizedBox(width: 8),

                if (telefoneValido)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _abrirWhatsApp(
                        context,
                        telefone: morador.telefone!,
                        nome: morador.nome,
                      ),
                      icon: const Icon(Icons.message),
                      label: const Text('Whats'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Color(0xFF128C7E),
                        side: BorderSide(color: Color(0xFF128C7E)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _cardAcessos(BuildContext context, UsersModel morador) {
    final r = R.of(context);

    final cols = r.value(mobile: 2, tablet: 3, desktop: 4, wide: 4);
    final ratio = r
        .value(mobile: 1.05, tablet: 1.12, desktop: 1.15, wide: 1.15)
        .toDouble();

    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        mainAxisSpacing: r.gapMd,
        crossAxisSpacing: r.gapMd,
        childAspectRatio: ratio,
      ),
      children: [
        _cardMenu(context, Icons.folder, 'Documentos', () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PastasDocumentosPage(user: morador),
            ),
          );
        }),
        _cardMenu(context, Icons.gpp_maybe_outlined, 'Advertências', () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdvertenciasMoradorPage(
                userId: morador.id,
                cond: morador.cond,
              ),
            ),
          );
        }),
        _cardMenu(context, Icons.mail_outline_rounded, 'Correspondências', () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CorrespondenciasMoradorPage(
                userId: morador.id,
                cond: morador.cond,
              ),
            ),
          );
        }),
        _cardMenu(context, Icons.report_problem_outlined, 'Reclamações', () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ReclamacoesMoradorPage(
                userId: morador.id,
                cond: morador.cond,
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _cardMenu(
    BuildContext context,
    IconData icon,
    String titulo,
    VoidCallback onTap,
  ) {
    final r = R.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: EdgeInsets.all(
          r.value(mobile: 14, tablet: 16, desktop: 16, wide: 16).toDouble(),
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: r
                  .value(mobile: 60, tablet: 66, desktop: 66, wide: 66)
                  .toDouble(),
              height: r
                  .value(mobile: 52, tablet: 58, desktop: 58, wide: 58)
                  .toDouble(),
              decoration: BoxDecoration(
                color: Colors.deepPurple.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                size: r
                    .value(mobile: 26, tablet: 28, desktop: 28, wide: 28)
                    .toDouble(),
                color: Colors.deepPurple,
              ),
            ),
            const Spacer(),
            Text(
              titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: r.body),
            ),
            SizedBox(height: r.gapXs),
            Text(
              'Acessar',
              style: TextStyle(color: Colors.grey[700], fontSize: r.small),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editarMorador(BuildContext context, UsersModel morador) async {
    final r = R.of(context);

    final nomeController = TextEditingController(text: morador.nome);
    final aptoController = TextEditingController(
      text: morador.apartamento ?? '',
    );
    final emailController = TextEditingController(text: morador.email ?? '');
    final blocoController = TextEditingController(text: morador.bloco ?? '');
    final telefoneController = TextEditingController(
      text: morador.telefone ?? '',
    );

    final formKey = GlobalKey<FormState>();
    bool salvando = false;

    bool isSindico = false;

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final role = (doc.data()?['role'] ?? '').toString().trim().toLowerCase();
      isSindico = role == 'sindico';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> salvar() async {
              if (salvando) return;
              if (!formKey.currentState!.validate()) return;

              setModalState(() => salvando = true);

              try {
                final Map<String, dynamic> dados = {
                  'telefone': telefoneController.text.trim().isEmpty
                      ? null
                      : telefoneController.text.replaceAll(RegExp(r'\D'), ''),
                  'email': emailController.text.trim().toLowerCase(),
                };

                if (isSindico) {
                  dados['nome'] = AppTextFormatters.toTitleCase(
                    nomeController.text,
                  );
                  dados['apartamento'] = aptoController.text.trim();
                  dados['bloco'] = blocoController.text.trim().isEmpty
                      ? null
                      : AppTextFormatters.toUpperCase(blocoController.text);
                }

                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(morador.id)
                    .update(dados);

                if (context.mounted) Navigator.pop(context);
              } catch (_) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Erro ao salvar alterações')),
                );
                setModalState(() => salvando = false);
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 46,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        SizedBox(height: r.gapMd),
                        Text(
                          'Editar Morador',
                          style: TextStyle(
                            fontSize: r
                                .value(
                                  mobile: 16,
                                  tablet: 18,
                                  desktop: 18,
                                  wide: 18,
                                )
                                .toDouble(),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: r.gapLg),
                        TextFormField(
                          controller: nomeController,
                          textCapitalization: TextCapitalization.words,
                          inputFormatters: [AppTextFormatters.nomeTitleCase()],
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Informe o nome'
                              : null,
                          decoration: InputDecoration(
                            labelText: 'Nome',
                            suffixIcon: !isSindico
                                ? const Icon(Icons.lock_outline)
                                : null,
                          ),
                          enabled: !salvando && isSindico,
                        ),
                        SizedBox(height: r.gapMd),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: blocoController,
                                textCapitalization:
                                    TextCapitalization.characters,
                                inputFormatters: [
                                  AppTextFormatters.upperCase(),
                                ],
                                decoration: InputDecoration(
                                  labelText: 'Bloco (opcional)',
                                  suffixIcon: !isSindico
                                      ? const Icon(Icons.lock_outline)
                                      : null,
                                ),
                                enabled: !salvando && isSindico,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: aptoController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? 'Informe o apartamento'
                                    : null,
                                decoration: InputDecoration(
                                  labelText: 'Apartamento',
                                  suffixIcon: !isSindico
                                      ? const Icon(Icons.lock_outline)
                                      : null,
                                ),
                                enabled: !salvando && isSindico,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: r.gapMd),
                        TextFormField(
                          controller: telefoneController,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            TelefoneInputFormatter(),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Telefone',
                          ),
                          enabled: !salvando,
                        ),
                        TextFormField(
                          enabled: false,
                          controller: emailController,
                          keyboardType: TextInputType.emailAddress,
                          textCapitalization: TextCapitalization.none,
                          inputFormatters: [AppTextFormatters.emailLowerCase()],
                          decoration: const InputDecoration(labelText: 'Email'),
                        ),
                        SizedBox(height: r.gapLg),
                        SafeArea(
                          child: SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: ElevatedButton(
                              onPressed: salvando ? null : salvar,
                              child: salvando
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Salvar alterações'),
                            ),
                          ),
                        ),
                        SizedBox(height: r.gapLg),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

Widget _infoChip({required IconData icon, required String label}) {
  return Container(
    constraints: const BoxConstraints(maxWidth: double.infinity),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.deepPurple.withOpacity(0.08),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.deepPurple),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}
