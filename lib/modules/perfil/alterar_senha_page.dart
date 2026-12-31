import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/auth/login_page.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class AlterarSenhaPage extends StatefulWidget {
  const AlterarSenhaPage({super.key});

  @override
  State<AlterarSenhaPage> createState() => _AlterarSenhaPageState();
}

class _AlterarSenhaPageState extends State<AlterarSenhaPage> {
  final _senhaAtualCtrl = TextEditingController();
  final _novaSenhaCtrl = TextEditingController();

  bool _loading = false;
  bool _verAtual = false;
  bool _verNova = false;

  String? _erroAtual;
  String? _erroNova;
  String? _erroGeral;

  @override
  void dispose() {
    _senhaAtualCtrl.dispose();
    _novaSenhaCtrl.dispose();
    super.dispose();
  }

  void _validar() {
    final atual = _senhaAtualCtrl.text;
    final nova = _novaSenhaCtrl.text.trim();

    _erroGeral = null;
    _erroAtual = null;
    _erroNova = null;

    if (atual.isEmpty) _erroAtual = 'Digite sua senha atual.';

    if (nova.isEmpty) {
      _erroNova = 'Digite a nova senha.';
    } else if (nova.length < 8) {
      _erroNova = 'A nova senha deve ter no mínimo 8 caracteres.';
    }

    if (atual.isNotEmpty && nova.isNotEmpty && atual == nova) {
      _erroNova = 'A nova senha não pode ser igual à senha atual.';
    }
  }

  Future<void> _salvar() async {
    setState(() {
      _validar();
    });

    if (_erroAtual != null || _erroNova != null) return;

    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;

    if (user == null || email == null || email.isEmpty) {
      setState(() => _erroGeral = 'Seu login não possui e-mail.');
      return;
    }

    setState(() {
      _loading = true;
      _erroGeral = null;
    });

    try {
      final cred = EmailAuthProvider.credential(
        email: email,
        password: _senhaAtualCtrl.text,
      );

      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(_novaSenhaCtrl.text.trim());

      // ✅ desloga e volta pro login por segurança
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Senha alterada. Faça login novamente.')),
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      setState(() {
        _erroGeral = null;

        switch (e.code) {
          case 'wrong-password':
          case 'invalid-credential':
          case 'invalid-login-credentials':
            _erroAtual = 'Senha atual incorreta.';
            break;

          case 'requires-recent-login':
            _erroGeral = 'Por segurança, faça login novamente e tente de novo.';
            break;

          case 'too-many-requests':
            _erroGeral =
                'Muitas tentativas. Aguarde um pouco e tente novamente.';
            break;

          case 'network-request-failed':
            _erroGeral = 'Sem conexão. Verifique a internet e tente novamente.';
            break;

          default:
            _erroGeral = 'Não foi possível alterar a senha. Tente novamente.';
            break;
        }
      });
    } catch (e) {
      setState(() => _erroGeral = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBarPadrao(titleWidget: Text('Alterar senha')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Header card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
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
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        color: Colors.deepPurple,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Atualize sua senha com segurança',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              if (_erroGeral != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.red.withOpacity(0.18)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.red,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _erroGeral!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Senha atual
              TextField(
                controller: _senhaAtualCtrl,
                enabled: !_loading,
                obscureText: !_verAtual,
                onChanged: (_) => setState(() {
                  _erroAtual = null;
                  _erroGeral = null;
                }),
                decoration: InputDecoration(
                  labelText: 'Senha atual',
                  errorText: _erroAtual,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  prefixIcon: const Icon(
                    Icons.lock_outline,
                    color: Colors.deepPurple,
                  ),
                  suffixIcon: IconButton(
                    onPressed: _loading
                        ? null
                        : () => setState(() => _verAtual = !_verAtual),
                    icon: Icon(
                      _verAtual ? Icons.visibility_off : Icons.visibility,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Nova senha
              TextField(
                controller: _novaSenhaCtrl,
                enabled: !_loading,
                obscureText: !_verNova,
                onChanged: (_) => setState(() {
                  _erroNova = null;
                  _erroGeral = null;
                }),
                decoration: InputDecoration(
                  labelText: 'Nova senha',
                  errorText: _erroNova,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  prefixIcon: const Icon(
                    Icons.lock_rounded,
                    color: Colors.deepPurpleAccent,
                  ),
                  suffixIcon: IconButton(
                    onPressed: _loading
                        ? null
                        : () => setState(() => _verNova = !_verNova),
                    icon: Icon(
                      _verNova ? Icons.visibility_off : Icons.visibility,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'A senha deve ter no mínimo 8 caracteres e ser diferente da atual.',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 12.5),
                ),
              ),

              const SizedBox(height: 18),

              // Botão salvar
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _loading ? null : _salvar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Salvar nova senha',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
