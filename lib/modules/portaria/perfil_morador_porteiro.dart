import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/achados_perdidos/pages/visualizar_imagem_page.dart';
import 'package:projeto_condomin/modules/correspondencias/pages/correspondencias_morador_page.dart';
import 'package:projeto_condomin/modules/visitantes/pages/sindico/visitantes_sindico_page.dart';
import 'package:projeto_condomin/services/user_cache_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../../models/users_model.dart';

class PerfilMoradorPorteiro extends StatelessWidget {
  final String userId;
  final UsersModel usuarioLogado;

  const PerfilMoradorPorteiro({
    super.key,
    required this.userId,
    required this.usuarioLogado,
  });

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F8),
      appBar: const AppBarPadrao(
        titulo: 'Perfil do Morador',
        titleWidget: Text('Perfil do Morador'),
      ),
      body: SafeArea(
        bottom: true,
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.data!.exists) {
              return const Center(child: Text('Morador não encontrado'));
            }

            final morador = UsersModel.fromFirestore(snapshot.data!);

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _cabecalho(context, morador),
                        const SizedBox(height: 28),
                        _cardAcessos(context, morador),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _cabecalho(BuildContext context, UsersModel morador) {
    final cachedUser = UserCacheService.getCachedUser(morador.id);
    final photoUrl = (cachedUser?['photoUrl'] ?? morador.photoUrl ?? '')
        .toString()
        .trim();

    final temFoto = photoUrl.isNotEmpty;
    final heroTag = 'porteiro_perfil_foto_${morador.id}';

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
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
                  radius: 42,
                  backgroundColor: Colors.deepPurple.shade100,
                  child: ClipOval(
                    child: temFoto
                        ? Image.network(
                            photoUrl,
                            width: 84,
                            height: 84,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) {
                              return const Icon(
                                Icons.person,
                                size: 48,
                                color: Colors.deepPurple,
                              );
                            },
                          )
                        : const Icon(
                            Icons.person,
                            size: 48,
                            color: Colors.deepPurple,
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              morador.nome,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                if ((morador.apartamento ?? '').trim().isNotEmpty)
                  _infoChip(
                    icon: Icons.home_outlined,
                    label: (morador.bloco ?? '').trim().isNotEmpty
                        ? 'Bloco ${morador.bloco} • Ap ${morador.apartamento}'
                        : 'Ap ${morador.apartamento}',
                  ),
                if ((morador.telefone ?? '').trim().isNotEmpty)
                  _infoChip(
                    icon: Icons.phone_outlined,
                    label: _formatarTelefone(morador.telefone!),
                  ),
                if ((morador.email ?? '').trim().isNotEmpty)
                  _infoChip(icon: Icons.mail_outline, label: morador.email!),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardAcessos(BuildContext context, UsersModel morador) {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 1.1,
      ),
      children: [
        _cardMenu(
          icon: Icons.mail_outline,
          titulo: 'Correspondências',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CorrespondenciasMoradorPage(
                  userId: morador.id,
                  cond: morador.cond,
                ),
              ),
            );
          },
        ),
        _cardMenu(
          icon: Icons.badge_outlined,
          titulo: 'Visitantes',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => VisitantesSindicoPage(
                  usuarioLogado: usuarioLogado,
                  moradorSelecionado: morador,
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _cardMenu({
    required IconData icon,
    required String titulo,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: Colors.deepPurple),
              const SizedBox(height: 12),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoChip({required IconData icon, required String label}) {
    return Container(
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
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
