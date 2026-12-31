import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class AchadosStorageService {
  static final _storage = FirebaseStorage.instance;

  /// Upload de imagem do Achados & Perdidos.
  /// Retorna a downloadURL.
  static Future<String> uploadImagemAchado({
    required String cond,
    required Uint8List bytes,
    String? fileName,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw Exception('Usuário não autenticado');
    }

    final ts = DateTime.now().millisecondsSinceEpoch;
    final safeName = (fileName == null || fileName.trim().isEmpty)
        ? 'foto_$ts.jpg'
        : fileName.trim();

    final ref = _storage
        .ref()
        .child('condominios')
        .child(cond)
        .child('achados_perdidos')
        .child(uid)
        .child('$ts-$safeName');

    final metadata = SettableMetadata(
      contentType: 'image/jpeg',
      customMetadata: {'cond': cond, 'uid': uid, 'modulo': 'achados_perdidos'},
    );

    final task = await ref.putData(bytes, metadata);
    return task.ref.getDownloadURL();
  }
}
