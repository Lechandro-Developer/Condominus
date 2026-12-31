import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class EsqueciSenhaPage extends StatefulWidget {
  const EsqueciSenhaPage({super.key});

  @override
  State<EsqueciSenhaPage> createState() => _EsqueciSenhaPageState();
}

class _EsqueciSenhaPageState extends State<EsqueciSenhaPage> {

  final emailController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool carregando = false;

  Future enviarEmail() async {

    String email = emailController.text.trim();

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Digite seu email")),
      );
      return;
    }

    setState(() {
      carregando = true;
    });

    try {

      await _auth.sendPasswordResetEmail(email: email);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Email de recuperação enviado. Verifique sua caixa de entrada.",
          ),
        ),
      );

      Navigator.pop(context);

    } on FirebaseAuthException catch (e) {

      String mensagem = "Erro ao enviar email";

      if (e.code == "user-not-found") {
        mensagem = "Usuário não encontrado";
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensagem)),
      );

    }

    setState(() {
      carregando = false;
    });
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBarPadrao(
        titleWidget: const Text("Recuperar senha"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [

            const Text(
              "Digite seu email para receber o link de recuperação de senha.",
              style: TextStyle(fontSize: 16),
            ),

            const SizedBox(height: 24),

            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: "Email",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),

            const SizedBox(height: 24),

            ElevatedButton(
              onPressed: carregando ? null : enviarEmail,
              child: carregando
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text("Enviar email"),
            )

          ],
        ),
      ),
    );
  }
}