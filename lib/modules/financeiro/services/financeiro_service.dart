import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:projeto_condomin/modules/financeiro/models/financeiro_model.dart';

class FinanceiroResumo {
  final double entradas;
  final double saidas;
  final double saldo;
  final int pendentes;
  final int vencidos;
  final int qtdPagos;
  final double valorPago;

  const FinanceiroResumo({
    required this.entradas,
    required this.saidas,
    required this.saldo,
    required this.pendentes,
    required this.vencidos,
    required this.qtdPagos,
    required this.valorPago,
  });
}

class FinanceiroService {
  final _db = FirebaseFirestore.instance;

  static const categoriasEntrada = <String>[
    'Taxa condominial',
    'Fundo de reserva',
    'Taxa extra',
    'Multa',
    'Reserva de espaço',
    'Outras receitas',
  ];

  static const categoriasSaida = <String>[
    'Água',
    'Luz',
    'Manutenção',
    'Limpeza',
    'Portaria',
    'Folha/Pagamentos',
    'Fornecedor',
    'Impostos',
    'Outras despesas',
  ];

  CollectionReference<Map<String, dynamic>> _col(String cond) {
    return _db.collection('condominios').doc(cond).collection('financeiro');
  }

  Future<String> obterCondAtual() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Usuário não autenticado');

    final userDoc = await _db.collection('users').doc(user.uid).get();
    final cond = (userDoc.data()?['cond'] ?? '').toString().trim();

    if (cond.isEmpty) throw Exception('Usuário sem condomínio');

    return cond;
  }

  Future<Map<String, dynamic>> _obterAutor() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Usuário não autenticado');

    final userDoc = await _db.collection('users').doc(user.uid).get();
    final data = userDoc.data() ?? {};

    return {
      'id': user.uid,
      'nome': (data['nome'] ?? '').toString(),
      'cond': (data['cond'] ?? '').toString(),
    };
  }

  Future<void> criarLancamento({
    required String titulo,
    required String tipo,
    required String categoria,
    required double valor,
    required DateTime vencimento,
    String status = 'pendente',
    String? descricao,
    String? observacoes,
  }) async {
    final autor = await _obterAutor();
    final cond = autor['cond'];

    await _col(cond).add({
      'cond': cond,
      'titulo': titulo,
      'tipo': tipo,
      'categoria': categoria,
      'valor': valor,
      'status': status,
      'vencimento': Timestamp.fromDate(vencimento),
      'pagoEm': status == 'pago' ? FieldValue.serverTimestamp() : null,
      'descricao': descricao,
      'observacoes': observacoes,
      'criadoPorId': autor['id'],
      'criadoPorNome': autor['nome'],
      'criadoEm': FieldValue.serverTimestamp(),
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
  }

  Future<void> atualizarLancamento({
    required String id,
    required String titulo,
    required String tipo,
    required String categoria,
    required double valor,
    required DateTime vencimento,
    required String status,
    String? descricao,
    String? observacoes,
  }) async {
    final cond = await obterCondAtual();

    await _col(cond).doc(id).update({
      'titulo': titulo,
      'tipo': tipo,
      'categoria': categoria,
      'valor': valor,
      'status': status,
      'vencimento': Timestamp.fromDate(vencimento),
      'descricao': descricao,
      'observacoes': observacoes,
      'pagoEm': status == 'pago' ? FieldValue.serverTimestamp() : null,
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
  }

  Future<void> excluirLancamento(String id) async {
    final cond = await obterCondAtual();
    await _col(cond).doc(id).delete();
  }

  Future<void> marcarComoPago(String id) async {
    final cond = await obterCondAtual();

    await _col(cond).doc(id).update({
      'status': 'pago',
      'pagoEm': FieldValue.serverTimestamp(),
      'atualizadoEm': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<FinanceiroModel>> streamLancamentos({
    required DateTime mes,
  }) async* {
    final cond = await obterCondAtual();

    final inicio = DateTime(mes.year, mes.month, 1);
    final fim = DateTime(mes.year, mes.month + 1, 1);

    yield* _col(cond)
        .where('vencimento', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
        .where('vencimento', isLessThan: Timestamp.fromDate(fim))
        .orderBy('vencimento')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((e) => FinanceiroModel.fromMap(e.id, e.data()))
              .toList(),
        );
  }

  Stream<FinanceiroResumo> streamResumoMes(DateTime mes) async* {
    yield* streamLancamentos(mes: mes).map((itens) {
      double entradas = 0;
      double saidas = 0;
      double valorPago = 0;

      int pendentes = 0;
      int vencidos = 0;
      int qtdPagos = 0;

      final hoje = DateTime.now();
      final hojeSemHora = DateTime(hoje.year, hoje.month, hoje.day);

      for (final i in itens) {
        if (i.tipo == 'entrada') {
          entradas += i.valor;
        } else {
          saidas += i.valor;
        }

        final vencidoAutomatico =
            i.status == 'pendente' && i.vencimento.isBefore(hojeSemHora);

        final statusReal = vencidoAutomatico ? 'vencido' : i.status;

        if (statusReal == 'pendente') pendentes++;
        if (statusReal == 'vencido') vencidos++;

        if (statusReal == 'pago') {
          qtdPagos++;
          valorPago += i.valor;
        }
      }

      return FinanceiroResumo(
        entradas: entradas,
        saidas: saidas,
        saldo: entradas - saidas,
        pendentes: pendentes,
        vencidos: vencidos,
        qtdPagos: qtdPagos,
        valorPago: valorPago,
      );
    });
  }
}
