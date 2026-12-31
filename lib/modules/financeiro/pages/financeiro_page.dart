import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/pdf_page.dart';
import 'package:projeto_condomin/modules/financeiro/models/financeiro_model.dart';
import 'package:projeto_condomin/modules/financeiro/pages/criar_financeiro_page.dart';
import 'package:projeto_condomin/modules/financeiro/pages/detalhes_financeiro_page.dart';
import 'package:projeto_condomin/modules/financeiro/services/financeiro_excel_service.dart';
import 'package:projeto_condomin/modules/financeiro/services/financeiro_pdf_service.dart';
import 'package:projeto_condomin/modules/financeiro/services/financeiro_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/app_layout.dart';
import 'package:projeto_condomin/shared/widgets/responsividade/responsive.dart';
import 'package:share_plus/share_plus.dart';

class FinanceiroPage extends StatefulWidget {
  const FinanceiroPage({super.key});

  @override
  State<FinanceiroPage> createState() => _FinanceiroPageState();
}

class _FinanceiroPageState extends State<FinanceiroPage> {
  final _service = FinanceiroService();
  final _pdfService = FinanceiroPdfService();
  final _excelService = FinanceiroExcelService();

  String? _role;
  String? _condUsuario;
  // ignore: unused_field
  String? _uid;

  bool get _isSindico => _role == 'sindico';

  DateTime _mesAtual = DateTime(DateTime.now().year, DateTime.now().month, 1);
  String _tipo = 'todos';
  String _status = 'todos';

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
        _uid = null;
        _role = 'morador';
        _condUsuario = '';
      });
      return;
    }

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!mounted) return;

    setState(() {
      _uid = user.uid;
      _condUsuario = (userDoc.data()?['cond'] ?? '').toString();
      _role = (userDoc.data()?['role'] ?? 'morador').toString();
    });
  }

  String _mesLabel(DateTime data) {
    final texto = DateFormat('MMMM yyyy', 'pt_BR').format(data);
    return texto.isNotEmpty
        ? '${texto[0].toUpperCase()}${texto.substring(1)}'
        : '';
  }

  String _moeda(double v) {
    return NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(v);
  }

  Future<void> _abrirCriacao() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CriarFinanceiroPage()),
    );
  }

  Future<void> _abrirDetalhes(FinanceiroModel item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DetalhesFinanceiroPage(item: item)),
    );
  }

  void _trocarMes(int delta) {
    setState(() {
      _mesAtual = DateTime(_mesAtual.year, _mesAtual.month + delta, 1);
    });
  }

  Color _tipoColor(String tipo) {
    return tipo == 'entrada' ? Colors.green : Colors.redAccent;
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

  List<FinanceiroModel> _aplicarFiltros(List<FinanceiroModel> itens) {
    var filtrados = [...itens];

    if (_tipo != 'todos') {
      filtrados = filtrados.where((e) => e.tipo == _tipo).toList();
    }

    if (_status != 'todos') {
      filtrados = filtrados.where((e) => e.status == _status).toList();
    }

    return filtrados;
  }

  Future<DateTime?> _selecionarMesParaExportacao({
    String acao = 'Gerar PDF',
  }) async {
    final agora = DateTime.now();

    int anoSelecionado = _mesAtual.year;
    int mesSelecionado = _mesAtual.month;

    return showDialog<DateTime>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final anos = List<int>.generate(10, (i) => agora.year - 5 + i);

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text('Selecionar mês do relatório'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: mesSelecionado,
                    decoration: InputDecoration(
                      labelText: 'Mês',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: List.generate(12, (index) {
                      final mes = index + 1;
                      final data = DateTime(2000, mes, 1);
                      final nomeMes = DateFormat('MMMM', 'pt_BR').format(data);
                      final label = nomeMes.isNotEmpty
                          ? '${nomeMes[0].toUpperCase()}${nomeMes.substring(1)}'
                          : mes.toString();

                      return DropdownMenuItem(value: mes, child: Text(label));
                    }),
                    onChanged: (value) {
                      if (value == null) return;
                      setStateDialog(() {
                        mesSelecionado = value;
                      });
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int>(
                    initialValue: anoSelecionado,
                    decoration: InputDecoration(
                      labelText: 'Ano',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: anos
                        .map(
                          (ano) => DropdownMenuItem(
                            value: ano,
                            child: Text(ano.toString()),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setStateDialog(() {
                        anoSelecionado = value;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6A5AE0),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(
                      context,
                      DateTime(anoSelecionado, mesSelecionado, 1),
                    );
                  },
                  child: Text(acao),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _abrirArquivo(File arquivo) async {
    await OpenFilex.open(arquivo.path);
  }

  Future<void> _compartilharArquivo({
    required File arquivo,
    required String texto,
  }) async {
    await Share.shareXFiles([XFile(arquivo.path)], text: texto, subject: texto);
  }

  Future<void> _mostrarAcoesArquivo({
    required File arquivo,
    required String titulo,
    required bool abrirVisualizadorPdf,
  }) async {
    if (!mounted) return;

    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                if (abrirVisualizadorPdf)
                  ListTile(
                    leading: const Icon(Icons.visibility_rounded),
                    title: const Text('Visualizar no app'),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        this.context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PdfViewerPage(url: arquivo.path, titulo: titulo),
                        ),
                      );
                    },
                  ),
                ListTile(
                  leading: const Icon(Icons.open_in_new_rounded),
                  title: const Text('Abrir em outro app'),
                  onTap: () async {
                    Navigator.pop(context);
                    await _abrirArquivo(arquivo);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.share_rounded),
                  title: const Text('Compartilhar'),
                  onTap: () async {
                    Navigator.pop(context);
                    await _compartilharArquivo(arquivo: arquivo, texto: titulo);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _exportarPdf() async {
    if (!_isSindico) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Apenas o síndico pode exportar relatórios.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final mes = await _selecionarMesParaExportacao(acao: 'Gerar PDF');
    if (mes == null) return;

    try {
      final itens = await _service.streamLancamentos(mes: mes).first;
      final filtrados = _aplicarFiltros(itens);

      if (filtrados.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Não há lançamentos em ${_mesLabel(mes)} para exportar.',
            ),
          ),
        );
        return;
      }

      final file = await _pdfService.gerarPdfFinanceiro(
        lancamentos: filtrados,
        mesReferencia: mes,
        nomeCondominio: _condUsuario,
      );

      if (!mounted) return;

      await _mostrarAcoesArquivo(
        arquivo: file,
        titulo: 'Financeiro - ${_mesLabel(mes)}',
        abrirVisualizadorPdf: true,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao exportar PDF: $e')));
    }
  }

  Future<void> _exportarExcel() async {
    if (!_isSindico) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Apenas o síndico pode exportar relatórios.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final mes = await _selecionarMesParaExportacao(acao: 'Gerar Excel');
    if (mes == null) return;

    try {
      final itens = await _service.streamLancamentos(mes: mes).first;
      final filtrados = _aplicarFiltros(itens);

      if (filtrados.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Não há lançamentos em ${_mesLabel(mes)} para exportar.',
            ),
          ),
        );
        return;
      }

      final file = await _excelService.gerarExcelFinanceiro(
        lancamentos: filtrados,
        mesReferencia: mes,
        nomeCondominio: _condUsuario,
      );

      if (!mounted) return;

      await _mostrarAcoesArquivo(
        arquivo: file,
        titulo: 'Financeiro Excel - ${_mesLabel(mes)}',
        abrirVisualizadorPdf: false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao exportar Excel: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    if (_role == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xfff7f5fa),
      appBar: AppBarPadrao(
        titulo: 'Financeiro',
        actions: [
          if (_isSindico)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onSelected: (value) {
                if (value == 'pdf') {
                  _exportarPdf();
                } else if (value == 'excel') {
                  _exportarExcel();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'pdf', child: Text('Exportar PDF')),
                PopupMenuItem(value: 'excel', child: Text('Exportar Excel')),
              ],
            ),
        ],
      ),
      floatingActionButton: _isSindico
          ? FloatingActionButton.extended(
              onPressed: _abrirCriacao,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Novo', style: TextStyle(color: Colors.white)),
              backgroundColor: const Color(0xFF6A5AE0),
            )
          : null,
      body: AppLayout(
        scroll: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Financeiro do condomínio',
              style: TextStyle(fontSize: r.title, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: r.gapXs),
            Text(
              'Controle de entradas e saídas',
              style: TextStyle(
                color: Colors.black.withOpacity(0.55),
                fontSize: r.body,
              ),
            ),
            SizedBox(height: r.gapLg),

            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.black.withOpacity(0.06)),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => _trocarMes(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      _mesLabel(_mesAtual),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: r.body,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _trocarMes(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),

            SizedBox(height: r.gapMd),

            StreamBuilder<FinanceiroResumo>(
              stream: _service.streamResumoMes(_mesAtual),
              builder: (context, snapshot) {
                final resumo =
                    snapshot.data ??
                    const FinanceiroResumo(
                      entradas: 0,
                      saidas: 0,
                      saldo: 0,
                      pendentes: 0,
                      vencidos: 0,
                      qtdPagos: 0,
                      valorPago: 0,
                    );

                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _ResumoCard(
                            titulo: 'Entradas',
                            valor: _moeda(resumo.entradas),
                            icon: Icons.arrow_downward_rounded,
                            color: Colors.green,
                          ),
                        ),
                        SizedBox(width: r.gapMd),
                        Expanded(
                          child: _ResumoCard(
                            titulo: 'Saídas',
                            valor: _moeda(resumo.saidas),
                            icon: Icons.arrow_upward_rounded,
                            color: Colors.redAccent,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: r.gapMd),
                    Row(
                      children: [
                        Expanded(
                          child: _ResumoCard(
                            titulo: 'Saldo',
                            valor: _moeda(resumo.saldo),
                            icon: Icons.account_balance_wallet_outlined,
                            color: const Color(0xFF6A5AE0),
                          ),
                        ),
                        SizedBox(width: r.gapMd),
                        Expanded(
                          child: _ResumoCard(
                            titulo: 'Valor pago',
                            valor: _moeda(resumo.valorPago),
                            icon: Icons.check_circle_outline_rounded,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),

            SizedBox(height: r.gapLg),

            Text(
              'Filtros',
              style: TextStyle(fontSize: r.body, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: r.gapSm),

            Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _tipo,
                  decoration: const InputDecoration(
                    labelText: 'Tipo',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'todos', child: Text('Todos')),
                    DropdownMenuItem(value: 'entrada', child: Text('Entradas')),
                    DropdownMenuItem(value: 'saida', child: Text('Saídas')),
                  ],
                  onChanged: (v) => setState(() => _tipo = v ?? 'todos'),
                ),
                SizedBox(height: r.gapSm),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(
                    labelText: 'Status',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'todos', child: Text('Todos')),
                    DropdownMenuItem(
                      value: 'pendente',
                      child: Text('Pendente'),
                    ),
                    DropdownMenuItem(value: 'pago', child: Text('Pago')),
                    DropdownMenuItem(value: 'vencido', child: Text('Vencido')),
                  ],
                  onChanged: (v) => setState(() => _status = v ?? 'todos'),
                ),
              ],
            ),

            SizedBox(height: r.gapLg),

            Text(
              'Lançamentos',
              style: TextStyle(fontSize: r.body, fontWeight: FontWeight.w900),
            ),
            SizedBox(height: r.gapSm),

            StreamBuilder<List<FinanceiroModel>>(
              stream: _service.streamLancamentos(mes: _mesAtual),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                final itens = _aplicarFiltros(snapshot.data ?? []);

                if (itens.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.black.withOpacity(0.06)),
                    ),
                    child: const Text('Nenhum lançamento encontrado.'),
                  );
                }

                return Column(
                  children: itens.map((item) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => _abrirDetalhes(item),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.black.withOpacity(0.06),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: _tipoColor(
                                      item.tipo,
                                    ).withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    item.tipo == 'entrada'
                                        ? Icons.arrow_downward_rounded
                                        : Icons.arrow_upward_rounded,
                                    color: _tipoColor(item.tipo),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.titulo,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: r.body,
                                        ),
                                      ),
                                      SizedBox(height: r.gapXs),
                                      Text(
                                        item.categoria,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.grey[700],
                                          fontSize: r.small,
                                        ),
                                      ),
                                      SizedBox(height: r.gapXs),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          Text(
                                            DateFormat(
                                              'dd/MM/yyyy',
                                            ).format(item.vencimento),
                                            style: TextStyle(
                                              fontSize: r.small,
                                              color: Colors.grey[700],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _statusColor(
                                                item.status,
                                              ).withOpacity(0.12),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              item.status.toUpperCase(),
                                              style: TextStyle(
                                                color: _statusColor(
                                                  item.status,
                                                ),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _moeda(item.valor),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: r.body,
                                    color: _tipoColor(item.tipo),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            SizedBox(height: r.gapXl * 2),
          ],
        ),
      ),
    );
  }
}

class _ResumoCard extends StatelessWidget {
  final String titulo;
  final String valor;
  final IconData icon;
  final Color color;

  const _ResumoCard({
    required this.titulo,
    required this.valor,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color),
          ),
          SizedBox(height: r.gapSm),
          Text(
            titulo,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: r.small),
          ),
          SizedBox(height: r.gapXs),
          Text(
            valor,
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: r.body),
          ),
        ],
      ),
    );
  }
}
