import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:projeto_condomin/modules/advertencias/models/advertencias_model.dart';
import 'package:projeto_condomin/modules/advertencias/services/advertencias_service.dart';
import 'package:projeto_condomin/modules/advertencias/services/ocorrencias_excel_service.dart';
import 'package:projeto_condomin/modules/advertencias/services/ocorrencias_pdf_service.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/pdf_page.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:share_plus/share_plus.dart';

import 'detalhes_advertencia_page.dart';
import 'gerenciar_tipos_advertencia_page.dart';
import 'nova_advertencia_page.dart';

class OcorrenciasPage extends StatefulWidget {
  const OcorrenciasPage({super.key});

  @override
  State<OcorrenciasPage> createState() => _OcorrenciasPageState();
}

class _OcorrenciasPageState extends State<OcorrenciasPage> {
  final _pdfService = OcorrenciasPdfService();
  final _excelService = OcorrenciasExcelService();

  final TextEditingController _buscaController = TextEditingController();

  final ValueNotifier<String> _buscaNotifier = ValueNotifier('');
  final ValueNotifier<String> _statusNotifier = ValueNotifier('Todos');
  final ValueNotifier<String> _tipoNotifier = ValueNotifier('Todos');

  String? _condUsuario;
  String? _role;

  final _dfData = DateFormat('dd/MM/yyyy');
  final _dfMesAno = DateFormat('MMMM/yyyy', 'pt_BR');
  final _moeda = NumberFormat.simpleCurrency(locale: 'pt_BR');

  @override
  void initState() {
    super.initState();
    _carregarUsuario();
  }

  @override
  void dispose() {
    _buscaController.dispose();
    _buscaNotifier.dispose();
    _statusNotifier.dispose();
    _tipoNotifier.dispose();
    super.dispose();
  }

  Future<void> _carregarUsuario() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;
      setState(() {
        _condUsuario = '';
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
      _condUsuario = (userDoc.data()?['cond'] ?? '').toString();
      _role = (userDoc.data()?['role'] ?? 'morador').toString();
    });
  }

  String _labelMesAno(DateTime data) {
    final texto = _dfMesAno.format(DateTime(data.year, data.month));
    return texto.isNotEmpty
        ? '${texto[0].toUpperCase()}${texto.substring(1)}'
        : '';
  }

  Future<DateTime?> _selecionarMesParaExportacao({
    String acao = 'Gerar PDF',
  }) async {
    final agora = DateTime.now();

    int anoSelecionado = agora.year;
    int mesSelecionado = agora.month;

    final resultado = await showDialog<DateTime>(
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
                      setStateDialog(() => mesSelecionado = value);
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
                      setStateDialog(() => anoSelecionado = value);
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
                    backgroundColor: Colors.deepPurple,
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

    return resultado;
  }

  List<OcorrenciasModel> _filtrarAdvertencias({
    required List<OcorrenciasModel> lista,
    required String filtro,
    required String statusSelecionado,
    required String tipoSelecionado,
  }) {
    return lista.where((o) {
      final busca = filtro.trim().toLowerCase();
      final statusOriginal = (o.status ?? 'aberta').trim().toLowerCase();
      final tipo = o.tipo.trim();

      final textoBusca = [
        o.moradorNome,
        o.apartamento,
        o.bloco ?? '',
        o.descricao,
        o.tipo,
        _statusLabel(o),
      ].join(' ').toLowerCase();

      final matchBusca = busca.isEmpty || textoBusca.contains(busca);

      final matchStatus =
          statusSelecionado == 'Todos' ||
          (statusSelecionado == 'Abertas' && statusOriginal == 'aberta') ||
          (statusSelecionado == 'Em análise' &&
              statusOriginal == 'em_analise') ||
          (statusSelecionado == 'Resolvidas' && statusOriginal == 'resolvida');

      final matchTipo = tipoSelecionado == 'Todos' || tipo == tipoSelecionado;

      return matchBusca && matchStatus && matchTipo;
    }).toList();
  }

  String _statusLabel(OcorrenciasModel o) {
    final status = (o.status ?? 'aberta').trim().toLowerCase();

    switch (status) {
      case 'aberta':
        return 'Aberta';
      case 'em_analise':
        return 'Em análise';
      case 'resolvida':
        return 'Resolvida';
      default:
        return 'Aberta';
    }
  }

  Color _statusColor(OcorrenciasModel o) {
    final status = (o.status ?? 'aberta').trim().toLowerCase();

    switch (status) {
      case 'aberta':
        return Colors.orange;
      case 'em_analise':
        return Colors.blue;
      case 'resolvida':
        return Colors.green;
      default:
        return Colors.orange;
    }
  }

  IconData _statusIcon(OcorrenciasModel o) {
    final status = (o.status ?? 'aberta').trim().toLowerCase();

    switch (status) {
      case 'aberta':
        return Icons.report_problem_rounded;
      case 'em_analise':
        return Icons.search_rounded;
      case 'resolvida':
        return Icons.verified_rounded;
      default:
        return Icons.report_problem_rounded;
    }
  }

  List<OcorrenciasModel> _filtrarOcorrenciasDoMes(
    List<OcorrenciasModel> ocorrencias,
    DateTime mes,
  ) {
    final inicio = DateTime(mes.year, mes.month, 1);
    final fim = DateTime(mes.year, mes.month + 1, 1);

    return ocorrencias.where((o) {
      return !o.criadoEm.isBefore(inicio) && o.criadoEm.isBefore(fim);
    }).toList()..sort((a, b) => a.criadoEm.compareTo(b.criadoEm));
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
    required bool permitirVisualizarNoApp,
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
                if (permitirVisualizarNoApp)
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

  Future<void> _exportarPdf(List<OcorrenciasModel> ocorrencias) async {
    if (_role != 'sindico') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Apenas o síndico pode exportar advertências'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final mes = await _selecionarMesParaExportacao(acao: 'Gerar PDF');
    if (mes == null) return;

    final ocorrenciasDoMes = _filtrarOcorrenciasDoMes(ocorrencias, mes);

    if (ocorrenciasDoMes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não há advertências em ${_labelMesAno(mes)} para exportar.',
          ),
        ),
      );
      return;
    }

    try {
      final File arquivo = await _pdfService.gerarPdfOcorrencias(
        ocorrencias: ocorrenciasDoMes,
        tituloRelatorio: 'Relatório de Advertências',
        nomeCondominio: _condUsuario,
        mesReferencia: mes,
      );

      if (!mounted) return;

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo: 'Advertências - ${_labelMesAno(mes)}',
        permitirVisualizarNoApp: true,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao gerar PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _exportarExcel(List<OcorrenciasModel> ocorrencias) async {
    if (_role != 'sindico') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Apenas o síndico pode exportar advertências'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final mes = await _selecionarMesParaExportacao(acao: 'Gerar Excel');
    if (mes == null) return;

    final ocorrenciasDoMes = _filtrarOcorrenciasDoMes(ocorrencias, mes);

    if (ocorrenciasDoMes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não há advertências em ${_labelMesAno(mes)} para exportar.',
          ),
        ),
      );
      return;
    }

    try {
      final File arquivo = await _excelService.gerarExcelOcorrencias(
        ocorrencias: ocorrenciasDoMes,
        nomeCondominio: _condUsuario ?? '',
        mesReferencia: mes,
      );

      if (!mounted) return;

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo: 'Advertências Excel - ${_labelMesAno(mes)}',
        permitirVisualizarNoApp: false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao gerar Excel: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildFiltroComTitulo({
    required String titulo,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        child,
      ],
    );
  }

  Widget _buildDropdownSelected({required String label}) {
    return Center(
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _statusDropdown(String statusSelecionado) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: statusSelecionado,
          dropdownColor: const Color(0xFF8E58C7),
          borderRadius: BorderRadius.circular(16),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white,
            size: 20,
          ),
          isExpanded: true,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          items: const [
            DropdownMenuItem(value: 'Todos', child: Text('Todas')),
            DropdownMenuItem(value: 'Abertas', child: Text('Abertas')),
            DropdownMenuItem(value: 'Em análise', child: Text('Em análise')),
            DropdownMenuItem(value: 'Resolvidas', child: Text('Resolvidas')),
          ],
          onChanged: (value) {
            if (value != null) {
              _statusNotifier.value = value;
            }
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Todas'),
              _buildDropdownSelected(label: 'Abertas'),
              _buildDropdownSelected(label: 'Em análise'),
              _buildDropdownSelected(label: 'Resolvidas'),
            ];
          },
        ),
      ),
    );
  }

  Widget _tipoDropdown({
    required String tipoSelecionado,
    required List<String> opcoes,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: tipoSelecionado,
          dropdownColor: const Color(0xFF8E58C7),
          borderRadius: BorderRadius.circular(16),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white,
            size: 20,
          ),
          isExpanded: true,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          items: opcoes
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (value) {
            if (value != null) {
              _tipoNotifier.value = value;
            }
          },
          selectedItemBuilder: (context) {
            return opcoes.map((e) => _buildDropdownSelected(label: e)).toList();
          },
        ),
      ),
    );
  }

  Widget _header({
    required int total,
    required List<String> opcoesTipos,
    required String statusSelecionado,
    required String tipoSelecionado,
    required List<OcorrenciasModel> ocorrenciasParaExportar,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF6A5AE0), Color(0xFFA452BA)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6A5AE0).withOpacity(0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.report_problem_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Advertências',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  Text(
                    '$total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  if (_role == 'sindico')
                    InkWell(
                      onTap: () => _exportarPdf(ocorrenciasParaExportar),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.picture_as_pdf_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  if (_role == 'sindico') const SizedBox(width: 8),
                  if (_role == 'sindico')
                    InkWell(
                      onTap: () => _exportarExcel(ocorrenciasParaExportar),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1D6F42),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Image.asset(
                            'assets/images/excel.png',
                            width: 42,
                            height: 42,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  if (_role == 'sindico')
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NovaOcorrenciaPage(),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.deepPurple,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.add_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _buscaController,
            decoration: InputDecoration(
              hintText: 'Buscar advertência, morador, bloco...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (v) => _buscaNotifier.value = v.toLowerCase(),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildFiltroComTitulo(
                  titulo: 'Status',
                  child: _statusDropdown(statusSelecionado),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildFiltroComTitulo(
                  titulo: 'Tipo',
                  child: _tipoDropdown(
                    tipoSelecionado: tipoSelecionado,
                    opcoes: opcoesTipos,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _loadingState({required String text}) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F7FB),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(width: 12),
            Text(text, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F7FB),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: Colors.deepPurple.withOpacity(0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.inbox_rounded,
                size: 34,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Nenhuma advertência cadastrada',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'Ajuste os filtros ou toque no botão + para criar uma advertência.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.black.withOpacity(0.55),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardOcorrencia(OcorrenciasModel item) {
    final tipoNome = item.tipo.trim().isEmpty ? 'Sem tipo' : item.tipo;
    final tipoLabel = item.valor == null
        ? tipoNome
        : '$tipoNome • ${_moeda.format(item.valor)}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  DetalhesAdvertenciaPage(advertenciaId: item.ocorrenciaId),
            ),
          );
        },
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _statusColor(item).withOpacity(0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(_statusIcon(item), color: _statusColor(item), size: 24),
        ),
        title: Text(
          item.moradorNome.isEmpty ? 'Morador' : item.moradorNome,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bloco ${((item.bloco ?? '').trim().isEmpty) ? '-' : item.bloco} • Ap ${item.apartamento.trim().isEmpty ? '-' : item.apartamento}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Colors.black.withOpacity(0.55),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Data: ${_dfData.format(item.criadoEm)}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Colors.black.withOpacity(0.55),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _tagStatus(_statusLabel(item), _statusColor(item)),
                  _tagTipo(tipoLabel),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                item.descricao.trim().isEmpty
                    ? 'Sem descrição'
                    : item.descricao,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  height: 1.25,
                  color: Colors.black.withOpacity(0.55),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      ),
    );
  }

  Widget _tagStatus(String texto, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cor.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cor.withOpacity(0.16)),
      ),
      child: Text(
        texto,
        style: TextStyle(fontSize: 12, color: cor, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _tagTipo(String texto) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.deepPurple.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.deepPurple.withOpacity(0.16)),
      ),
      child: Text(
        texto,
        style: const TextStyle(
          fontSize: 12,
          color: Colors.deepPurple,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_condUsuario == null || _role == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBarPadrao(
        titulo: 'Advertências',
        actions: [
          if (_role == 'sindico')
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (value) {
                if (value == 'recursos') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const GerenciarTiposAdvertenciaPage(),
                    ),
                  );
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem<String>(
                  value: 'recursos',
                  child: Row(
                    children: [
                      Icon(
                        Icons.gavel_rounded,
                        color: Colors.deepPurple,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Text('Criar / gerenciar recursos'),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<List<OcorrenciasModel>>(
          stream: OcorrenciaService.buscarOcorrenciasPorCond(_condUsuario!),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return AppAnimations.switcher(
                key: const ValueKey('loading_ocorrencias'),
                child: _loadingState(text: 'Carregando advertências...'),
              );
            }

            final ocorrencias = snapshot.data ?? [];

            final tiposBase =
                ocorrencias
                    .map((e) => e.tipo.trim())
                    .where((e) => e.isNotEmpty)
                    .toSet()
                    .toList()
                  ..sort();

            final opcoesTipos = ['Todos', ...tiposBase];

            return ValueListenableBuilder<String>(
              valueListenable: _buscaNotifier,
              builder: (_, filtro, __) {
                return ValueListenableBuilder<String>(
                  valueListenable: _statusNotifier,
                  builder: (_, statusSelecionado, __) {
                    return ValueListenableBuilder<String>(
                      valueListenable: _tipoNotifier,
                      builder: (_, tipoSelecionado, __) {
                        final filtrados = _filtrarAdvertencias(
                          lista: ocorrencias,
                          filtro: filtro,
                          statusSelecionado: statusSelecionado,
                          tipoSelecionado: tipoSelecionado,
                        );

                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                          child: Column(
                            children: [
                              _header(
                                total: filtrados.length,
                                opcoesTipos: opcoesTipos,
                                statusSelecionado: statusSelecionado,
                                tipoSelecionado: tipoSelecionado,
                                ocorrenciasParaExportar: filtrados,
                              ),
                              Expanded(
                                child: filtrados.isEmpty
                                    ? _emptyState()
                                    : AppAnimations.animatedList(
                                        padding: EdgeInsets.zero,
                                        itemCount: filtrados.length,
                                        beginOffset: const Offset(0, 0.06),
                                        itemBuilder: (context, idx) {
                                          return _cardOcorrencia(
                                            filtrados[idx],
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}
