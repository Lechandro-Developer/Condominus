import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/agenda_item_model.dart';

class AgendaService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const tiposTarefa = [
    {'value': 'tarefa', 'label': 'Tarefa', 'icon': 'check'},
    {'value': 'reuniao', 'label': 'Reunião', 'icon': 'people'},
    {'value': 'vistoria', 'label': 'Vistoria', 'icon': 'search'},
    {'value': 'outro', 'label': 'Outro', 'icon': 'more'},
  ];

  static const coresTarefa = [
    {'value': 'azul', 'label': 'Azul'},
    {'value': 'verde', 'label': 'Verde'},
    {'value': 'amarelo', 'label': 'Amarelo'},
    {'value': 'vermelho', 'label': 'Vermelho'},
    {'value': 'roxo', 'label': 'Roxo'},
  ];

  static Stream<List<AgendaItemModel>> streamTarefasAgenda(String cond) {
    if (cond.trim().isEmpty) return const Stream.empty();

    return _db
        .collection('agenda')
        .where('cond', isEqualTo: cond)
        .orderBy('dataHora', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => AgendaItemModel.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  static Future<void> criarTarefaAgenda({
    required String cond,
    required String autorId,
    required String titulo,
    String descricao = '',
    required DateTime dataHora,
    String tipo = 'tarefa',
    String cor = 'azul',
  }) async {
    if (cond.trim().isEmpty || titulo.trim().isEmpty) {
      throw Exception('Campos obrigatórios: cond, titulo e dataHora.');
    }

    await _db.collection('agenda').add({
      'cond': cond,
      'autorId': autorId,
      'titulo': titulo.trim(),
      'descricao': descricao.trim(),
      'dataHora': Timestamp.fromDate(dataHora),
      'tipo': tipo,
      'cor': cor,
      'concluida': false,
      'origem': 'manual',
      'criadoEm': FieldValue.serverTimestamp(),
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> atualizarTarefaAgenda({
    required String tarefaId,
    String? titulo,
    String? descricao,
    DateTime? dataHora,
    String? tipo,
    String? cor,
    bool? concluida,
  }) async {
    if (tarefaId.trim().isEmpty) {
      throw Exception('tarefaId obrigatório.');
    }

    final data = <String, dynamic>{
      'atualizadoEm': FieldValue.serverTimestamp(),
    };

    if (titulo != null) data['titulo'] = titulo.trim();
    if (descricao != null) data['descricao'] = descricao.trim();
    if (dataHora != null) data['dataHora'] = Timestamp.fromDate(dataHora);
    if (tipo != null) data['tipo'] = tipo;
    if (cor != null) data['cor'] = cor;
    if (concluida != null) data['concluida'] = concluida;

    await _db.collection('agenda').doc(tarefaId).update(data);
  }

  static Future<void> excluirTarefaAgenda(String tarefaId) async {
    if (tarefaId.trim().isEmpty) {
      throw Exception('tarefaId obrigatório.');
    }
    await _db.collection('agenda').doc(tarefaId).delete();
  }
}
