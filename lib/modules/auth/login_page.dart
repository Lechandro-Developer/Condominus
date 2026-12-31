import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/models/users_model.dart';
import 'package:projeto_condomin/modules/auth/auth_gate.dart';
import 'package:projeto_condomin/modules/auth/cadastro_info_page.dart';
import 'package:projeto_condomin/modules/auth/cadastro_page.dart';
import 'package:projeto_condomin/modules/auth/esqueci_senha_page.dart';
import 'package:projeto_condomin/reestrutura/migration_service.dart';
import 'package:projeto_condomin/shared/widgets/formatadores/text_formatters.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  String? emailError;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final emailController = TextEditingController();
  final senhaController = TextEditingController();

  bool ocultarSenha = true;
  bool carregando = false;

  String? _validarEmail(String email) {
    final s = email.trim();

    if (s.isEmpty) return 'Informe o e-mail';

    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(s)) {
      return 'E-mail inválido';
    }

    return null;
  }

  @override
  void dispose() {
    emailController.dispose();
    senhaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F2F8),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.asset(
                  'assets/images/logo_splash_condominus.png',
                  height: 300,
                  fit: BoxFit.contain,
                ),

                const Text(
                  'E-mail',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),

                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  textCapitalization: TextCapitalization.none,
                  inputFormatters: [AppTextFormatters.emailLowerCase()],
                  onChanged: (value) {
                    setState(() {
                      emailError = _validarEmail(value);
                    });
                  },
                  decoration: _inputDecoration(
                    hint: 'Digite seu e-mail',
                    icon: Icons.email_outlined,
                  ).copyWith(errorText: emailError),
                ),

                const SizedBox(height: 16),

                const Text(
                  'Senha',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),

                TextField(
                  controller: senhaController,
                  obscureText: ocultarSenha,
                  decoration: _inputDecoration(
                    hint: 'Digite sua senha',
                    icon: Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(
                        ocultarSenha ? Icons.visibility_off : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          ocultarSenha = !ocultarSenha;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EsqueciSenhaPage(),
                        ),
                      );
                    },
                    child: const Text(
                      "Esqueci minha senha",
                      style: TextStyle(
                        color: Color(0xFF5B3E8C),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                ElevatedButton(
                  onPressed: carregando ? null : () => _loginUsuario(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B3E8C),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: carregando
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Entrar',
                          style: TextStyle(fontSize: 16, color: Colors.white),
                        ),
                ),

                const SizedBox(height: 16),

                OutlinedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CadastroPage()),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF5B3E8C)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Criar conta',
                    style: TextStyle(
                      fontSize: 16,
                      color: Color(0xFF5B3E8C),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                const Center(child: Text("ou")),

                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CadastroInfoPage(),
                      ),
                    );
                  },
                  child: const Text(
                    'Não sabe como se cadastrar?',
                    style: TextStyle(color: Colors.deepPurple),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Future<void> _loginUsuario(BuildContext context) async {
    final email = emailController.text.trim().toLowerCase();
    final senha = senhaController.text.trim();

    if (email.isEmpty || senha.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Preencha todos os campos')));
      return;
    }

    final erroEmail = _validarEmail(email);
    if (erroEmail != null) {
      setState(() {
        emailError = erroEmail;
      });
      return;
    }

    setState(() {
      carregando = true;
    });

    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: senha,
      );

      final usuarioLogado = userCredential.user;
      if (usuarioLogado == null) {
        throw Exception('Falha ao autenticar usuário.');
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(usuarioLogado.uid)
          .get();

      if (!doc.exists) {
        await FirebaseAuth.instance.signOut();
        throw Exception("Usuário não encontrado no Firestore");
      }

      final data = doc.data() as Map<String, dynamic>;
      final ativo = data['ativo'] != false;

      if (!ativo) {
        await FirebaseAuth.instance.signOut();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Seu acesso foi desativado pelo síndico.'),
          ),
        );
        return;
      }

      final userModel = UsersModel.fromFirestore(doc);

      final migrationService = MigrationService();
      await migrationService.migrarUsuarioSeNecessario(userModel);

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AuthGate()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String mensagemErro;

      if (e.code == 'user-not-found') {
        mensagemErro = 'Usuário não encontrado.';
      } else if (e.code == 'wrong-password') {
        mensagemErro = 'Senha incorreta.';
      } else if (e.code == 'invalid-credential') {
        mensagemErro = 'Email ou senha incorretos';
      } else {
        mensagemErro = 'Email ou senha incorretos';
      }

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensagemErro)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro inesperado: $e')));
    } finally {
      if (mounted) {
        setState(() {
          carregando = false;
        });
      }
    }
  }
}
