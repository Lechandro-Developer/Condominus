import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class TermosUsoPage extends StatelessWidget {
  const TermosUsoPage({super.key});

  // Função para abrir versão completa online
  Future<void> _abrirOnline() async {
    final uri = Uri.parse(
      'https://condominus-f09cf.web.app/terms.html', // link para versão online
    );

    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarPadrao(titleWidget: const Text('Termos de Uso')),
      backgroundColor: const Color(0xFFF6F2F8),
      body: const Padding(
        padding: EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Text(
'''
TERMOS DE USO — Condôminus

Última atualização: Fevereiro de 2026

O aplicativo Condôminus disponibiliza aos usuários funcionalidades para gerenciamento e comunicação interna do condomínio, mediante aceitação destes Termos de Uso.

1. ACEITE
Ao utilizar o aplicativo, você concorda com estes termos, incluindo coleta e uso de dados conforme descrito na Política de Privacidade.

2. RESPONSABILIDADES DO USUÁRIO
• Utilizar o aplicativo apenas para fins legais.
• Não compartilhar login ou senhas.
• Manter atualizados os dados cadastrais.

3. CONTEÚDO
O conteúdo gerado pelo usuário é de sua responsabilidade. O aplicativo não se responsabiliza por informações incorretas ou ilegais.

4. LIMITAÇÃO DE RESPONSABILIDADE
O aplicativo não garante disponibilidade contínua e isenta-se de qualquer dano direto ou indireto decorrente do uso do sistema.

5. MODIFICAÇÕES
Estes Termos podem ser atualizados a qualquer momento. Notificações serão enviadas pelo aplicativo.

6. LEGISLAÇÃO
Estes Termos seguem a legislação brasileira vigente, especialmente a LGPD.

CONTATO
condominusoficial@gmail.com
''',
            style: TextStyle(fontSize: 15, height: 1.5),
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(14),
        child: ElevatedButton(
          onPressed: _abrirOnline,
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
    );
  }
}
