import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreRefs {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> get condominios =>
      _db.collection('condominios');

  static CollectionReference apartamentos(String condominioId) {
    return FirebaseFirestore.instance
        .collection('condominios')
        .doc(condominioId)
        .collection('apartamentos');
  }
  
  static CollectionReference<Map<String, dynamic>> get users =>
      _db.collection('users');

  static CollectionReference<Map<String, dynamic>> get cobrancas =>
      _db.collection('cobrancas');
}
