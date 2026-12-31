import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:projeto_condomin/modules/auth/login_page.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/formatadores/text_formatters.dart';
import 'package:projeto_condomin/termos/politica_privacidade.dart';
import 'package:projeto_condomin/termos/termo_de_uso.dart';

class CadastroPage extends StatefulWidget {
  const CadastroPage({super.key});

  @override
  State<CadastroPage> createState() => _CadastroPageState();
}

class _CadastroPageState extends State<CadastroPage> {
  final nomeController = TextEditingController();
  final emailController = TextEditingController();
  final senhaController = TextEditingController();
  final confirmarSenhaController = TextEditingController();
  final blocoController = TextEditingController();
  final numeroController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool aceitouPrivacidade = false;
  bool carregando = false;
  bool ocultarSenha = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarPadrao(titleWidget: const Text("Criar conta")),
      backgroundColor: const Color(0xFFF6F2F8),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),

           _campo("Nome completo", Icons.person, nomeController),
            const SizedBox(height: 16),

            _campo(
              "E-mail",
              Icons.email,
              emailController,
              keyboard: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),

            _campo(
              "Telefone (DDD + número)",
              Icons.phone,
              numeroController,
              keyboard: TextInputType.phone,
            ),
            const SizedBox(height: 16),

            _campo(
              "Senha",
              Icons.lock,
              senhaController,
              senha: true,
            ),
            const SizedBox(height: 16),

            _campo(
              "Confirmar senha",
              Icons.lock_outline,
              confirmarSenhaController,
              senha: true,
            ),
            const SizedBox(height: 20),

            // Checkbox de Política de Privacidade
            SizedBox(
              width: double.infinity,
              child: Theme(
                data: Theme.of(context).copyWith(
                  checkboxTheme: CheckboxThemeData(
                    shape: const CircleBorder(),
                    fillColor: WidgetStateProperty.resolveWith<Color>((states) {
                      if (states.contains(WidgetState.selected)) {
                        return const Color(0xFF5B3E8C); // roxo do app
                      }
                      return Colors.transparent;
                    }),
                    side: const BorderSide(
                      color: Color(0xFF5B3E8C),
                      width: 1.6,
                    ),
                  ),
                ),
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: aceitouPrivacidade,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (v) {
                    setState(() {
                      aceitouPrivacidade = v ?? false;
                    });
                  },
                  title: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PoliticaPrivacidadePage(),
                        ),
                      );
                    },
                    child: Text.rich(
                      TextSpan(
                        text: 'Li e aceito os ',
                        style: const TextStyle(fontSize: 14),
                        children: [
                          TextSpan(
                            text: 'Termos de Uso',
                            style: const TextStyle(
                              color: Color(0xFF5B3E8C),
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                            recognizer: TapGestureRecognizer()
                              ..onTap = () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const TermosUsoPage()),
                                );
                              },
                          ),
                          const TextSpan(text: ' e a '),
                          TextSpan(
                            text: 'Política de Privacidade',
                            style: const TextStyle(
                              color: Color(0xFF5B3E8C),
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                            recognizer: TapGestureRecognizer()
                              ..onTap = () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const PoliticaPrivacidadePage()),
                                );
                              },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: (carregando || !aceitouPrivacidade) ? null : _criarConta,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5B3E8C),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: carregando
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text(
                      "Cadastrar",
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _campo(
    String label,
    IconData icon,
    TextEditingController controller, {
    bool senha = false,
    TextInputType keyboard = TextInputType.text,
  }) {
    final isNome = label == "Nome completo";
    final isEmail = label == "E-mail";
    final isTelefone = label.contains("Telefone");

    return TextField(
      controller: controller,
      obscureText: senha ? ocultarSenha : false,
      keyboardType: keyboard,
      textCapitalization:
          isNome ? TextCapitalization.words : TextCapitalization.none,
      inputFormatters: isTelefone
          ? [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(11),
              TelefoneInputFormatter(),
            ]
          : isNome
              ? [AppTextFormatters.nomeTitleCase()]
              : isEmail
                  ? [AppTextFormatters.emailLowerCase()]
                  : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: senha
            ? IconButton(
                icon: Icon(
                  ocultarSenha ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () {
                  setState(() {
                    ocultarSenha = !ocultarSenha;
                  });
                },
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Future<void> _criarConta() async {
    final nome = AppTextFormatters.toTitleCase(nomeController.text.trim());
    final email = emailController.text.trim().toLowerCase();
    final senha = senhaController.text.trim();
    final confirmar = confirmarSenhaController.text.trim();

    final telefone = numeroController.text.trim();
    if (!aceitouPrivacidade) {
      _erro("Você precisa aceitar a Política de Privacidade");
      return;
    }

    if (nome.isEmpty || email.isEmpty || senha.isEmpty || confirmar.isEmpty) {
      _erro("Preencha todos os campos");
      return;
    }

    if (senha.length < 6) {
      _erro("Senha deve ter no mínimo 6 caracteres");
      return;
    }

    if (senha != confirmar) {
      _erro("As senhas não coincidem");
      return;
    }
    if (telefone.isEmpty) {
      _erro("Informe número");
      return;
    }

    setState(() => carregando = true);

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: senha,
      );

      final uid = cred.user!.uid;

      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        "nome": nome,
        "email": email,
        "condominioId": null,
        "apartamento": null,
        "bloco": null,
        "telefone": telefone,
        "tipo": "pendente",
        "criadoEm": FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: const Text("Conta criada!"),
          content: const Text(
            "Seu cadastro foi realizado.\n\nAgora envie seu email ao síndico para liberar acesso ao condomínio.",
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await FirebaseAuth.instance.signOut();

                if (!mounted) return;

                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginPage()),
                  (route) => false,
                );
              },
              child: const Text("OK"),
            ),
          ],
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        _erro("Este email já possui uma conta");
      } else if (e.code == 'invalid-email') {
        _erro("Email inválido");
      } else {
        _erro("Erro ao criar conta");
      }
    } catch (e) {
      _erro("Erro inesperado: $e");
    } finally {
      setState(() => carregando = false);
    }
  }

  void _erro(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}
