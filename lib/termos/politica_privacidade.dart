import 'package:flutter/material.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:url_launcher/url_launcher.dart';

class PoliticaPrivacidadePage extends StatelessWidget {
  const PoliticaPrivacidadePage({super.key});

  Future<void> _abrirOnline(BuildContext context) async {
    final uri = Uri.parse('https://condominus-f09cf.web.app/landing/public/privacy.html');

    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);

      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível abrir a página no navegador.'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao abrir: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarPadrao(titleWidget: const Text('Política de Privacidade')),
      backgroundColor: const Color(0xFFF6F2F8),
      body: const Padding(
        padding: EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Text('''
POLÍTICA DE PRIVACIDADE — Condôminus

Última atualização: Fevereiro de 2026

O aplicativo Condôminus trata dados pessoais conforme a legislação brasileira de proteção de dados.

CONTROLADOR
O controlador dos dados é o condomínio representado pelo síndico.

OPERADOR
A plataforma atua apenas como operadora técnica do sistema.

DADOS COLETADOS
• Nome
• Email
• Apartamento
• Visitantes autorizados
• Registros de reservas
• Avisos
• Ocorrências
• Chats internos
• Enquetes e assembleias

FINALIDADE
Gerenciamento e comunicação interna do condomínio.

COMPARTILHAMENTO
Os dados são compartilhados apenas entre moradores, síndico e porteiro conforme funcionamento do condomínio.

ARMAZENAMENTO
Os dados são armazenados em servidores seguros na nuvem.

EXCLUSÃO
O usuário pode solicitar exclusão da conta pelo aplicativo.

CONTATO
condominusoficial@gmail.com
''', style: TextStyle(fontSize: 15, height: 1.5)),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: ElevatedButton(
            onPressed: () => _abrirOnline(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5B3E8C),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text(
              'Abrir versão completa online',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
