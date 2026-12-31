import 'package:cloud_firestore/cloud_firestore.dart';

class UserCacheService {
  static final Map<String, Map<String, dynamic>> _cache = {};

  static Future<void> preloadUsuarios(String cond) async {
    final query = await FirebaseFirestore.instance
        .collection('users')
        .where('cond', isEqualTo: cond)
        .get();

    for (final doc in query.docs) {
      _cache[doc.id] = doc.data();
    }
  }

  static Map<String, dynamic>? getCachedUser(String uid) {
    return _cache[uid];
  }

  static void clear() {
    _cache.clear();
  }
}
