import '../models/condominio_model.dart';
import '../../utils/firestore_ref.dart';

class CondominioService {
  Future<String> criarCondominio(CondominioModel model) async {
    final doc = await FirestoreRefs.condominios.add(model.toMap());
    return doc.id;
  }

  Future<CondominioModel?> buscarPorNome(String nome) async {
    final query = await FirestoreRefs.condominios
        .where('nome', isEqualTo: nome)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;

    final doc = query.docs.first;
    return CondominioModel.fromMap(doc.id, doc.data());
  }
}
