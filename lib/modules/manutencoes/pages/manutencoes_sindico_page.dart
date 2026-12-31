import 'dart:io';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/pdf_page.dart';
import 'package:projeto_condomin/modules/manutencoes/models/manutencao_model.dart';
import 'package:projeto_condomin/modules/manutencoes/pages/criar_manutencao.dart';
import 'package:projeto_condomin/modules/manutencoes/pages/criar_manutencao_preventiva_page.dart';
import 'package:projeto_condomin/modules/manutencoes/services/manutencao_service.dart';
import 'package:projeto_condomin/modules/manutencoes/services/manutencoes_excel_service.dart';
import 'package:projeto_condomin/modules/manutencoes/services/manutencoes_pdf_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:share_plus/share_plus.dart';

import 'manutencao_detalhes_page.dart';

class ManutencoesSindicoPage extends StatefulWidget {
  final String initialStatus;
  final String initialTipo;

  const ManutencoesSindicoPage({
    super.key,
    this.initialStatus = 'Todas',
    this.initialTipo = 'Todas',
  });

  @override
  State<ManutencoesSindicoPage> createState() => _ManutencoesSindicoPageState();
}

class _ManutencoesSindicoPageState extends State<ManutencoesSindicoPage> {
  final TextEditingController _buscaController = TextEditingController();

  late final ValueNotifier<String> _buscaNotifier;
  late final ValueNotifier<String> _statusNotifier;
  late final ValueNotifier<String> _prioridadeNotifier;
  late final ValueNotifier<String> _tipoNotifier;

  final _pdfService = ManutencoesPdfService();
  final _excelService = ManutencoesExcelService();

  String? role;
  String? cond;
  bool carregandoUsuario = true;

  @override
  void initState() {
    super.initState();

    _buscaNotifier = ValueNotifier('');
    _statusNotifier = ValueNotifier(widget.initialStatus);
    _prioridadeNotifier = ValueNotifier('Todas');
    _tipoNotifier = ValueNotifier(widget.initialTipo);

    _carregarUsuario();
  }

  @override
  void dispose() {
    _buscaController.dispose();
    _buscaNotifier.dispose();
    _statusNotifier.dispose();
    _prioridadeNotifier.dispose();
    _tipoNotifier.dispose();
    super.dispose();
  }

  Future<void> _carregarUsuario() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;
      setState(() => carregandoUsuario = false);
      return;
    }

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!mounted) return;

    final roleStr = (doc.data()?['role'] ?? '').toString().trim();
    final condStr = (doc.data()?['cond'] ?? '').toString().trim();

    setState(() {
      role = roleStr;
      cond = (condStr.isEmpty || condStr.toLowerCase() == 'null')
          ? null
          : condStr;
      carregandoUsuario = false;
    });
  }

  List<ManutencaoModel> _filtrarManutencoes({
    required List<ManutencaoModel> lista,
    required String filtro,
    required String statusSelecionado,
    required String prioridadeSelecionada,
    required String tipoSelecionado,
  }) {
    return lista.where((e) {
      final titulo = e.titulo.toLowerCase();
      final descricao = e.descricao.toLowerCase();
      final local = e.local.toLowerCase();
      final status = e.status.toLowerCase();
      final prioridade = e.prioridade.toLowerCase();
      final tipo = (e.tipo ?? 'corretiva').toLowerCase();
      final responsavel = (e.responsavel ?? '').toLowerCase();
      final observacoes = (e.observacoes ?? '').toLowerCase();
      final filtroNormalizado = filtro.toLowerCase();

      final matchBusca =
          filtroNormalizado.isEmpty ||
          titulo.contains(filtroNormalizado) ||
          descricao.contains(filtroNormalizado) ||
          local.contains(filtroNormalizado) ||
          status.contains(filtroNormalizado) ||
          prioridade.contains(filtroNormalizado) ||
          tipo.contains(filtroNormalizado) ||
          responsavel.contains(filtroNormalizado) ||
          observacoes.contains(filtroNormalizado);

      final agora = DateTime.now();

      final isVencida =
          e.isPreventiva &&
          e.status != 'Concluída' &&
          e.proximoLembreteEm != null &&
          e.proximoLembreteEm!.isBefore(agora);

      final matchStatus =
          statusSelecionado == 'Todas' ||
          (statusSelecionado == 'Vencidas' && isVencida) ||
          (statusSelecionado != 'Vencidas' && e.status == statusSelecionado);

      final matchPrioridade =
          prioridadeSelecionada == 'Todas' ||
          e.prioridade == prioridadeSelecionada;

      final matchTipo =
          tipoSelecionado == 'Todas' || tipo == tipoSelecionado.toLowerCase();

      return matchBusca && matchStatus && matchPrioridade && matchTipo;
    }).toList();
  }

  List<ManutencaoModel> _filtrarManutencoesPorPeriodo(
    List<ManutencaoModel> lista,
    DateTime inicio,
    DateTime fim,
  ) {
    final inicioDia = DateTime(inicio.year, inicio.month, inicio.day);
    final fimDia = DateTime(fim.year, fim.month, fim.day, 23, 59, 59);

    return lista.where((m) {
      final criado = m.criadoEm;
      return !criado.isBefore(inicioDia) && !criado.isAfter(fimDia);
    }).toList();
  }

  String _labelPeriodo(DateTime inicio, DateTime fim) {
    String f(DateTime d) {
      final dd = d.day.toString().padLeft(2, '0');
      final mm = d.month.toString().padLeft(2, '0');
      final yyyy = d.year.toString();
      return '$dd/$mm/$yyyy';
    }

    return '${f(inicio)} até ${f(fim)}';
  }

  Future<(DateTime, DateTime)?> _selecionarPeriodoParaExportacao({
    String acao = 'Gerar',
  }) async {
    final agora = DateTime.now();

    DateTime inicioSelecionado = DateTime(agora.year, agora.month, 1);
    DateTime fimSelecionado = agora;

    return showDialog<(DateTime, DateTime)>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            String formatar(DateTime d) {
              final dd = d.day.toString().padLeft(2, '0');
              final mm = d.month.toString().padLeft(2, '0');
              final yyyy = d.year.toString();
              return '$dd/$mm/$yyyy';
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Text('Selecionar período'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      final data = await showDatePicker(
                        context: context,
                        initialDate: inicioSelecionado,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );

                      if (data != null) {
                        setStateDialog(() {
                          inicioSelecionado = DateTime(
                            data.year,
                            data.month,
                            data.day,
                          );
                          if (fimSelecionado.isBefore(inicioSelecionado)) {
                            fimSelecionado = inicioSelecionado;
                          }
                        });
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F7FB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.black.withOpacity(0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Data inicial: ${formatar(inicioSelecionado)}',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      final data = await showDatePicker(
                        context: context,
                        initialDate: fimSelecionado,
                        firstDate: inicioSelecionado,
                        lastDate: DateTime(2100),
                      );

                      if (data != null) {
                        setStateDialog(() {
                          fimSelecionado = DateTime(
                            data.year,
                            data.month,
                            data.day,
                          );
                        });
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F7FB),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.black.withOpacity(0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.event_available_rounded),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Data final: ${formatar(fimSelecionado)}',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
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
                    Navigator.pop(dialogContext, (
                      inicioSelecionado,
                      fimSelecionado,
                    ));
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

  Future<void> _exportarPdf({required String condominio}) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return const PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.6),
                ),
                SizedBox(width: 16),
                Expanded(child: Text('Gerando PDF, aguarde...')),
              ],
            ),
          ),
        );
      },
    );

    try {
      final listaBase = await ManutencaoService.buscarManutencoesUmaVez(
        condominio,
      );

      final filtrados = _filtrarManutencoes(
        lista: listaBase,
        filtro: _buscaNotifier.value,
        statusSelecionado: _statusNotifier.value,
        prioridadeSelecionada: _prioridadeNotifier.value,
        tipoSelecionado: _tipoNotifier.value,
      );

      if (filtrados.isEmpty) {
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nenhuma manutenção para exportar')),
        );
        return;
      }

      final arquivo = await _pdfService.gerarPdfManutencoes(
        manutencoes: filtrados,
        tituloRelatorio: 'Relatório de Manutenções',
        nomeCondominio: condominio,
        filtroStatus: _statusNotifier.value,
        filtroPrioridade: _prioridadeNotifier.value,
        filtroBusca: _buscaNotifier.value,
      );

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo: 'Relatório de Manutenções',
        abrirVisualizadorPdf: true,
      );
    } catch (e) {
      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao gerar PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _abrirModalExportarPdf({required String condominio}) async {
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (modalContext) {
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
                const Text(
                  'Exportar PDF',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 14),
                ListTile(
                  leading: const Icon(Icons.all_inbox_rounded),
                  title: const Text('Exportar todas'),
                  subtitle: const Text('Usa os filtros atuais'),
                  onTap: () async {
                    Navigator.pop(modalContext);
                    await _exportarPdf(condominio: condominio);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.date_range_rounded),
                  title: const Text('Selecionar período'),
                  subtitle: const Text('Filtrar por data de criação'),
                  onTap: () async {
                    Navigator.pop(modalContext);

                    final periodo = await _selecionarPeriodoParaExportacao(
                      acao: 'Gerar PDF',
                    );
                    if (periodo == null) return;

                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) {
                        return const PopScope(
                          canPop: false,
                          child: AlertDialog(
                            content: Row(
                              children: [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.6,
                                  ),
                                ),
                                SizedBox(width: 16),
                                Expanded(
                                  child: Text('Gerando PDF, aguarde...'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );

                    try {
                      final listaBase =
                          await ManutencaoService.buscarManutencoesUmaVez(
                            condominio,
                          );

                      final filtrados = _filtrarManutencoes(
                        lista: listaBase,
                        filtro: _buscaNotifier.value,
                        statusSelecionado: _statusNotifier.value,
                        prioridadeSelecionada: _prioridadeNotifier.value,
                        tipoSelecionado: _tipoNotifier.value,
                      );

                      final doPeriodo = _filtrarManutencoesPorPeriodo(
                        filtrados,
                        periodo.$1,
                        periodo.$2,
                      );

                      if (doPeriodo.isEmpty) {
                        if (!mounted) return;
                        Navigator.of(context, rootNavigator: true).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Nenhuma manutenção para exportar'),
                          ),
                        );
                        return;
                      }

                      final arquivo = await _pdfService.gerarPdfManutencoes(
                        manutencoes: doPeriodo,
                        tituloRelatorio: 'Relatório de Manutenções',
                        nomeCondominio: condominio,
                        filtroStatus: _statusNotifier.value,
                        filtroPrioridade: _prioridadeNotifier.value,
                        filtroBusca: _buscaNotifier.value,
                      );

                      if (!mounted) return;

                      Navigator.of(context, rootNavigator: true).pop();

                      await _mostrarAcoesArquivo(
                        arquivo: arquivo,
                        titulo:
                            'Manutenções - ${_labelPeriodo(periodo.$1, periodo.$2)}',
                        abrirVisualizadorPdf: true,
                      );
                    } catch (e) {
                      if (!mounted) return;

                      Navigator.of(context, rootNavigator: true).pop();

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Erro ao gerar PDF: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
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
      builder: (modalContext) {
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
                      Navigator.pop(modalContext);
                      Navigator.push(
                        context,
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
                    Navigator.pop(modalContext);

                    final result = await OpenFilex.open(arquivo.path);

                    if (result.type != ResultType.done) {
                      await Share.shareXFiles(
                        [XFile(arquivo.path)],
                        text: titulo,
                        subject: titulo,
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.share_rounded),
                  title: const Text('Compartilhar'),
                  onTap: () async {
                    Navigator.pop(modalContext);
                    await Share.shareXFiles(
                      [XFile(arquivo.path)],
                      text: titulo,
                      subject: titulo,
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _exportarExcel({required String condominio}) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return const PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.6),
                ),
                SizedBox(width: 16),
                Expanded(child: Text('Gerando Excel, aguarde...')),
              ],
            ),
          ),
        );
      },
    );

    try {
      final listaBase = await ManutencaoService.buscarManutencoesUmaVez(
        condominio,
      );

      final filtrados = _filtrarManutencoes(
        lista: listaBase,
        filtro: _buscaNotifier.value,
        statusSelecionado: _statusNotifier.value,
        prioridadeSelecionada: _prioridadeNotifier.value,
        tipoSelecionado: _tipoNotifier.value,
      );

      if (filtrados.isEmpty) {
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nenhuma manutenção para exportar')),
        );
        return;
      }

      final arquivo = await _excelService.gerarExcelManutencoes(
        manutencoes: filtrados,
        nomeCondominio: condominio,
      );

      if (!await arquivo.exists()) {
        throw Exception('Arquivo não encontrado após geração.');
      }

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo: 'Manutenções Excel',
        abrirVisualizadorPdf: false,
      );
    } catch (e) {
      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao gerar Excel: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _abrirModalExportarExcel({required String condominio}) async {
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (modalContext) {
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
                const Text(
                  'Exportar Excel',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 14),
                ListTile(
                  leading: const Icon(Icons.all_inbox_rounded),
                  title: const Text('Exportar todas'),
                  subtitle: const Text('Usa os filtros atuais'),
                  onTap: () async {
                    Navigator.pop(modalContext);
                    await _exportarExcel(condominio: condominio);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.date_range_rounded),
                  title: const Text('Selecionar período'),
                  subtitle: const Text('Filtrar por data de criação'),
                  onTap: () async {
                    Navigator.pop(modalContext);

                    final periodo = await _selecionarPeriodoParaExportacao(
                      acao: 'Gerar Excel',
                    );
                    if (periodo == null) return;

                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) {
                        return const PopScope(
                          canPop: false,
                          child: AlertDialog(
                            content: Row(
                              children: [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.6,
                                  ),
                                ),
                                SizedBox(width: 16),
                                Expanded(
                                  child: Text('Gerando Excel, aguarde...'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );

                    try {
                      final listaBase =
                          await ManutencaoService.buscarManutencoesUmaVez(
                            condominio,
                          );

                      final filtrados = _filtrarManutencoes(
                        lista: listaBase,
                        filtro: _buscaNotifier.value,
                        statusSelecionado: _statusNotifier.value,
                        prioridadeSelecionada: _prioridadeNotifier.value,
                        tipoSelecionado: _tipoNotifier.value,
                      );

                      final doPeriodo = _filtrarManutencoesPorPeriodo(
                        filtrados,
                        periodo.$1,
                        periodo.$2,
                      );

                      if (doPeriodo.isEmpty) {
                        if (!mounted) return;
                        Navigator.of(context, rootNavigator: true).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Nenhuma manutenção para exportar'),
                          ),
                        );
                        return;
                      }

                      final arquivo = await _excelService.gerarExcelManutencoes(
                        manutencoes: doPeriodo,
                        nomeCondominio: condominio,
                      );

                      if (!await arquivo.exists()) {
                        throw Exception('Arquivo não encontrado após geração.');
                      }

                      if (!mounted) return;

                      Navigator.of(context, rootNavigator: true).pop();

                      await _mostrarAcoesArquivo(
                        arquivo: arquivo,
                        titulo:
                            'Manutenções Excel - ${_labelPeriodo(periodo.$1, periodo.$2)}',
                        abrirVisualizadorPdf: false,
                      );
                    } catch (e) {
                      if (!mounted) return;

                      Navigator.of(context, rootNavigator: true).pop();

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Erro ao gerar Excel: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _abrirModalTipo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              const Text(
                'Criar manutenção',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.build, color: Colors.orange),
                title: const Text('Manutenção corretiva'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CriarManutencaoPage(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.schedule, color: Colors.blue),
                title: const Text('Manutenção preventiva'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CriarManutencaoPreventivaPage(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget _tipoDropdown(String tipoSelecionado) {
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
          items: const [
            DropdownMenuItem(value: 'Todas', child: Text('Todas')),
            DropdownMenuItem(value: 'corretiva', child: Text('Corretiva')),
            DropdownMenuItem(value: 'preventiva', child: Text('Preventiva')),
          ],
          onChanged: (value) {
            if (value != null) {
              _tipoNotifier.value = value;
            }
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Todas'),
              _buildDropdownSelected(label: 'Corretiva'),
              _buildDropdownSelected(label: 'Preventiva'),
            ];
          },
        ),
      ),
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
            DropdownMenuItem(value: 'Todas', child: Text('Todas')),
            DropdownMenuItem(value: 'Em andamento', child: Text('Andamento')),
            DropdownMenuItem(value: 'Concluída', child: Text('Concluída')),
            DropdownMenuItem(value: 'Vencidas', child: Text('Vencidas')),
          ],
          onChanged: (value) {
            if (value != null) {
              _statusNotifier.value = value;
            }
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Todas'),
              _buildDropdownSelected(label: 'Andamento'),
              _buildDropdownSelected(label: 'Concluída'),
              _buildDropdownSelected(label: 'Vencidas'),
            ];
          },
        ),
      ),
    );
  }

  Widget _prioridadeDropdown(String prioridadeSelecionada) {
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
          value: prioridadeSelecionada,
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
            DropdownMenuItem(value: 'Todas', child: Text('Todas')),
            DropdownMenuItem(value: 'Alta', child: Text('Alta')),
            DropdownMenuItem(value: 'Média', child: Text('Média')),
            DropdownMenuItem(value: 'Baixa', child: Text('Baixa')),
          ],
          onChanged: (value) {
            if (value != null) {
              _prioridadeNotifier.value = value;
            }
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Todas'),
              _buildDropdownSelected(label: 'Alta'),
              _buildDropdownSelected(label: 'Média'),
              _buildDropdownSelected(label: 'Baixa'),
            ];
          },
        ),
      ),
    );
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

  Widget _header({
    required BuildContext context,
    required int total,
    required bool isSindico,
    required String statusSelecionado,
    required String prioridadeSelecionada,
    required String? cond,
    required List<ManutencaoModel> manutencoesFiltradas,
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
                  Icons.handyman_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Manutenções',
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
              if (isSindico && cond != null) ...[
                InkWell(
                  onTap: () => _abrirModalExportarPdf(condominio: cond),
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
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _abrirModalExportarExcel(condominio: cond),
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
                InkWell(
                  onTap: () => _abrirModalTipo(context),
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
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _buscaController,
            decoration: InputDecoration(
              hintText: 'Buscar manutenção, local, descrição...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _buscaController,
                builder: (_, value, __) {
                  if (value.text.trim().isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _buscaController.clear();
                      _buscaNotifier.value = '';
                      FocusScope.of(context).unfocus();
                    },
                  );
                },
              ),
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
          ValueListenableBuilder<String>(
            valueListenable: _tipoNotifier,
            builder: (_, tipoSelecionado, __) {
              return Row(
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
                      titulo: 'Prioridade',
                      child: _prioridadeDropdown(prioridadeSelecionada),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildFiltroComTitulo(
                      titulo: 'Tipo',
                      child: _tipoDropdown(tipoSelecionado),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (carregandoUsuario) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isSindico = role == 'sindico';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBarPadrao(titleWidget: const Text('Manutenções')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: StreamBuilder<List<ManutencaoModel>>(
            stream: cond == null
                ? const Stream.empty()
                : ManutencaoService.buscarManutencoes(cond!),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Erro ao carregar manutenções:\n${snapshot.error}',
                    style: TextStyle(color: Colors.grey.shade700),
                    textAlign: TextAlign.center,
                  ),
                );
              }

              final listaBase = snapshot.data ?? [];

              return ValueListenableBuilder<String>(
                valueListenable: _buscaNotifier,
                builder: (_, filtro, __) {
                  return ValueListenableBuilder<String>(
                    valueListenable: _statusNotifier,
                    builder: (_, statusSelecionado, __) {
                      return ValueListenableBuilder<String>(
                        valueListenable: _prioridadeNotifier,
                        builder: (_, prioridadeSelecionada, __) {
                          return ValueListenableBuilder<String>(
                            valueListenable: _tipoNotifier,
                            builder: (_, tipoSelecionado, __) {
                              final filtrados = _filtrarManutencoes(
                                lista: listaBase,
                                filtro: filtro,
                                statusSelecionado: statusSelecionado,
                                prioridadeSelecionada: prioridadeSelecionada,
                                tipoSelecionado: tipoSelecionado,
                              );

                              return Column(
                                children: [
                                  _header(
                                    context: context,
                                    total: filtrados.length,
                                    isSindico: isSindico,
                                    statusSelecionado: statusSelecionado,
                                    prioridadeSelecionada:
                                        prioridadeSelecionada,
                                    cond: cond,
                                    manutencoesFiltradas: filtrados,
                                  ),
                                  Expanded(
                                    child: filtrados.isEmpty
                                        ? Center(
                                            child: Text(
                                              cond == null
                                                  ? 'Condomínio não encontrado no seu usuário.'
                                                  : 'Nenhuma manutenção encontrada',
                                              style: TextStyle(
                                                color: Colors.grey.shade700,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          )
                                        : AppAnimations.animatedList(
                                            padding: EdgeInsets.zero,
                                            itemCount: filtrados.length,
                                            itemBuilder: (_, i) {
                                              return AppAnimations.fadeSlide(
                                                index: i,
                                                beginOffset: const Offset(
                                                  0,
                                                  0.06,
                                                ),
                                                child: _ManutencaoCard(
                                                  manutencao: filtrados[i],
                                                  isSindico: isSindico,
                                                ),
                                              );
                                            },
                                          ),
                                  ),
                                ],
                              );
                            },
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
      ),
    );
  }
}

enum _ManutencaoAcao { editar, excluir }

class _ManutencaoCard extends StatelessWidget {
  final ManutencaoModel manutencao;
  final bool isSindico;

  const _ManutencaoCard({required this.manutencao, required this.isSindico});

  bool get podeEditarOuExcluir => isSindico;

  String _formatarData(DateTime? d) {
    if (d == null) return '—';
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();
    return '$dd/$mm/$yyyy';
  }

  Color get statusColor {
    switch (manutencao.status) {
      case 'Concluída':
        return Colors.green;
      case 'Em andamento':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  Color get prioridadeColor {
    switch (manutencao.prioridade) {
      case 'Alta':
        return Colors.red;
      case 'Média':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  Future<void> _abrirEdicao(BuildContext context) async {
    if (manutencao.isPreventiva) {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        builder: (_) => _EditarPreventivaSheet(manutencao: manutencao),
      );
    } else {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        builder: (_) => _EditarManutencaoSheet(manutencao: manutencao),
      );
    }
  }

  Widget _tag(String text, Color color) {
    return Container(
      constraints: const BoxConstraints(minWidth: 0),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      margin: const EdgeInsets.only(right: 6, bottom: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.16)),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ManutencaoDetalhesPage(
                  manutencaoId: manutencao.id,
                  isSindico: isSindico,
                ),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.black.withOpacity(0.06)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      manutencao.isPreventiva
                          ? Icons.schedule_rounded
                          : Icons.build,
                      size: 20,
                      color: manutencao.isPreventiva
                          ? Colors.blue
                          : Colors.deepPurple,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        manutencao.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (podeEditarOuExcluir)
                      PopupMenuButton<_ManutencaoAcao>(
                        icon: const Icon(Icons.more_vert),
                        onSelected: (acao) {
                          WidgetsBinding.instance.addPostFrameCallback((
                            _,
                          ) async {
                            if (!context.mounted) return;
                            if (acao == _ManutencaoAcao.editar) {
                              await _abrirEdicao(context);
                            } else {
                              await _confirmarExcluirManutencao(
                                context,
                                manutencao.id,
                              );
                            }
                          });
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: _ManutencaoAcao.editar,
                            child: Row(
                              children: [
                                Icon(Icons.edit_outlined),
                                SizedBox(width: 8),
                                Text('Editar'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: _ManutencaoAcao.excluir,
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline, color: Colors.red),
                                SizedBox(width: 8),
                                Text('Excluir'),
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      const Icon(Icons.chevron_right_rounded),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    SizedBox(
                      width: 24,
                      child: Icon(
                        Icons.place_outlined,
                        size: 20,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Local: ${manutencao.local}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.grey.shade800,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                if (manutencao.isPreventiva) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _tag('Preventiva', Colors.blue),
                      if (manutencao.recorrenciaDescricao != '—')
                        _tag(
                          manutencao.recorrenciaDescricao,
                          Colors.deepPurple,
                        ),
                      if (manutencao.proximoLembreteEm != null)
                        _tag(
                          'Próx: ${_formatarData(manutencao.proximoLembreteEm)}',
                          Colors.blueGrey,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: _tag(manutencao.status, statusColor)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _tag(
                        'Prioridade: ${manutencao.prioridade}',
                        prioridadeColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _confirmarExcluirManutencao(
  BuildContext context,
  String manutencaoId,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Excluir manutenção?'),
      content: const Text(
        'Tem certeza que deseja excluir esta manutenção? Essa ação não pode ser desfeita.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          child: const Text('Excluir'),
        ),
      ],
    ),
  );

  if (ok != true) return;

  try {
    await ManutencaoService.excluirManutencao(manutencaoId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Manutenção excluída.')));
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Erro ao excluir: $e')));
  }
}

class _EditarManutencaoSheet extends StatefulWidget {
  final ManutencaoModel manutencao;

  const _EditarManutencaoSheet({required this.manutencao});

  @override
  State<_EditarManutencaoSheet> createState() => _EditarManutencaoSheetState();
}

class _EditarManutencaoSheetState extends State<_EditarManutencaoSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _tituloCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _localCtrl;
  late final TextEditingController _responsavelCtrl;
  late final TextEditingController _obsCtrl;

  late String _prioridade;
  late String _status;
  DateTime? _dataExecucao;

  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final m = widget.manutencao;
    _dataExecucao = m.ultimaExecucaoEm;
    _tituloCtrl = TextEditingController(text: m.titulo);
    _descCtrl = TextEditingController(text: m.descricao);
    _localCtrl = TextEditingController(text: m.local);
    _responsavelCtrl = TextEditingController(text: m.responsavel ?? '');
    _obsCtrl = TextEditingController(text: m.observacoes ?? '');
    _prioridade = m.prioridade;
    _status = m.status;
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descCtrl.dispose();
    _localCtrl.dispose();
    _responsavelCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  InputDecoration _deco(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: const Color(0xFFF6F7FB),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.deepPurple, width: 1.4),
      ),
    );
  }

  Future<void> _salvar() async {
    if (_salvando) return;
    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) return;

    setState(() => _salvando = true);

    try {
      await ManutencaoService.atualizarManutencao(
        manutencaoId: widget.manutencao.id,
        titulo: _tituloCtrl.text.trim(),
        descricao: _descCtrl.text.trim(),
        local: _localCtrl.text.trim(),
        prioridade: _prioridade,
        status: _status,
        responsavel: _responsavelCtrl.text.trim(),
        observacoes: _obsCtrl.text.trim(),
        tipo: 'corretiva',
        ultimaExecucaoEm: _dataExecucao,
      );

      if (!mounted) return;
      Navigator.of(context).pop();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Manutenção atualizada!')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
    } finally {
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    final bottomSafe = mq.viewPadding.bottom;
    final bottomPad = math.max(keyboard, bottomSafe);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomPad),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Editar manutenção',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _salvando ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _tituloCtrl,
                textInputAction: TextInputAction.next,
                decoration: _deco('Título', Icons.title_rounded),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Informe o título' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: _deco('Descrição', Icons.description_outlined),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe a descrição'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _localCtrl,
                textInputAction: TextInputAction.next,
                decoration: _deco('Local', Icons.place_outlined),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Informe o local' : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _prioridade,
                decoration: _deco('Prioridade', Icons.priority_high_rounded),
                items: const ['Baixa', 'Média', 'Alta']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: _salvando
                    ? null
                    : (v) {
                        if (v != null) {
                          setState(() => _prioridade = v);
                        }
                      },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: _deco('Status', Icons.autorenew_rounded),
                items: const ['Em andamento', 'Concluída']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: _salvando
                    ? null
                    : (v) {
                        if (v != null) {
                          setState(() => _status = v);
                        }
                      },
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final data = await showDatePicker(
                    context: context,
                    initialDate: _dataExecucao ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );

                  if (data != null) {
                    setState(() {
                      _dataExecucao = DateTime(data.year, data.month, data.day);
                    });
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F7FB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.black.withOpacity(0.08)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined),
                      const SizedBox(width: 10),
                      Text(
                        _dataExecucao == null
                            ? 'Selecionar data de execução'
                            : 'Executado em: ${_formatarData(_dataExecucao!)}',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _responsavelCtrl,
                textInputAction: TextInputAction.next,
                decoration: _deco('Responsável', Icons.person_outline_rounded),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _obsCtrl,
                maxLines: 3,
                decoration: _deco('Observações', Icons.notes_rounded),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _salvando ? null : _salvar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _salvando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Salvar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatarData(DateTime d) {
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  final yyyy = d.year.toString();
  return '$dd/$mm/$yyyy';
}

class _EditarPreventivaSheet extends StatefulWidget {
  final ManutencaoModel manutencao;

  const _EditarPreventivaSheet({required this.manutencao});

  @override
  State<_EditarPreventivaSheet> createState() => _EditarPreventivaSheetState();
}

class _EditarPreventivaSheetState extends State<_EditarPreventivaSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _tituloCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _localCtrl;
  late final TextEditingController _responsavelCtrl;
  late final TextEditingController _obsCtrl;
  late final TextEditingController _recorrenciaValorCtrl;

  late String _prioridade;
  late String _status;
  late String _recorrenciaUnidade;
  late bool _lembreteAtivo;
  late DateTime _dataBase;
  DateTime? _dataExecucao;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    final m = widget.manutencao;
    _dataExecucao = m.ultimaExecucaoEm;
    _tituloCtrl = TextEditingController(text: m.titulo);
    _descCtrl = TextEditingController(text: m.descricao);
    _localCtrl = TextEditingController(text: m.local);
    _responsavelCtrl = TextEditingController(text: m.responsavel ?? '');
    _obsCtrl = TextEditingController(text: m.observacoes ?? '');
    _recorrenciaValorCtrl = TextEditingController(
      text: (m.recorrenciaValor ?? 1).toString(),
    );
    _prioridade = m.prioridade;
    _status = m.status;
    _recorrenciaUnidade = (m.recorrenciaUnidade ?? 'meses').isEmpty
        ? 'meses'
        : m.recorrenciaUnidade!;
    _lembreteAtivo = m.lembreteAtivo;
    _dataBase = m.dataBasePreventiva ?? DateTime.now();
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descCtrl.dispose();
    _localCtrl.dispose();
    _responsavelCtrl.dispose();
    _obsCtrl.dispose();
    _recorrenciaValorCtrl.dispose();
    super.dispose();
  }

  InputDecoration _deco(String label, IconData icon, {bool enabled = true}) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      enabled: enabled,
      filled: true,
      fillColor: enabled ? const Color(0xFFF6F7FB) : const Color(0xFFEDEEF3),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.06)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.deepPurple, width: 1.4),
      ),
    );
  }

  String _formatarDataLocal(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();
    return '$dd/$mm/$yyyy';
  }

  Future<void> _selecionarDataBase() async {
    if (!_lembreteAtivo) return;

    final data = await showDatePicker(
      context: context,
      initialDate: _dataBase,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime(DateTime.now().year + 10),
    );

    if (data != null) {
      setState(() {
        _dataBase = DateTime(data.year, data.month, data.day);
      });
    }
  }

  DateTime _calcularProximoLembrete({
    required DateTime base,
    required int valor,
    required String unidade,
  }) {
    switch (unidade) {
      case 'dias':
        return base.add(Duration(days: valor));
      case 'semanas':
        return base.add(Duration(days: valor * 7));
      case 'meses':
        return DateTime(base.year, base.month + valor, base.day);
      case 'trimestres':
        return DateTime(base.year, base.month + (valor * 3), base.day);
      case 'anos':
        return DateTime(base.year + valor, base.month, base.day);
      default:
        return base;
    }
  }

  Future<void> _salvar() async {
    if (_status == 'Concluída') {
      _lembreteAtivo = false;
    }
    if (_salvando) return;
    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) return;

    setState(() => _salvando = true);

    try {
      final recorrenciaValor =
          int.tryParse(_recorrenciaValorCtrl.text.trim()) ?? 1;

      final proximoLembrete = _lembreteAtivo
          ? _calcularProximoLembrete(
              base: _dataBase,
              valor: recorrenciaValor,
              unidade: _recorrenciaUnidade,
            )
          : widget.manutencao.proximoLembreteEm;

      await ManutencaoService.atualizarManutencao(
        manutencaoId: widget.manutencao.id,
        titulo: _tituloCtrl.text.trim(),
        descricao: _descCtrl.text.trim(),
        local: _localCtrl.text.trim(),
        prioridade: _prioridade,
        status: _status,
        responsavel: _responsavelCtrl.text.trim(),
        observacoes: _obsCtrl.text.trim(),
        tipo: 'preventiva',
        lembreteAtivo: _lembreteAtivo,
        recorrenciaValor: recorrenciaValor,
        recorrenciaUnidade: _recorrenciaUnidade,
        dataBasePreventiva: _dataBase,
        proximoLembreteEm: proximoLembrete,
        ultimaExecucaoEm: _dataExecucao,
      );

      if (!mounted) return;
      Navigator.of(context).pop();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Preventiva atualizada!')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
    } finally {
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final keyboard = mq.viewInsets.bottom;
    final bottomSafe = mq.viewPadding.bottom;
    final bottomPad = math.max(keyboard, bottomSafe);
    final recorrenciaOpacity = _lembreteAtivo ? 1.0 : 0.45;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomPad),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Editar preventiva',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _salvando ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _tituloCtrl,
                decoration: _deco('Título', Icons.title_rounded),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Informe o título' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: _deco('Descrição', Icons.description_outlined),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Informe a descrição'
                    : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _localCtrl,
                decoration: _deco('Local', Icons.place_outlined),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Informe o local' : null,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _prioridade,
                decoration: _deco('Prioridade', Icons.priority_high_rounded),
                items: const ['Baixa', 'Média', 'Alta']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: _salvando
                    ? null
                    : (v) {
                        if (v != null) {
                          setState(() => _prioridade = v);
                        }
                      },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: _deco('Status', Icons.autorenew_rounded),
                items: const ['Em andamento', 'Concluída']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: _salvando
                    ? null
                    : (v) {
                        if (v != null) {
                          setState(() => _status = v);
                        }
                      },
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () async {
                  final data = await showDatePicker(
                    context: context,
                    initialDate: _dataExecucao ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );

                  if (data != null) {
                    setState(() {
                      _dataExecucao = DateTime(data.year, data.month, data.day);
                    });
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F7FB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.black.withOpacity(0.08)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined),
                      const SizedBox(width: 10),
                      Text(
                        _dataExecucao == null
                            ? 'Selecionar data de execução'
                            : 'Executado em: ${_formatarDataLocal(_dataExecucao!)}',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _responsavelCtrl,
                decoration: _deco('Responsável', Icons.person_outline_rounded),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _obsCtrl,
                maxLines: 3,
                decoration: _deco('Observações', Icons.notes_rounded),
              ),
              if (_status != 'Concluída') ...[
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _lembreteAtivo,
                  title: const Text('Ativar lembrete recorrente'),
                  subtitle: const Text('Manter recorrência automática'),
                  onChanged: _salvando
                      ? null
                      : (v) {
                          setState(() => _lembreteAtivo = v);
                        },
                ),
                const SizedBox(height: 8),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: recorrenciaOpacity,
                  child: IgnorePointer(
                    ignoring: !_lembreteAtivo,
                    child: Column(
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: _selecionarDataBase,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: _lembreteAtivo
                                  ? const Color(0xFFF6F7FB)
                                  : const Color(0xFFEDEEF3),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.black.withOpacity(0.08),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today_outlined),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Data base: ${_formatarDataLocal(_dataBase)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _recorrenciaValorCtrl,
                          keyboardType: TextInputType.number,
                          enabled: _lembreteAtivo,
                          decoration: _deco(
                            'Repetir a cada',
                            Icons.repeat_rounded,
                            enabled: _lembreteAtivo,
                          ),
                          validator: (v) {
                            if (!_lembreteAtivo) return null;
                            final n = int.tryParse((v ?? '').trim());
                            if (n == null || n <= 0) return 'Valor inválido';
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _recorrenciaUnidade,
                          isExpanded: true,
                          decoration: _deco(
                            'Unidade',
                            Icons.timelapse_rounded,
                            enabled: _lembreteAtivo,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'dias',
                              child: Text('Dias'),
                            ),
                            DropdownMenuItem(
                              value: 'semanas',
                              child: Text('Semanas'),
                            ),
                            DropdownMenuItem(
                              value: 'meses',
                              child: Text('Meses'),
                            ),
                            DropdownMenuItem(
                              value: 'trimestres',
                              child: Text('Trimestres'),
                            ),
                            DropdownMenuItem(
                              value: 'anos',
                              child: Text('Anos'),
                            ),
                          ],
                          onChanged: !_lembreteAtivo
                              ? null
                              : (v) {
                                  if (v != null) {
                                    setState(() => _recorrenciaUnidade = v);
                                  }
                                },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _salvando ? null : _salvar,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _salvando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Salvar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
