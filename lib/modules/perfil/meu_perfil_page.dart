import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/achados_perdidos/pages/visualizar_imagem_page.dart';
import 'package:projeto_condomin/modules/auth/login_page.dart';
import 'package:projeto_condomin/services/user_cache_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import 'alterar_senha_page.dart';
import 'excluir_conta_page.dart';

class MeuPerfilPage extends StatefulWidget {
  const MeuPerfilPage({super.key});

  @override
  State<MeuPerfilPage> createState() => _MeuPerfilPageState();
}

class _MeuPerfilPageState extends State<MeuPerfilPage> {
  String nomeUsuario = '';
  String emailUsuario = '';
  String role = '';
  String cond = '';
  String apartamento = '';
  String bloco = '';
  String telefone = '';
  String photoUrl = '';
  String contratoFim = '';
  bool ativo = true;

  bool carregando = true;

  @override
  void initState() {
    super.initState();
    _buscarDadosUsuario();
  }

  Future<void> _buscarDadosUsuario() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final cached = UserCacheService.getCachedUser(user.uid);

      Map<String, dynamic> data = {};

      if (cached != null) {
        data = Map<String, dynamic>.from(cached);

        if (!mounted) return;

        setState(() {
          emailUsuario = user.email ?? '';
          nomeUsuario = (data['nome'] ?? '').toString();
          role = (data['role'] ?? '').toString();
          cond = (data['cond'] ?? '').toString();
          apartamento = (data['apartamento'] ?? '').toString();
          bloco = (data['bloco'] ?? '').toString();
          telefone = (data['telefone'] ?? '').toString();
          photoUrl = (data['photoUrl'] ?? '').toString();
          ativo = (data['ativo'] ?? true) == true;
        });
      } else {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (!mounted) return;

        data = doc.data() ?? {};

        setState(() {
          emailUsuario = user.email ?? '';
          nomeUsuario = (data['nome'] ?? '').toString();
          role = (data['role'] ?? '').toString();
          cond = (data['cond'] ?? '').toString();
          apartamento = (data['apartamento'] ?? '').toString();
          bloco = (data['bloco'] ?? '').toString();
          telefone = (data['telefone'] ?? '').toString();
          photoUrl = (data['photoUrl'] ?? '').toString();
          ativo = (data['ativo'] ?? true) == true;
        });
      }

      final condAtual = (data['cond'] ?? '').toString();
      final roleAtual = (data['role'] ?? '').toString();

      if (roleAtual == 'sindico' && condAtual.trim().isNotEmpty) {
        try {
          final condDoc = await FirebaseFirestore.instance
              .collection('condominios')
              .doc(condAtual)
              .get();

          if (!mounted) return;

          final condData = condDoc.data() ?? {};

          setState(() {
            contratoFim = (condData['contratoFim'] ?? '').toString();
            carregando = false;
          });
        } catch (_) {
          if (!mounted) return;
          setState(() {
            contratoFim = '';
            carregando = false;
          });
        }
      } else {
        if (!mounted) return;
        setState(() {
          contratoFim = '';
          carregando = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => carregando = false);
    }
  }

  String get _iniciais {
    final n = nomeUsuario.trim();
    if (n.isEmpty) return '?';
    return n[0].toUpperCase();
  }

  String get _roleLabel {
    if (role == 'sindico') return 'Síndico';
    if (role == 'morador') return 'Morador';
    if (role == 'porteiro') return 'Porteiro';
    return role.isEmpty ? 'Usuário' : role;
  }

  bool get _isMorador => role == 'morador';
  bool get _isSindico => role == 'sindico';

  String _formatarDataBr(String value) {
    final v = value.trim();
    if (v.isEmpty) return '-';

    final regex = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    if (regex.hasMatch(v)) {
      final parts = v.split('-');
      return '${parts[2]}/${parts[1]}/${parts[0]}';
    }

    return v;
  }

  DateTime? _parseContratoFim(String value) {
    final v = value.trim();
    if (v.isEmpty) return null;

    try {
      final parts = v.split('-');
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
        );
      }
    } catch (_) {}

    return null;
  }

  int? _diasRestantesContrato() {
    final data = _parseContratoFim(contratoFim);
    if (data == null) return null;

    final hoje = DateTime.now();
    final hojeSemHora = DateTime(hoje.year, hoje.month, hoje.day);
    final fimSemHora = DateTime(data.year, data.month, data.day);

    return fimSemHora.difference(hojeSemHora).inDays;
  }

  String _textoTempoRestanteContrato() {
    final dias = _diasRestantesContrato();

    if (dias == null) return '';

    if (dias < 0) {
      final vencidoHa = dias.abs();
      if (vencidoHa == 1) return 'Vencido há 1 dia';
      return 'Vencido há $vencidoHa dias';
    }

    if (dias == 0) {
      return 'Vence hoje';
    }

    if (dias <= 7) {
      if (dias == 1) return 'Falta 1 dia';
      return 'Faltam $dias dias';
    }

    final semanas = (dias / 7).ceil();
    if (semanas == 1) return 'Falta 1 semana';
    return 'Faltam $semanas semanas';
  }

  String _textoCompletoContrato() {
    final dataFmt = _formatarDataBr(contratoFim);
    final restante = _textoTempoRestanteContrato().trim();

    if (restante.isEmpty) return 'Expira em $dataFmt';
    return 'Expira em $dataFmt • $restante';
  }

  String _badgeContrato() {
    final dias = _diasRestantesContrato();

    if (dias == null) return 'PRAZO';
    if (dias < 0) return 'VENCIDO';
    if (dias == 0) return 'HOJE';
    if (dias <= 7) return 'URGENTE';
    return 'PRAZO';
  }

  Color _badgeContratoColor() {
    final dias = _diasRestantesContrato();

    if (dias == null) return Colors.deepPurple;
    if (dias < 0) return Colors.red;
    if (dias == 0) return Colors.red;
    if (dias <= 7) return Colors.orange;
    return Colors.deepPurple;
  }

  void _irExcluirConta() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ExcluirContaPage()));
  }

  void _irAlterarSenha() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AlterarSenhaPage()));
  }

  Future<void> _sair() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBarPadrao(titleWidget: Text('Meu perfil')),
      body: SafeArea(
        child: carregando
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  AppAnimations.fadeSlide(
                    index: 0,
                    child: _HeaderPerfilPrime(
                      iniciais: _iniciais,
                      nome: nomeUsuario.isNotEmpty ? nomeUsuario : 'Usuário',
                      email: emailUsuario,
                      photoUrl: photoUrl,
                      isMorador: _isMorador,
                      onAlterarSenha: _irAlterarSenha,
                      onExcluirConta: _irExcluirConta,
                      onTapFoto: photoUrl.trim().isNotEmpty
                          ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => VisualizarImagemPage(
                                    imageUrl: photoUrl,
                                    heroTag: 'meu_perfil_foto',
                                    nome: nomeUsuario.isNotEmpty
                                        ? nomeUsuario
                                        : 'Usuário',
                                  ),
                                ),
                              );
                            }
                          : null,
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppAnimations.fadeSlide(
                    index: 1,
                    child: _SectionTitle(
                      icon: Icons.info_outline_rounded,
                      title: 'Informações',
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppAnimations.fadeSlide(
                    index: 2,
                    child: _InfoWideCardPrime(
                      icon: Icons.badge_rounded,
                      title: 'Função',
                      value: _roleLabel,
                      color: Colors.deepPurple,
                    ),
                  ),
                  if (apartamento.trim().isNotEmpty)
                    AppAnimations.fadeSlide(
                      index: 3,
                      child: _InfoWideCardPrime(
                        icon: Icons.home_rounded,
                        title: 'Unidade',
                        value: bloco.trim().isNotEmpty
                            ? 'Bloco $bloco • Ap $apartamento'
                            : 'Ap $apartamento',
                        color: Colors.deepPurple,
                      ),
                    ),
                  if (cond.trim().isNotEmpty)
                    AppAnimations.fadeSlide(
                      index: 4,
                      child: _InfoWideCardPrime(
                        icon: Icons.apartment_rounded,
                        title: 'Condomínio',
                        value: cond,
                        color: Colors.deepPurple,
                      ),
                    ),
                  if (_isSindico && contratoFim.trim().isNotEmpty)
                    AppAnimations.fadeSlide(
                      index: 5,
                      child: _InfoWideCardPrime(
                        icon: Icons.event_available_rounded,
                        title: 'Contrato do condomínio',
                        value: _textoCompletoContrato(),
                        color: Colors.deepPurple,
                        badgeText: _badgeContrato(),
                        badgeColor: _badgeContratoColor(),
                      ),
                    ),
                  AppAnimations.fadeSlide(
                    index: 6,
                    child: _InfoWideCardPrime(
                      icon: Icons.verified_rounded,
                      title: 'Status',
                      value: ativo ? 'Ativo' : 'Inativo',
                      color: ativo ? Colors.deepPurple : Colors.red,
                      badgeText: ativo ? 'OK' : 'OFF',
                      badgeColor: ativo ? Colors.green : Colors.red,
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppAnimations.fadeSlide(
                    index: 7,
                    child: _SectionTitle(
                      icon: Icons.security_rounded,
                      title: 'Conta',
                    ),
                  ),
                  const SizedBox(height: 10),
                  AppAnimations.fadeSlide(
                    index: 8,
                    child: _ActionCardPrime(
                      icon: Icons.logout_rounded,
                      label: 'Sair',
                      subtitle: 'Encerrar sessão no dispositivo',
                      danger: true,
                      onTap: _sair,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
      ),
    );
  }
}

// ================= UI COMPONENTS =================

enum _PerfilMenu { alterarSenha, excluirConta }

class _HeaderPerfilPrime extends StatelessWidget {
  final String iniciais;
  final String nome;
  final String email;
  final String photoUrl;

  final bool isMorador;
  final VoidCallback onAlterarSenha;
  final VoidCallback onExcluirConta;
  final VoidCallback? onTapFoto;

  const _HeaderPerfilPrime({
    required this.iniciais,
    required this.nome,
    required this.email,
    required this.photoUrl,
    required this.isMorador,
    required this.onAlterarSenha,
    required this.onExcluirConta,
    this.onTapFoto,
  });

  @override
  Widget build(BuildContext context) {
    final temFoto = photoUrl.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.deepPurple,
            Colors.deepPurpleAccent.withOpacity(0.95),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurple.withOpacity(0.25),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: temFoto ? onTapFoto : null,
            child: Hero(
              tag: 'meu_perfil_foto',
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withOpacity(0.18)),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: temFoto
                      ? Image.network(
                          photoUrl,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          errorBuilder: (_, __, ___) {
                            return Center(
                              child: Text(
                                iniciais,
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            );
                          },
                        )
                      : Center(
                          child: Text(
                            iniciais,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.88),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    _MiniBadge(text: 'Conta'),
                    _MiniBadge(text: 'Segurança'),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<_PerfilMenu>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            onSelected: (v) {
              if (v == _PerfilMenu.alterarSenha) onAlterarSenha();
              if (v == _PerfilMenu.excluirConta) onExcluirConta();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _PerfilMenu.alterarSenha,
                child: Row(
                  children: const [
                    Icon(
                      Icons.lock_outline,
                      size: 18,
                      color: Colors.deepPurple,
                    ),
                    SizedBox(width: 10),
                    Text('Alterar senha'),
                  ],
                ),
              ),
              if (isMorador) ...[
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: _PerfilMenu.excluirConta,
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_forever_rounded,
                        size: 18,
                        color: Colors.red,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Excluir conta',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  final String text;
  const _MiniBadge({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionTitle({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.deepPurple.withOpacity(0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.deepPurple, size: 18),
        ),
        const SizedBox(width: 10),
        Text(
          title.toUpperCase(),
          style: TextStyle(
            color: Colors.grey.shade700,
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }
}

class _InfoWideCardPrime extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  final String? badgeText;
  final Color? badgeColor;

  const _InfoWideCardPrime({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    this.badgeText,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 14,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: Colors.grey.shade700,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            if (badgeText != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: (badgeColor ?? Colors.deepPurple).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: (badgeColor ?? Colors.deepPurple).withOpacity(0.18),
                  ),
                ),
                child: Text(
                  badgeText!,
                  style: TextStyle(
                    color: badgeColor ?? Colors.deepPurple,
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionCardPrime extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final bool danger;

  const _ActionCardPrime({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final main = danger ? Colors.red : Colors.deepPurple;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 12,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: main.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: main, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: danger ? Colors.red : Colors.black87,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 12.5,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
            ],
          ),
        ),
      ),
    );
  }
}
