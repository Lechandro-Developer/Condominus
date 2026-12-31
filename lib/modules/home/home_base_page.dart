import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/home/morador/morador_home_page.dart';
import 'package:projeto_condomin/modules/home/morador/morador_servicos_page.dart';
import 'package:projeto_condomin/modules/home/porteiro/porteiro_home_page.dart';
import 'package:projeto_condomin/modules/home/sindico/gestao_page.dart';
import 'package:projeto_condomin/modules/home/sindico/sindico_home_page.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/pages/mensagens_morador_page.dart';
import 'package:projeto_condomin/modules/mensagens_sindico/pages/mensagens_sindico_page.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/app_drawer_padrao.dart';
import 'package:projeto_condomin/shared/widgets/app_notificacoes_padrao.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/responsive.dart';

class HomeBasePage extends StatefulWidget {
  const HomeBasePage({super.key});

  @override
  State<HomeBasePage> createState() => _HomeBasePageState();
}

class _HomeBasePageState extends State<HomeBasePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String role = '';
  int currentIndex = 0;

  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _condSub;

  bool _bloqueado = false;
  String _mensagemBloqueio =
      'O contrato deste condomínio expirou. O acesso está temporariamente indisponível.';

  Map<String, dynamic>? permissoes;
  String? logoUrl;
  String _condAtual = '';

  @override
  void initState() {
    super.initState();
    _iniciarEscutas();
  }

  Future<void> _iniciarEscutas() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _userSub = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .listen((userSnap) {
          if (!userSnap.exists) {
            _ativarBloqueio('Seu usuário não foi encontrado.');
            return;
          }

          final data = userSnap.data() ?? {};
          final usuarioAtivo = data['ativo'] != false;
          final novaRole = (data['role'] ?? 'morador').toString().trim();
          final cond = (data['cond'] ?? '').toString().trim();

          if (!usuarioAtivo) {
            _ativarBloqueio('Seu acesso foi desativado.');
            return;
          }

          if (mounted && (role != novaRole)) {
            setState(() {
              role = novaRole;
              currentIndex = 0;
            });
          }

          if (cond.isEmpty) {
            _condSub?.cancel();
            _condAtual = '';

            if (mounted) {
              setState(() {
                logoUrl = null;
              });
            }
            return;
          }

          if (_condAtual != cond) {
            _condAtual = cond;
            _escutarCondominio(cond);
          }
        });
  }

  void _escutarCondominio(String cond) {
    _condSub?.cancel();

    _condSub = FirebaseFirestore.instance
        .collection('condominios')
        .doc(cond)
        .snapshots()
        .listen((condSnap) {
          if (!condSnap.exists) {
            _ativarBloqueio('Condomínio não encontrado.');
            return;
          }

          final condData = condSnap.data() ?? {};
          final ativo = condData['ativo'] != false;

          if (!ativo) {
            _ativarBloqueio('Contrato expirado.');
            return;
          }

          if (!mounted) return;

          setState(() {
            permissoes = condData['permissoes'] as Map<String, dynamic>? ?? {};
            logoUrl = (condData['logoUrl'] ?? '').toString().trim();
            _bloqueado = false;
          });
        });
  }

  void _ativarBloqueio(String mensagem) {
    if (!mounted) return;

    setState(() {
      _bloqueado = true;
      _mensagemBloqueio = mensagem;
    });
  }

  Widget _buildLogo(R r) {
    final double alturaLogo =
        (r.value(mobile: 120, tablet: 80, desktop: 56, wide: 56) as num)
            .toDouble();

    final double larguraLogo = (alturaLogo * 1.8);

    Widget logoPadrao() {
      return Image.asset(
        'assets/images/logo_condominus.png',
        fit: BoxFit.contain,
      );
    }

    Widget logoPersonalizada() {
      return Image.network(
        logoUrl!,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => logoPadrao(),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const SizedBox.shrink();
        },
      );
    }

    return SizedBox(
      width: larguraLogo,
      height: alturaLogo,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Center(
          child: (logoUrl != null && logoUrl!.isNotEmpty)
              ? logoPersonalizada()
              : logoPadrao(),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _userSub?.cancel();
    _condSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    if (_bloqueado) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(_mensagemBloqueio, textAlign: TextAlign.center),
          ),
        ),
      );
    }

    if (role.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    late final List<Widget> pages;

    if (role == 'sindico') {
      pages = [
        SindicoHomePage(key: ValueKey(permissoes), permissoes: permissoes),
        GestaoPage(key: ValueKey(permissoes), permissoes: permissoes),
        MensagensSindicoPage(),
      ];
    } else if (role == 'porteiro') {
      pages = [
        PorteiroHomePage(key: ValueKey(permissoes), permissoes: permissoes),
        MensagensMoradorPage(),
      ];
    } else {
      pages = [
        MoradorHomePage(key: ValueKey(permissoes), permissoes: permissoes),
        MoradorServicosPage(key: ValueKey(permissoes), permissoes: permissoes),
        MensagensMoradorPage(),
      ];
    }

    return Scaffold(
      key: _scaffoldKey,
      drawer: const AppDrawer(),
      appBar: AppBarPadrao(
        actions: const [AppNotificacoesPadrao(iconColor: Colors.white)],
        titleWidget: Padding(
          padding: const EdgeInsets.only(top: 15),
          child: _buildLogo(r),
        ),
      ),
      body: IndexedStack(index: currentIndex, children: pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (index) {
          setState(() {
            currentIndex = index;
          });
        },
        items: role == 'sindico'
            ? const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home),
                  label: 'Início',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.pages),
                  label: 'Gestão',
                ),
                BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
              ]
            : role == 'porteiro'
            ? const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home),
                  label: 'Início',
                ),
                BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
              ]
            : const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home),
                  label: 'Início',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.pages),
                  label: 'Serviços',
                ),
                BottomNavigationBarItem(icon: Icon(Icons.chat), label: 'Chat'),
              ],
      ),
    );
  }
}
