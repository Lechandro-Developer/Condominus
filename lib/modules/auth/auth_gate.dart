import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/home/home_base_page.dart';
import 'package:projeto_condomin/modules/notificacoes/services/push_service.dart';

import 'login_page.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _carregando = true;
  User? _firebaseUser;
  String? _bloqueioMensagem;

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        if (!mounted) return;
        setState(() {
          _firebaseUser = null;
          _bloqueioMensagem = null;
          _carregando = false;
        });
        return;
      }

      final userSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!userSnap.exists) {
        await FirebaseAuth.instance.signOut();

        if (!mounted) return;
        setState(() {
          _firebaseUser = null;
          _bloqueioMensagem = null;
          _carregando = false;
        });
        return;
      }

      final userData = userSnap.data() ?? {};
      final usuarioAtivo = userData['ativo'] != false;
      final condAtual = (userData['cond'] ?? '').toString().trim();

      if (!usuarioAtivo) {
        await FirebaseAuth.instance.signOut();

        if (!mounted) return;
        setState(() {
          _firebaseUser = null;
          _bloqueioMensagem = null;
          _carregando = false;
        });
        return;
      }

      final vinculadosRaw = userData['condominiosVinculados'];
      List<String> condominiosVinculados = [];

      if (vinculadosRaw is List) {
        condominiosVinculados = vinculadosRaw
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toSet()
            .toList();
      }

      if (condominiosVinculados.isEmpty && condAtual.isNotEmpty) {
        condominiosVinculados = [condAtual];
      }

      if (condominiosVinculados.isEmpty) {
        PushService.init();

        if (!mounted) return;
        setState(() {
          _firebaseUser = user;
          _bloqueioMensagem = null;
          _carregando = false;
        });
        return;
      }

      final ativos = <String>[];

      for (final cond in condominiosVinculados) {
        try {
          final condSnap = await FirebaseFirestore.instance
              .collection('condominios')
              .doc(cond)
              .get();

          if (!condSnap.exists) continue;

          final condData = condSnap.data() ?? {};
          final condAtivo = condData['ativo'] != false;

          if (condAtivo) {
            ativos.add(cond);
          }
        } catch (_) {
          // ignora condomínio com erro de leitura
        }
      }

      if (ativos.isEmpty) {
        if (!mounted) return;
        setState(() {
          _firebaseUser = user;
          _bloqueioMensagem =
              'Todos os condomínios vinculados a este perfil estão com contrato expirado. O acesso está temporariamente indisponível até a regularização.';
          _carregando = false;
        });
        return;
      }

      String condFinal = condAtual;

      if (condFinal.isEmpty || !ativos.contains(condFinal)) {
        condFinal = ativos.first;

        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
              'cond': condFinal,
              'atualizadoEm': FieldValue.serverTimestamp(),
            });
      }

      PushService.init();

      if (!mounted) return;
      setState(() {
        _firebaseUser = user;
        _bloqueioMensagem = null;
        _carregando = false;
      });
    } catch (e) {
      debugPrint('Erro no AuthGate: $e');

      if (!mounted) return;
      setState(() {
        _firebaseUser = FirebaseAuth.instance.currentUser;
        _bloqueioMensagem = 'Não foi possível validar o acesso no momento.';
        _carregando = false;
      });
    }
  }

  Future<void> _sair() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      debugPrint('Erro ao sair: $e');
    }

    if (!mounted) return;

    setState(() {
      _firebaseUser = null;
      _bloqueioMensagem = null;
      _carregando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_carregando) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_firebaseUser == null) {
      return const LoginPage();
    }

    if (_bloqueioMensagem != null) {
      return _ContratoExpiradoPage(mensagem: _bloqueioMensagem!, onSair: _sair);
    }

    return const HomeBasePage();
  }
}

class _ContratoExpiradoPage extends StatelessWidget {
  final String mensagem;
  final Future<void> Function() onSair;

  const _ContratoExpiradoPage({required this.mensagem, required this.onSair});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F2F8),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 58,
                        color: Color(0xFF5B3E8C),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Contrato expirado',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2D1B46),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        mensagem,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.45,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: onSair,
                          icon: const Icon(Icons.logout, color: Colors.white),
                          label: const Text(
                            'Voltar ao login',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5B3E8C),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
