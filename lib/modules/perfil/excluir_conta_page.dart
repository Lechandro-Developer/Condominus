import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/auth/login_page.dart';
import 'package:projeto_condomin/services/users_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class ExcluirContaPage extends StatefulWidget {
  const ExcluirContaPage({super.key});

  @override
  State<ExcluirContaPage> createState() => _ExcluirContaPageState();
}

class _ExcluirContaPageState extends State<ExcluirContaPage> {
  final _senhaCtrl = TextEditingController();

  bool _confirmou = false;
  bool _loading = false;
  bool _verSenha = false;

  @override
  void dispose() {
    _senhaCtrl.dispose();
    super.dispose();
  }

  Future<void> _excluir() async {
    if (!_confirmou) return;

    final senha = _senhaCtrl.text.trim();
    if (senha.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Digite sua senha para confirmar.')),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      await UserService.excluirMinhaConta(senha: senha);

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Conta excluída com sucesso.')),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final msg = switch (e.code) {
        'wrong-password' => 'Senha incorreta.',
        'requires-recent-login' => 'Faça login novamente e tente de novo.',
        _ => 'Erro ao excluir conta',
      };
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const roxo = Color(0xFF5B2EFF);

    final canSubmit = _confirmou && !_loading;

    return Scaffold(
      appBar: const AppBarPadrao(titleWidget: Text('Excluir conta')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
        children: [
          // Top "zona de perigo"
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.06),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.red.withOpacity(0.18)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Atenção: esta ação é irreversível.\n'
                    'Você perderá o acesso ao app. Alguns registros podem permanecer '
                    'no condomínio para histórico (ex.: “Usuário excluído”).',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Colors.grey.shade900,
                      height: 1.25,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Senha
          Text(
            'Confirme sua identidade',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: Colors.grey.shade900,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _senhaCtrl,
            enabled: !_loading,
            obscureText: !_verSenha,
            decoration: InputDecoration(
              labelText: 'Senha',
              hintText: 'Digite sua senha',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              prefixIcon: Icon(
                Icons.lock_rounded,
                color: roxo.withOpacity(0.9),
              ),
              suffixIcon: IconButton(
                onPressed: _loading
                    ? null
                    : () => setState(() => _verSenha = !_verSenha),
                icon: Icon(
                  _verSenha ? Icons.visibility_off : Icons.visibility,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Checkbox
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.03),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black.withOpacity(0.06)),
            ),
            child: CheckboxListTile(
              value: _confirmou,
              onChanged: _loading
                  ? null
                  : (v) => setState(() => _confirmou = v ?? false),
              title: const Text(
                'Entendi que é irreversível',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              subtitle: Text(
                'Ao confirmar, o botão “Excluir minha conta” será liberado.',
                style: TextStyle(color: Colors.grey.shade700, fontSize: 12.5),
              ),
              activeColor: roxo,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 2,
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Texto extra (opcional, mas deixa bem “premium”)
          Text(
            'Dica: se você só quer sair do condomínio, fale com o síndico/admin para remover seu acesso.',
            style: TextStyle(
              color: Colors.grey.shade700,
              height: 1.25,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),

      // Botão inferior fixo (estilo prime)
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(color: Colors.black.withOpacity(0.06)),
            ),
          ),
          child: SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: canSubmit ? _excluir : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.red.withOpacity(0.30),
                disabledForegroundColor: Colors.white.withOpacity(0.85),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.delete_forever_rounded),
              label: Text(
                _loading ? 'Excluindo...' : 'Excluir minha conta',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
