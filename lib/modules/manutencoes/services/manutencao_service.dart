import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:projeto_condomin/modules/notificacoes/services/notificacoes_service.dart';

import '../models/manutencao_model.dart';

class ManutencaoService {
  static DateTime _normalizarDia(DateTime value) {
    return DateTime(
      value.year,
      value.month,
      value.day,
      value.hour,
      value.minute,
      value.second,
      value.millisecond,
      value.microsecond,
    );
  }

  static DateTime _somarRecorrencia({
    required DateTime base,
    required int valor,
    required String unidade,
  }) {
    switch (unidade.toLowerCase()) {
      case 'dias':
        return base.add(Duration(days: valor));
      case 'semanas':
        return base.add(Duration(days: valor * 7));
      case 'meses':
        return DateTime(
          base.year,
          base.month + valor,
          base.day,
          base.hour,
          base.minute,
          base.second,
          base.millisecond,
          base.microsecond,
        );
      case 'trimestres':
        return DateTime(
          base.year,
          base.month + (valor * 3),
          base.day,
          base.hour,
          base.minute,
          base.second,
          base.millisecond,
          base.microsecond,
        );
      case 'anos':
        return DateTime(
          base.year + valor,
          base.month,
          base.day,
          base.hour,
          base.minute,
          base.second,
          base.millisecond,
          base.microsecond,
        );
      default:
        return base.add(Duration(days: valor));
    }
  }

  static DateTime? _calcularPrimeiroLembretePreventiva({
    required DateTime? base,
    required int? valor,
    required String? unidade,
  }) {
    if (base == null || valor == null || valor <= 0) return null;

    final unidadeNormalizada = (unidade ?? '').trim().toLowerCase();
    if (unidadeNormalizada.isEmpty) return null;

    DateTime data = base;
    final agora = DateTime.now();

    while (data.isBefore(agora)) {
      data = _somarRecorrencia(
        base: data,
        valor: valor,
        unidade: unidadeNormalizada,
      );
    }

    return data;
  }

  static Future<DocumentReference> criarManutencao(
    ManutencaoModel manutencao,
  ) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Usuário não autenticado.');

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final data = userDoc.data() ?? {};
    final role = (data['role'] ?? '').toString().trim();
    final cond = (data['cond'] ?? '').toString().trim();
    final nomeAutor = (data['nome'] ?? 'Usuário').toString();

    if (role != 'sindico') {
      throw Exception('Apenas síndico pode criar manutenções.');
    }

    if (cond.isEmpty) {
      throw Exception('Condomínio não encontrado.');
    }

    final isPreventiva =
        (manutencao.tipo ?? 'corretiva').toLowerCase() == 'preventiva';

    final primeiroLembrete =
        manutencao.proximoLembreteEm ??
        _calcularPrimeiroLembretePreventiva(
          base: manutencao.dataBasePreventiva,
          valor: manutencao.recorrenciaValor,
          unidade: manutencao.recorrenciaUnidade,
        );

    final payload = <String, dynamic>{
      'titulo': manutencao.titulo,
      'descricao': manutencao.descricao,
      'local': manutencao.local,
      'prioridade': manutencao.prioridade,
      'status': manutencao.status,
      'responsavel': manutencao.responsavel ?? '',
      'observacoes': manutencao.observacoes ?? '',
      'fotoAntes': manutencao.fotoAntes ?? <String>[],
      'fotoDepois': manutencao.fotoDepois ?? <String>[],
      'cond': cond,
      'autorId': user.uid,
      'autorNome': nomeAutor,
      'criadoEm': FieldValue.serverTimestamp(),
      'atualizadoEm': FieldValue.serverTimestamp(),
      'tipo': manutencao.tipo ?? 'corretiva',
      'lembreteAtivo': isPreventiva ? manutencao.lembreteAtivo : false,
      'recorrenciaValor': isPreventiva ? manutencao.recorrenciaValor : null,
      'recorrenciaUnidade': isPreventiva ? manutencao.recorrenciaUnidade : null,
      'dataBasePreventiva':
          isPreventiva && manutencao.dataBasePreventiva != null
          ? Timestamp.fromDate(manutencao.dataBasePreventiva!)
          : null,
      'proximoLembreteEm': isPreventiva && primeiroLembrete != null
          ? Timestamp.fromDate(primeiroLembrete)
          : null,
      'ultimaExecucaoEm': manutencao.ultimaExecucaoEm != null
          ? Timestamp.fromDate(manutencao.ultimaExecucaoEm!)
          : null,
      'execucoesPreventivas': isPreventiva
          ? manutencao.execucoesPreventivas.map((e) => e.toMap()).toList()
          : <Map<String, dynamic>>[],
      'ultimoAvisoUmDiaAntesEm': null,
      'ultimoAvisoNoDiaEm': null,
      'ultimoAvisoAtrasadoEm': null,
      'ultimoLembreteEnviadoEm': null,
      'ultimoCicloNotificadoEm': null,
    };

    if (!isPreventiva &&
        manutencao.status == 'Concluída' &&
        manutencao.ultimaExecucaoEm != null) {
      payload['finalizadoEm'] = Timestamp.fromDate(
        manutencao.ultimaExecucaoEm!,
      );
    }

    final docRef = await FirebaseFirestore.instance
        .collection('manutencao')
        .add(payload);

    final moradoresSnap = await FirebaseFirestore.instance
        .collection('users')
        .where('cond', isEqualTo: cond)
        .get();

    for (final morador in moradoresSnap.docs) {
      if (morador.id == user.uid) continue;

      await NotificacoesService.adicionarParaUser(
        userId: morador.id,
        titulo: 'Nova manutenção',
        descricao: manutencao.titulo,
        tipo: 'manutencao',
        refId: docRef.id,
        rota: '/manutencao/detalhes',
      );
    }

    return docRef;
  }

  static Stream<List<ManutencaoModel>> buscarManutencoes(String cond) {
    if (cond.trim().isEmpty) return const Stream.empty();

    return FirebaseFirestore.instance
        .collection('manutencao')
        .where('cond', isEqualTo: cond.trim())
        .orderBy('criadoEm', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ManutencaoModel.fromFirestore(doc))
              .toList(),
        );
  }

  static Future<List<ManutencaoModel>> buscarManutencoesUmaVez(
    String cond,
  ) async {
    if (cond.trim().isEmpty) return <ManutencaoModel>[];

    final snapshot = await FirebaseFirestore.instance
        .collection('manutencao')
        .where('cond', isEqualTo: cond.trim())
        .orderBy('criadoEm', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => ManutencaoModel.fromFirestore(doc))
        .toList();
  }

  static Stream<List<ManutencaoModel>> contarManutencoes() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return Stream.value([]);

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get()
        .asStream()
        .asyncExpand((userDoc) {
          final cond = (userDoc.data()?['cond'] ?? '').toString().trim();
          if (cond.isEmpty) return Stream.value([]);

          return FirebaseFirestore.instance
              .collection('manutencao')
              .where('cond', isEqualTo: cond)
              .where('status', isEqualTo: 'Em andamento')
              .snapshots()
              .map(
                (snapshot) => snapshot.docs
                    .map((doc) => ManutencaoModel.fromFirestore(doc))
                    .toList(),
              );
        });
  }

  static Future<void> excluirManutencao(String manutencaoId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Usuário não autenticado.');

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final role = ((userDoc.data()?['role']) ?? '').toString().trim();
    if (role != 'sindico') {
      throw Exception('Apenas síndico pode excluir manutenções.');
    }

    await FirebaseFirestore.instance
        .collection('manutencao')
        .doc(manutencaoId)
        .delete();
  }

  static Future<void> atualizarManutencao({
    required String manutencaoId,
    required String titulo,
    required String descricao,
    required String local,
    required String prioridade,
    required String status,
    String? responsavel,
    String? observacoes,
    List<String>? fotoAntes,
    List<String>? fotoDepois,
    String? tipo,
    bool? lembreteAtivo,
    int? recorrenciaValor,
    String? recorrenciaUnidade,
    DateTime? dataBasePreventiva,
    DateTime? proximoLembreteEm,
    DateTime? ultimaExecucaoEm,
    List<Map<String, dynamic>>? execucoesPreventivas,
    DateTime? concluidaEm,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Usuário não autenticado.');

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final role = ((userDoc.data()?['role']) ?? '').toString().trim();
    if (role != 'sindico') {
      throw Exception('Apenas síndico pode editar manutenções.');
    }

    final docRef = FirebaseFirestore.instance
        .collection('manutencao')
        .doc(manutencaoId);

    final doc = await docRef.get();
    if (!doc.exists) {
      throw Exception('Manutenção não encontrada.');
    }

    final dataAtual = doc.data() ?? {};

    final tipoFinal = (tipo ?? dataAtual['tipo'] ?? 'corretiva')
        .toString()
        .trim()
        .toLowerCase();

    final isPreventiva = tipoFinal == 'preventiva';

    final recorrenciaValorFinal =
        recorrenciaValor ??
        (dataAtual['recorrenciaValor'] is num
            ? (dataAtual['recorrenciaValor'] as num).toInt()
            : null);

    final recorrenciaUnidadeFinal =
        (recorrenciaUnidade ?? dataAtual['recorrenciaUnidade'] ?? '')
            .toString()
            .trim();

    DateTime? _asDate(dynamic v) {
      if (v is Timestamp) return v.toDate();
      if (v is DateTime) return v;
      return null;
    }

    final dataBaseFinal =
        dataBasePreventiva ?? _asDate(dataAtual['dataBasePreventiva']);
    final proximoAtual = _asDate(dataAtual['proximoLembreteEm']);

    final houveMudancaDeCiclo =
        isPreventiva &&
        (tipo != null ||
            lembreteAtivo != null ||
            recorrenciaValor != null ||
            recorrenciaUnidade != null ||
            dataBasePreventiva != null ||
            proximoLembreteEm != null);

    final data = <String, dynamic>{
      'titulo': titulo,
      'descricao': descricao,
      'local': local,
      'prioridade': prioridade,
      'status': status,
      'responsavel': (responsavel ?? '').trim(),
      'observacoes': (observacoes ?? '').trim(),
      'atualizadoEm': FieldValue.serverTimestamp(),
    };

    if (fotoAntes != null) data['fotoAntes'] = fotoAntes;
    if (fotoDepois != null) data['fotoDepois'] = fotoDepois;

    if (tipo != null) data['tipo'] = tipo;
    if (lembreteAtivo != null) data['lembreteAtivo'] = lembreteAtivo;
    if (recorrenciaValor != null) data['recorrenciaValor'] = recorrenciaValor;
    if (recorrenciaUnidade != null) {
      data['recorrenciaUnidade'] = recorrenciaUnidade;
    }

    if (dataBasePreventiva != null) {
      data['dataBasePreventiva'] = Timestamp.fromDate(dataBasePreventiva);
    }

    if (isPreventiva) {
      DateTime? proximoFinal = proximoLembreteEm;

      if (proximoFinal == null && houveMudancaDeCiclo) {
        proximoFinal = _calcularPrimeiroLembretePreventiva(
          base: dataBaseFinal,
          valor: recorrenciaValorFinal,
          unidade: recorrenciaUnidadeFinal,
        );
      }

      if (proximoFinal == null && proximoAtual != null) {
        proximoFinal = proximoAtual;
      }

      if (proximoFinal != null) {
        data['proximoLembreteEm'] = Timestamp.fromDate(proximoFinal);
      }

      if (houveMudancaDeCiclo) {
        data['ultimoCicloNotificadoEm'] = null;
        data['ultimoAvisoUmDiaAntesEm'] = null;
        data['ultimoAvisoNoDiaEm'] = null;
        data['ultimoAvisoAtrasadoEm'] = null;
        data['ultimoLembreteEnviadoEm'] = null;
      }
    } else {
      data['proximoLembreteEm'] = null;
      data['dataBasePreventiva'] = null;
      data['recorrenciaValor'] = null;
      data['recorrenciaUnidade'] = null;
      data['lembreteAtivo'] = false;
    }

    if (ultimaExecucaoEm != null) {
      final ts = Timestamp.fromDate(_normalizarDia(ultimaExecucaoEm));

      if (isPreventiva) {
        data['ultimaExecucaoEm'] = ts;
      } else {
        data['finalizadoEm'] = ts;
      }
    }

    if (concluidaEm != null) {
      data['finalizadoEm'] = Timestamp.fromDate(concluidaEm);
    }

    if (execucoesPreventivas != null) {
      data['execucoesPreventivas'] = execucoesPreventivas;
    }

    await docRef.update(data);
  }

  static Future<void> registrarExecucaoPreventiva({
    required ManutencaoModel manutencao,
    String observacoes = '',
    List<String> fotos = const [],
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Usuário não autenticado.');

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final role = ((userDoc.data()?['role']) ?? '').toString().trim();
    if (role != 'sindico') {
      throw Exception('Apenas síndico pode registrar execução.');
    }

    final docRef = FirebaseFirestore.instance
        .collection('manutencao')
        .doc(manutencao.id);

    final agora = DateTime.now();

    DateTime calcularProximaData() {
      final base = manutencao.dataBasePreventiva ?? agora;
      final valor = manutencao.recorrenciaValor ?? 1;
      final unidade = (manutencao.recorrenciaUnidade ?? 'meses').toLowerCase();

      DateTime proxima = base;

      while (!proxima.isAfter(agora) ||
          (manutencao.proximoLembreteEm != null &&
              !proxima.isAfter(manutencao.proximoLembreteEm!))) {
        proxima = _somarRecorrencia(
          base: proxima,
          valor: valor,
          unidade: unidade,
        );
      }

      return proxima;
    }

    final proximaData = calcularProximaData();

    final novaExecucao = {
      'executadoEm': Timestamp.fromDate(agora),
      'observacoes': observacoes,
      'fotos': fotos,
      'proximoLembreteGeradoEm': Timestamp.fromDate(proximaData),
    };

    await docRef.update({
      'status': 'Em andamento',
      'ultimaExecucaoEm': FieldValue.serverTimestamp(),
      'proximoLembreteEm': Timestamp.fromDate(proximaData),
      'ultimoCicloNotificadoEm': null,
      'ultimoAvisoUmDiaAntesEm': null,
      'ultimoAvisoNoDiaEm': null,
      'ultimoAvisoAtrasadoEm': null,
      'ultimoLembreteEnviadoEm': null,
      'execucoesPreventivas': FieldValue.arrayUnion([novaExecucao]),
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
  }
}
