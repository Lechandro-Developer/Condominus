import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:projeto_condomin/reestrutura/utils/firestore_ref.dart';
import '../models/apartamento_model.dart';

class ApartamentoService {
  // ignore: unused_field
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> criarApartamentoSeNaoExistir({
    required String condominioId,
    required String numero,
  }) async {

    final apartamentosRef = FirestoreRefs.apartamentos(condominioId);

    final query = await apartamentosRef
        .where('numero', isEqualTo: numero)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) {
      return query.docs.first.id;
    }

    final model = ApartamentoModel(
      id: '',
      numero: numero,
    );

    final doc = await apartamentosRef.add(model.toMap());

    return doc.id;
  }
}
