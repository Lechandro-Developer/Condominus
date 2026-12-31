import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/users_model.dart';

class UserService {
  static FirebaseApp? _secondaryApp;
  static FirebaseAuth? _secondaryAuth;

  static final _db = FirebaseFirestore.instance;

  static Future<FirebaseAuth> _getSecondaryAuth() async {
    if (_secondaryAuth != null) return _secondaryAuth!;

    _secondaryApp = await Firebase.initializeApp(
      name: 'SecondaryAuth',
      options: Firebase.app().options,
    );

    _secondaryAuth = FirebaseAuth.instanceFor(app: _secondaryApp!);
    return _secondaryAuth!;
  }

  static Future<UsersModel?> buscarUsuarioAtual() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!doc.exists) return null;

    return UsersModel.fromFirestore(doc);
  }

  static Stream<List<UsersModel>> buscarMoradoresPorCond(String cond) {
    return FirebaseFirestore.instance
        .collection('users')
        .where('cond', isEqualTo: cond)
        .where('role', isEqualTo: 'morador')
        .where('ativo', isEqualTo: true)
        .orderBy('apartamento')
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) => UsersModel.fromFirestore(d)).toList(),
        );
  }

  static String _gerarSenhaTemporaria() {
    const caracteres =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789';
    final random = Random.secure();
    final base = List.generate(
      28,
      (_) => caracteres[random.nextInt(caracteres.length)],
    ).join();

    // O sufixo atende a políticas que exigem maiúscula, número e símbolo.
    return '${base}aA1!';
  }

  /// Cria a conta com uma senha aleatória e envia ao usuário o link para
  /// definir a própria senha. Retorna `false` se o e-mail não pôde ser enviado.
  static Future<bool> criarUsuario({
    required String nome,
    required String email,
    required String role,
    String? apartamento,
    String? bloco,
    String? telefone,
  }) async {
    final admin = FirebaseAuth.instance.currentUser;
    if (admin == null) {
      throw Exception('Usuário não autenticado');
    }

    final adminDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(admin.uid)
        .get();

    final cond = adminDoc.data()?['cond'];
    if (cond == null) {
      throw Exception('Usuário sem condomínio');
    }

    final secondaryAuth = await _getSecondaryAuth();
    final emailNormalizado = email.trim().toLowerCase();

    final cred = await secondaryAuth.createUserWithEmailAndPassword(
      email: emailNormalizado,
      password: _gerarSenhaTemporaria(),
    );

    await FirebaseFirestore.instance
        .collection('users')
        .doc(cred.user!.uid)
        .set({
          'nome': nome,
          'email': emailNormalizado,
          'apartamento': apartamento,
          'bloco': bloco,
          'telefone': telefone,
          'role': role,
          'cond': cond,
          'ativo': true,
          'criadoEm': FieldValue.serverTimestamp(),
        });

    try {
      await secondaryAuth.setLanguageCode('pt-BR');
      await secondaryAuth.sendPasswordResetEmail(email: emailNormalizado);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> excluirMinhaConta({required String senha}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Usuário não autenticado');

    final docRef = _db.collection('users').doc(user.uid);
    final snap = await docRef.get();
    final data = snap.data() ?? {};

    final role = (data['role'] ?? 'pendente').toString();

    if (role != 'morador') {
      throw Exception(
        'A exclusão de conta está disponível apenas para moradores. '
        'Para síndico/admin, use "Remover acesso" ou solicite ao suporte.',
      );
    }

    final email = user.email;
    if (email == null || email.isEmpty) {
      throw Exception(
        'Seu login não possui e-mail associado para confirmação.',
      );
    }

    final cred = EmailAuthProvider.credential(email: email, password: senha);

    await user.reauthenticateWithCredential(cred);

    await docRef.set({
      'ativo': false,
      'statusConta': 'excluida',
      'deletadoEm': FieldValue.serverTimestamp(),
      'nome': 'Usuário excluído',
      'email': null,
    }, SetOptions(merge: true));

    await user.delete();
    await FirebaseAuth.instance.signOut();
  }
}
