import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:projeto_condomin/reestrutura/apartamento/service/apartamento_service.dart';
import 'package:projeto_condomin/reestrutura/condominio/service/condominio_service.dart';
import '../models/users_model.dart';
import 'condominio/models/condominio_model.dart';


class MigrationService {
  final CondominioService _condominioService = CondominioService();
  final ApartamentoService _apartamentoService = ApartamentoService();

  Future<void> migrarUsuarioSeNecessario(UsersModel user) async {
        // 🚫 USUÁRIO NOVO NÃO MIGRA
    if (user.role == 'pendente') return;

    // 🚫 SE NÃO TEM CONDOMINIO ANTIGO, NÃO MIGRA
    if (user.cond.isEmpty) return;

    // 🚫 SE JÁ TEM CONDOMINIO NOVO, NÃO MIGRA
    if (user.condominioId != null) return;
    
    // ✅ Já migrado
    if (user.condominioId != null && user.apartamentoId != null) {
      return;
    }

    //print('🔄 Migrando usuário ${user.nome}');

    // 1️⃣ Buscar ou criar condomínio
    var condominio =
        await _condominioService.buscarPorNome(user.cond);

    if (condominio == null) {
      final condominioId =
          await _condominioService.criarCondominio(
        CondominioModel(
          id: '',
          nome: user.cond,
          endereco: '',
          sindicoId: '',
        ),
      );

      condominio = CondominioModel(
        id: condominioId,
        nome: user.cond,
        endereco: '',
        sindicoId: '',
      );
    }

    String? apartamentoId;

    // 2️⃣ Se for morador, criar/buscar apartamento
    if (user.apartamento != null) {
      apartamentoId =
          await _apartamentoService.criarApartamentoSeNaoExistir(
        condominioId: condominio.id,
        numero: user.apartamento!,
      );
    }

    // 3️⃣ Atualizar user
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.id)
        .update({
      'condominioId': condominio.id,
      'apartamentoId': apartamentoId,
    });

    //print('✅ Usuário migrado com sucesso');
  }
}
