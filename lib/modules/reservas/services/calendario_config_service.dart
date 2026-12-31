import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:projeto_condomin/modules/reservas/models/calendario_config_model.dart';

class CalendarioConfigService {
  final _fire = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _fire.collection('config_calendario');

  Future<CalendarioConfigModel> obterConfig(String cond) async {
    try {
      final doc = await _col.doc(cond).get();

      if (!doc.exists) {
        return CalendarioConfigModel(cond: cond, diasFimSemana: const [6, 7]);
      }

      return CalendarioConfigModel.fromMap(doc.data() ?? {});
    } catch (_) {
      return CalendarioConfigModel(cond: cond, diasFimSemana: const [6, 7]);
    }
  }
}
