import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:projeto_condomin/modules/achados_perdidos/pages/visualizar_imagem_page.dart';
import 'package:projeto_condomin/modules/auth/login_page.dart';
import 'package:projeto_condomin/modules/home/home_base_page.dart';
import 'package:projeto_condomin/modules/moradores/perfil_morador_page.dart';
import 'package:projeto_condomin/modules/perfil/alterar_senha_page.dart';
import 'package:projeto_condomin/modules/perfil/meu_perfil_page.dart';
import 'package:projeto_condomin/services/user_cache_service.dart';
import 'package:projeto_condomin/termos/politica_privacidade.dart';

class AppDrawer extends StatefulWidget {
  final bool showLogout;

  const AppDrawer({super.key, this.showLogout = true});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  String nomeUsuario = '';
  String emailUsuario = '';
  String tipoUsuario = '';
  String photoUrl = '';
  bool _enviandoFoto = false;

  final ImagePicker _picker = ImagePicker();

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

      if (cached != null) {
        setState(() {
          emailUsuario = user.email ?? '';
          nomeUsuario = (cached['nome'] ?? '').toString();
          tipoUsuario = (cached['role'] ?? '').toString();
          photoUrl = (cached['photoUrl'] ?? '').toString();
        });
        return;
      }

      // fallback (caso não esteja no cache)
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data() ?? {};

      setState(() {
        emailUsuario = user.email ?? '';
        nomeUsuario = (data['nome'] ?? '').toString();
        tipoUsuario = (data['role'] ?? '').toString();
        photoUrl = (data['photoUrl'] ?? '').toString();
      });

      if (!mounted) return;

      setState(() {
        emailUsuario = user.email ?? '';
        nomeUsuario = (doc.data()?['nome'] ?? '').toString();
        tipoUsuario = (doc.data()?['role'] ?? '').toString();
        photoUrl = (doc.data()?['photoUrl'] ?? '').toString();
      });
    } catch (_) {}
  }

  Future<CroppedFile?> _recortarImagem(String path) async {
    return await ImageCropper().cropImage(
      sourcePath: path,
      compressFormat: ImageCompressFormat.jpg,
      compressQuality: 85,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Ajustar foto',
          toolbarColor: Colors.deepPurple,
          toolbarWidgetColor: Colors.white,
          lockAspectRatio: true,
          hideBottomControls: false,
        ),
        IOSUiSettings(
          title: 'Ajustar foto',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
        ),
      ],
    );
  }

  Future<void> _alterarFotoPerfil() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _enviandoFoto) return;

    final origem = await showModalBottomSheet<String>(
      context: context,
      builder: (_) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Escolher da galeria'),
                onTap: () => Navigator.pop(context, 'galeria'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Tirar foto'),
                onTap: () => Navigator.pop(context, 'camera'),
              ),
            ],
          ),
        );
      },
    );

    if (origem == null) return;

    bool loadingAberto = false;

    try {
      final XFile? imagem = await _picker.pickImage(
        source: origem == 'camera' ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
      );

      if (imagem == null) return;

      final CroppedFile? cropped = await _recortarImagem(imagem.path);
      if (cropped == null) return;

      if (!mounted) return;
      setState(() => _enviandoFoto = true);

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                SizedBox(width: 16),
                Expanded(child: Text('Enviando foto...')),
              ],
            ),
          ),
        ),
      );
      loadingAberto = true;

      final file = File(cropped.path);

      final ref = FirebaseStorage.instance
          .ref()
          .child('users')
          .child(user.uid)
          .child('foto_perfil.jpg');

      await ref.putFile(file, SettableMetadata(contentType: 'image/jpeg'));

      final downloadUrl = await ref.getDownloadURL();

      await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
        {'photoUrl': downloadUrl},
      );

      // 🔥 ATUALIZA CACHE
      final cached = UserCacheService.getCachedUser(user.uid);
      if (cached != null) {
        cached['photoUrl'] = downloadUrl;
      }

      if (!mounted) return;

      if (loadingAberto) {
        Navigator.of(context, rootNavigator: true).pop();
        loadingAberto = false;
      }

      setState(() {
        photoUrl = downloadUrl;
        _enviandoFoto = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto de perfil atualizada com sucesso')),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      if (loadingAberto) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      setState(() => _enviandoFoto = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro Firebase: ${e.code} | ${e.message}'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e, s) {
      debugPrint('ERRO FOTO PERFIL: $e');
      debugPrint('$s');

      if (!mounted) return;

      if (loadingAberto) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      setState(() => _enviandoFoto = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao atualizar foto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _closeDrawerIfOpen() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _trocarCondominio() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final doc = await docRef.get();
    final data = doc.data() ?? {};

    List<String> vinculados = [];
    if (data['condominiosVinculados'] is List) {
      vinculados = List<String>.from(
        data['condominiosVinculados'],
      ).map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList();
    } else {
      final condAtual = (data['cond'] ?? '').toString().trim();
      if (condAtual.isNotEmpty) vinculados = [condAtual];
    }

    if (vinculados.isEmpty) return;

    final ativos = <String>[];

    for (final cond in vinculados) {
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
        // ignora erros de leitura
      }
    }

    if (!mounted) return;

    if (ativos.isEmpty) {
      _closeDrawerIfOpen();

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (route) => false,
      );

      return;
    }

    String condSelecionado = (data['cond'] ?? '').toString().trim();
    if (condSelecionado.isEmpty || !ativos.contains(condSelecionado)) {
      condSelecionado = ativos.first;
    }

    await showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Escolha o condomínio',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              StatefulBuilder(
                builder: (context, setStateDialog) {
                  return DropdownButtonFormField<String>(
                    initialValue: condSelecionado,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    items: ativos
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setStateDialog(() => condSelecionado = value);
                      }
                    },
                  );
                },
              ),
              const SizedBox(height: 25),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () async {
                      await docRef.update({
                        'cond': condSelecionado,
                        'atualizadoEm': FieldValue.serverTimestamp(),
                      });

                      if (!context.mounted) return;

                      Navigator.pop(context);
                      _closeDrawerIfOpen();

                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const HomeBasePage()),
                      );
                    },
                    child: const Text('Trocar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFotoPerfil() {
    final temFoto = photoUrl.trim().isNotEmpty;
    const heroTag = 'drawer_profile_photo';

    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        GestureDetector(
          onTap: temFoto
              ? () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => VisualizarImagemPage(
                        imageUrl: photoUrl,
                        heroTag: heroTag,
                        nome: nomeUsuario.trim().isNotEmpty
                            ? nomeUsuario
                            : 'Usuário',
                      ),
                    ),
                  );
                }
              : null,
          child: Hero(
            tag: heroTag,
            child: CircleAvatar(
              radius: 38,
              backgroundColor: Colors.white,
              child: ClipOval(
                child: temFoto
                    ? CachedNetworkImage(
                        imageUrl: photoUrl,
                        width: 76,
                        height: 76,
                        fit: BoxFit.cover,
                        placeholder: (_, __) =>
                            const CircularProgressIndicator(strokeWidth: 2),
                        errorWidget: (_, __, ___) => const Icon(
                          Icons.person,
                          size: 40,
                          color: Colors.deepPurple,
                        ),
                      )
                    : const Icon(
                        Icons.person,
                        size: 40,
                        color: Colors.deepPurple,
                      ),
              ),
            ),
          ),
        ),
        Material(
          color: Colors.deepPurple,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _alterarFotoPerfil,
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: _enviandoFoto
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Drawer(
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              accountName: Text(nomeUsuario),
              accountEmail: Text(emailUsuario),
              currentAccountPicture: _buildFotoPerfil(),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Meu Perfil'),
              onTap: () async {
                Navigator.pop(context);

                final user = FirebaseAuth.instance.currentUser;
                if (user == null) return;

                final userDoc = await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .get();

                final data = userDoc.data() ?? {};
                final role = (data['role'] ?? '')
                    .toString()
                    .trim()
                    .toLowerCase();

                if (!context.mounted) return;

                if (role == 'morador') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PerfilMoradorPage(userId: user.uid),
                    ),
                  );
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MeuPerfilPage()),
                  );
                }
              },
            ),
            if (tipoUsuario == 'morador')
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('Alterar senha'),
                onTap: () {
                  _closeDrawerIfOpen();
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AlterarSenhaPage()),
                  );
                },
              ),
            if (tipoUsuario == 'sindico')
              ListTile(
                leading: const Icon(Icons.apartment),
                title: const Text('Trocar condomínio'),
                onTap: () async {
                  await _trocarCondominio();
                },
              ),
            const Spacer(),
            ListTile(
              leading: const Icon(Icons.privacy_tip, color: Color(0xFF5B3E8C)),
              title: const Text(
                'Política de Privacidade',
                style: TextStyle(color: Color(0xFF5B3E8C)),
              ),
              onTap: () {
                _closeDrawerIfOpen();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PoliticaPrivacidadePage(),
                  ),
                );
              },
            ),
            if (widget.showLogout)
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text('Sair', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  await FirebaseAuth.instance.signOut();

                  if (!context.mounted) return;

                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                    (route) => false,
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
