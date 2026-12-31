import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/notificacoes/pages/notificacoes_page.dart';
import 'package:projeto_condomin/modules/notificacoes/services/notificacoes_service.dart';

class AppNotificacoesPadrao extends StatelessWidget {
  final Color? iconColor;
  final double iconSize;
  final bool mostrarBadge;
  final VoidCallback? onTap;

  const AppNotificacoesPadrao({
    super.key,
    this.iconColor,
    this.iconSize = 32,
    this.mostrarBadge = true,
    this.onTap,
  });

  void _abrir(BuildContext context) {
    if (onTap != null) return onTap!();

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificacoesPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 👇 se não estiver logado, não mostra badge nem stream
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return IconButton(
        icon: Icon(
          Icons.notifications_rounded,
          size: iconSize,
          color: iconColor,
        ),
        onPressed: () => _abrir(context),
      );
    }

    return StreamBuilder<int>(
      stream: NotificacoesService.streamBadgeNovas(),
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;

        return Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              tooltip: 'Notificações',
              icon: Icon(
                Icons.notifications_rounded,
                size: iconSize,
                color: iconColor,
              ),
              onPressed: () => _abrir(context),
            ),

            if (mostrarBadge && count > 0)
              Positioned(
                right: 6,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white, width: 1.2),
                  ),
                  constraints: const BoxConstraints(minWidth: 18),
                  child: Text(
                    count > 9 ? '9+' : count.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
