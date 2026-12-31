import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/financeiro/models/financeiro_model.dart';
import 'package:projeto_condomin/modules/financeiro/pages/criar_financeiro_page.dart';
import 'package:projeto_condomin/modules/financeiro/services/financeiro_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/app_layout.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/responsive.dart';

class DetalhesFinanceiroPage extends StatefulWidget {
  final FinanceiroModel item;

  const DetalhesFinanceiroPage({super.key, required this.item});

  @override
  State<DetalhesFinanceiroPage> createState() => _DetalhesFinanceiroPageState();
}

class _DetalhesFinanceiroPageState extends State<DetalhesFinanceiroPage> {
  final _service = FinanceiroService();

  bool _busy = false;
  String? _role;

  bool get _isSindico => _role == 'sindico';

  @override
  void initState() {
    super.initState();
    _carregarUsuario();
  }

  Future<void> _carregarUsuario() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;
      setState(() {
        _role = 'morador';
      });
      return;
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!mounted) return;

    setState(() {
      _role = (userDoc.data()?['role'] ?? 'morador').toString();
    });
  }

  String _moeda(double v) {
    return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(v);
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pago':
        return Colors.green;
      case 'vencido':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  Future<void> _editar() async {
    if (!_isSindico) return;

    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CriarFinanceiroPage(item: widget.item)),
    );

    if (ok == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _marcarPago() async {
    setState(() => _busy = true);
    try {
      await _service.marcarComoPago(widget.item.id);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _excluir() async {
    if (!_isSindico) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir lançamento'),
        content: const Text('Deseja realmente excluir este lançamento?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    setState(() => _busy = true);
    try {
      await _service.excluirLancamento(widget.item.id);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);
    final item = widget.item;

    if (_role == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xfff7f5fa),
      appBar: AppBarPadrao(
        titulo: 'Detalhes do lançamento',
        actions: [
          if (_isSindico)
            IconButton(
              onPressed: _busy ? null : _editar,
              icon: const Icon(Icons.edit, color: Colors.white),
            ),
          if (_isSindico)
            IconButton(
              onPressed: _busy ? null : _excluir,
              icon: const Icon(Icons.delete_outline, color: Colors.white),
            ),
        ],
      ),
      body: AppLayout(
        scroll: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.titulo,
              style: TextStyle(fontSize: r.title, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: r.gapSm),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text(item.tipo == 'entrada' ? 'Entrada' : 'Saída')),
                Chip(label: Text(item.categoria)),
                Chip(
                  label: Text(item.status.toUpperCase()),
                  backgroundColor: _statusColor(item.status).withOpacity(0.12),
                  labelStyle: TextStyle(color: _statusColor(item.status)),
                ),
              ],
            ),
            SizedBox(height: r.gapLg),
            _InfoTile(titulo: 'Valor', valor: _moeda(item.valor)),
            _InfoTile(
              titulo: 'Vencimento',
              valor: DateFormat('dd/MM/yyyy').format(item.vencimento),
            ),
            _InfoTile(
              titulo: 'Pago em',
              valor: item.pagoEm != null
                  ? DateFormat('dd/MM/yyyy').format(item.pagoEm!)
                  : '-',
            ),
            _InfoTile(titulo: 'Descrição', valor: item.descricao ?? '-'),
            _InfoTile(titulo: 'Observações', valor: item.observacoes ?? '-'),
            _InfoTile(titulo: 'Criado por', valor: item.criadoPorNome ?? '-'),
            SizedBox(height: r.gapLg),
            if (!item.isPago && _isSindico)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _marcarPago,
                  icon: const Icon(
                    Icons.check_circle_outline,
                    color: Colors.white,
                  ),
                  label: Text(
                    _busy ? 'Processando...' : 'Marcar como pago',
                    style: const TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6A5AE0),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String titulo;
  final String valor;

  const _InfoTile({required this.titulo, required this.valor});

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: r.gapSm),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: TextStyle(
              fontSize: r.small,
              fontWeight: FontWeight.w700,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            valor,
            style: TextStyle(fontSize: r.body, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
