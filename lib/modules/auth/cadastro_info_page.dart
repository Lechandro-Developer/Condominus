import 'package:flutter/material.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class CadastroInfoPage extends StatelessWidget {
  const CadastroInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBarPadrao(
        titleWidget: Text('Sobre o Cadastro'),
      ),
      backgroundColor: const Color(0xFFF6F2F8),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            SizedBox(height: 30),

            _InfoCard(
              icon: Icons.admin_panel_settings_outlined,
              title: 'Cadastro realizado pelo Síndico',
              description:
                  'O Síndico ou Gestor do condomínio pode criar sua conta '
                  'diretamente no sistema. Após isso, você receberá as '
                  'informações para acessar o aplicativo.',
            ),

            SizedBox(height: 16),

            _InfoCard(
              icon: Icons.person_add_alt_1_outlined,
              title: 'Cadastro com aprovação do Síndico',
              description:
                  'Você pode realizar seu cadastro normalmente no aplicativo. '
                  'Após isso, é necessário que o Síndico autorize seu e-mail '
                  'e vincule sua conta ao condomínio para liberar o acesso.',
            ),

            SizedBox(height: 16),

            _InfoCard(
              icon: Icons.lock_outline,
              title: 'Acesso restrito e seguro',
              description:
                  'O acesso ao Condôminus é permitido apenas para moradores '
                  'autorizados pelo Síndico. Isso garante mais segurança e '
                  'organização para o condomínio.',
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 28, color: const Color(0xFF5B3E8C)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}