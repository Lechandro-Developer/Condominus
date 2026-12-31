import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/visitantes/pages/sindico/visitantes_sindico_page.dart';
import 'package:projeto_condomin/services/users_service.dart';

import 'morador/visitantes_morador_page.dart';

class VisitantesPage extends StatelessWidget {
  const VisitantesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: UserService.buscarUsuarioAtual(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = snap.data!;
        if (user.role == 'sindico' || user.role == 'porteiro') {
          return VisitantesSindicoPage(usuarioLogado: user);
        }
        return VisitantesMoradorPage(morador: user);
      },
    );
  }
}
