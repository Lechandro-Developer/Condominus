import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/assembleias/pages/detalhes_assembleia_page.dart';
import 'package:projeto_condomin/modules/avisos/pages/detalhes_aviso_page.dart';
import 'package:projeto_condomin/modules/correspondencias/models/correspondencia_model.dart';
import 'package:projeto_condomin/modules/correspondencias/pages/detalhes_correspondencia_page.dart';
import 'package:projeto_condomin/modules/enquetes/models/enquete_model.dart';
import 'package:projeto_condomin/modules/enquetes/pages/detalhes_enquete_morador.dart';
import 'package:projeto_condomin/modules/manutencoes/pages/manutencao_detalhes_page.dart';
import 'package:projeto_condomin/modules/manutencoes/pages/manutencoes_sindico_page.dart';
import 'package:projeto_condomin/modules/reclamacoes/models/reclamacao_model.dart';
import 'package:projeto_condomin/modules/reclamacoes/pages/detalhe_reclamacao_page.dart';
import 'package:projeto_condomin/modules/reservas/pages/reservas_page.dart';
import 'package:projeto_condomin/services/users_service.dart';

import 'local_notification_service.dart';

class PushService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static bool _initialized = false;

  static GlobalKey<NavigatorState>? navigatorKey;

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    final token = await _messaging.getToken();

    if (token != null) {
      await _salvarToken(token);
    } else {
      Future.delayed(const Duration(seconds: 3), () async {
        final retryToken = await _messaging.getToken();
        if (retryToken != null) {
          await _salvarToken(retryToken);
        }
      });
    }

    _messaging.onTokenRefresh.listen(_salvarToken);

    _auth.authStateChanges().listen((user) async {
      if (user == null) return;

      final token = await _messaging.getToken();
      if (token != null) {
        await _salvarToken(token);
      }
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final title =
          message.data['title'] ?? message.notification?.title ?? 'Notificação';

      final body = message.data['body'] ?? message.notification?.body ?? '';

      LocalNotificationService.show(
        title,
        body,
        payload: _buildPayload(message.data),
      );
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) async {
      await _handleMessageNavigation(message.data);
    });

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      await _handleMessageNavigation(initialMessage.data);
    }
  }

  static String _buildPayload(Map<String, dynamic> data) {
    final tipo = data['tipo']?.toString() ?? '';
    final refId = data['refId']?.toString() ?? '';
    final subtipo = data['subtipo']?.toString() ?? '';
    return '$tipo|$refId|$subtipo';
  }

  static Future<void> handleLocalNotificationTap(String? payload) async {
    if (payload == null || payload.isEmpty) return;

    final parts = payload.split('|');
    final tipo = parts.isNotEmpty ? parts[0] : null;
    final refId = parts.length > 1 ? parts[1] : null;
    final subtipo = parts.length > 2 ? parts[2] : null;

    await _handleMessageNavigation({
      'tipo': tipo,
      'refId': refId,
      'subtipo': subtipo,
    });
  }

  static Future<void> _handleMessageNavigation(
    Map<String, dynamic> data,
  ) async {
    final navigator = navigatorKey?.currentState;
    if (navigator == null) return;

    final tipo = data['tipo']?.toString();
    final refId = data['refId']?.toString();

    if (tipo == 'manutencao') {
      final subtipo = data['subtipo']?.toString().trim().toLowerCase() ?? '';

      if (refId != null && refId.isNotEmpty) {
        navigator.push(
          MaterialPageRoute(
            builder: (_) =>
                ManutencaoDetalhesPage(manutencaoId: refId, isSindico: false),
          ),
        );
      } else {
        String statusInicial = 'Todas';
        String tipoInicial = 'Todas';

        if (subtipo == 'atrasado') {
          statusInicial = 'Vencidas';
          tipoInicial = 'preventiva';
        }

        navigator.push(
          MaterialPageRoute(
            builder: (_) => ManutencoesSindicoPage(
              initialStatus: statusInicial,
              initialTipo: tipoInicial,
            ),
          ),
        );
      }
      return;
    }

    if (refId == null || refId.isEmpty) return;

    if (tipo == 'aviso') {
      navigator.push(
        MaterialPageRoute(builder: (_) => DetalhesAvisoPage(avisoId: refId)),
      );
      return;
    }

    if (tipo == 'assembleia') {
      navigator.push(
        MaterialPageRoute(
          builder: (_) => DetalhesAssembleiaPage(assembleiaId: refId),
        ),
      );
      return;
    }

    if (tipo == 'correspondencia') {
      final doc = await FirebaseFirestore.instance
          .collection('correspondencias')
          .doc(refId)
          .get();

      if (!doc.exists) return;

      final correspondencia = CorrespondenciaModel.fromFirestore(doc);
      final usuario = await UserService.buscarUsuarioAtual();
      if (usuario == null) return;

      navigator.push(
        MaterialPageRoute(
          builder: (_) => DetalhesCorrespondenciaPage(
            correspondencia: correspondencia,
            usuarioLogado: usuario,
          ),
        ),
      );
      return;
    }

    if (tipo == 'enquete') {
      final doc = await FirebaseFirestore.instance
          .collection('enquetes')
          .doc(refId)
          .get();

      if (!doc.exists) return;

      final enquete = EnqueteModel.fromFirestore(doc);

      navigator.push(
        MaterialPageRoute(
          builder: (_) => DetalhesEnqueteMoradorPage(enquete: enquete),
        ),
      );
      return;
    }

    if (tipo == 'reclamacao') {
      final doc = await FirebaseFirestore.instance
          .collection('reclamacoes')
          .doc(refId)
          .get();

      if (!doc.exists) return;

      final reclamacao = ReclamacaoModel.fromFirestore(doc);

      navigator.push(
        MaterialPageRoute(
          builder: (_) => DetalheReclamacaoPage(reclamacao: reclamacao),
        ),
      );
      return;
    }

    if (tipo == 'reserva') {
      navigator.push(MaterialPageRoute(builder: (_) => const ReservasPage()));
      return;
    }
  }

  static Future<void> _salvarToken(String? token) async {
    final user = _auth.currentUser;
    if (user == null || token == null) return;

    final ref = _firestore.collection('users').doc(user.uid);
    final doc = await ref.get();

    if (doc.data()?['pushToken'] == token) return;

    await ref.set({
      'pushToken': token,
      'plataforma': Platform.isIOS ? 'ios' : 'android',
    }, SetOptions(merge: true));
  }
}
