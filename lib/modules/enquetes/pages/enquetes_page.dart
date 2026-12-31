import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/pdf_page.dart';
import 'package:projeto_condomin/modules/enquetes/models/enquete_model.dart';
import 'package:projeto_condomin/modules/enquetes/pages/criar_enquete_page.dart';
import 'package:projeto_condomin/modules/enquetes/pages/detalhes_enquete_morador.dart';
import 'package:projeto_condomin/modules/enquetes/pages/detalhes_enquete_sindico.dart';
import 'package:projeto_condomin/modules/enquetes/pages/editar_enquete_page.dart';
import 'package:projeto_condomin/modules/enquetes/services/enquete_excel_service.dart';
import 'package:projeto_condomin/modules/enquetes/services/enquete_pdf_service.dart';
import 'package:projeto_condomin/modules/enquetes/services/enquete_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:share_plus/share_plus.dart';

import '../../../services/users_service.dart';

class EnquetesPage extends StatefulWidget {
  const EnquetesPage({super.key});

  @override
  State<EnquetesPage> createState() => _EnquetesPageState();
}

class _EnquetesPageState extends State<EnquetesPage> {
  final TextEditingController _buscaCtrl = TextEditingController();

  final ValueNotifier<String> _buscaNotifier = ValueNotifier('');
  final ValueNotifier<String> _statusNotifier = ValueNotifier('Abertas');

  final EnquetePdfService _pdfService = EnquetePdfService();
  final EnqueteExcelService _excelService = EnqueteExcelService();
  final EnqueteService _enqueteService = EnqueteService();

  @override
  void dispose() {
    _buscaCtrl.dispose();
    _buscaNotifier.dispose();
    _statusNotifier.dispose();
    super.dispose();
  }

  Future<void> _fecharEnquete(EnqueteModel enquete) async {
    final ref = FirebaseFirestore.instance
        .collection('enquetes')
        .doc(enquete.id);

    await ref.set({
      'expiracao': Timestamp.fromDate(DateTime.now()),
    }, SetOptions(merge: true));
  }

  Future<void> _excluirEnquete(EnqueteModel enquete) async {
    final ref = FirebaseFirestore.instance
        .collection('enquetes')
        .doc(enquete.id);
    await ref.delete();
  }

  Future<void> _confirmarFechar(EnqueteModel enquete) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Fechar enquete?'),
        content: const Text(
          'Após fechar, os moradores não poderão mais votar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await _fecharEnquete(enquete);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enquete fechada.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao fechar: $e')));
    }
  }

  Future<void> _confirmarExcluir(EnqueteModel enquete) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir enquete?'),
        content: const Text('Essa ação não pode ser desfeita.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await _excluirEnquete(enquete);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enquete excluída.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao excluir: $e')));
    }
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  bool _isAberta(EnqueteModel e) {
    if (e.expiracao == null) return true;
    final agora = DateTime.now();

    final fimDoDia = DateTime(
      e.expiracao!.year,
      e.expiracao!.month,
      e.expiracao!.day,
      23,
      59,
      59,
    );

    return !agora.isAfter(fimDoDia);
  }

  int _totalVotosEnquete(EnqueteModel e) {
    return e.opcoes.fold<int>(0, (soma, op) => soma + op.votos);
  }

  List<EnqueteModel> _filtrar({
    required List<EnqueteModel> lista,
    required String busca,
    required String filtro,
  }) {
    final q = busca.trim().toLowerCase();

    var items = List<EnqueteModel>.from(lista);
    items.sort((a, b) => b.criadoEm.compareTo(a.criadoEm));

    items = items.where((e) {
      final aberta = _isAberta(e);

      final matchFiltro =
          filtro == 'Todas' ||
          (filtro == 'Abertas' && aberta) ||
          (filtro == 'Fechadas' && !aberta);

      final titulo = e.titulo.toLowerCase();
      final descricao = e.descricao.toLowerCase();

      final matchBusca =
          q.isEmpty || titulo.contains(q) || descricao.contains(q);

      return matchFiltro && matchBusca;
    }).toList();

    return items;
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

  Future<void> _abrirOpcoesPdf({
    required List<EnqueteModel> enquetes,
    required String nomeCondominio,
  }) async {
    try {
      final File arquivo = await _pdfService.gerarPdfEnquetes(
        enquetes: enquetes,
        nomeCondominio: nomeCondominio,
        tituloRelatorio: 'Relatório de Enquetes',
      );

      if (!mounted) return;

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo: 'Relatório de Enquetes',
        abrirVisualizadorPdf: true,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao gerar PDF: $e')));
    }
  }

  Future<void> _abrirOpcoesExcel({
    required List<EnqueteModel> enquetes,
    required String nomeCondominio,
  }) async {
    try {
      final File arquivo = await _excelService.gerarExcelEnquetes(
        enquetes: enquetes,
        nomeCondominio: nomeCondominio,
        tituloRelatorio: 'Relatório de Enquetes',
      );

      if (!mounted) return;

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo: 'Relatório de Enquetes - Excel',
        abrirVisualizadorPdf: false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao gerar Excel: $e')));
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

  Widget _statusDropdown(String filtroSelecionado) {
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
          value: filtroSelecionado,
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
            DropdownMenuItem(value: 'Abertas', child: Text('Abertas')),
            DropdownMenuItem(value: 'Fechadas', child: Text('Fechadas')),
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
              _buildDropdownSelected(label: 'Fechadas'),
            ];
          },
        ),
      ),
    );
  }

  Widget _header({
    required int total,
    required bool isSindico,
    required String filtroSelecionado,
    required List<EnqueteModel> enquetesFiltradas,
    required String nomeCondominio,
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
                  Icons.how_to_vote_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Enquetes',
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
              if (isSindico) ...[
                InkWell(
                  onTap: () => _abrirOpcoesPdf(
                    enquetes: enquetesFiltradas,
                    nomeCondominio: nomeCondominio,
                  ),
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
                  onTap: () => _abrirOpcoesExcel(
                    enquetes: enquetesFiltradas,
                    nomeCondominio: nomeCondominio,
                  ),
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
                const SizedBox(width: 8),
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CriarEnquetePage(),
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
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _buscaCtrl,
            decoration: InputDecoration(
              hintText: 'Buscar enquete por título ou descrição...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _buscaCtrl,
                builder: (_, value, __) {
                  if (value.text.trim().isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _buscaCtrl.clear();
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
            onChanged: (v) => _buscaNotifier.value = v,
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildFiltroComTitulo(
                  titulo: 'Status',
                  child: _statusDropdown(filtroSelecionado),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _estadoVazio(String busca) {
    final texto = busca.trim().isEmpty
        ? 'Nenhuma enquete encontrada.'
        : 'Nada encontrado para "${busca.trim()}".';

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
                Icons.how_to_vote_outlined,
                size: 34,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Nenhuma enquete por aqui',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              texto,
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: UserService.buscarUsuarioAtual(),
      builder: (context, snapshotUsuario) {
        if (!snapshotUsuario.hasData) {
          return Scaffold(
            appBar: AppBarPadrao(titleWidget: const Text('Enquetes')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        final usuario = snapshotUsuario.data!;
        final isSindico = usuario.role == 'sindico';

        return Scaffold(
          backgroundColor: const Color(0xFFF4F6FA),
          appBar: AppBarPadrao(titleWidget: const Text('Enquetes')),
          body: SafeArea(
            child: StreamBuilder<List<EnqueteModel>>(
              stream: _enqueteService.obterEnquetes(usuario.cond),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final lista = snapshot.data ?? [];

                return ValueListenableBuilder<String>(
                  valueListenable: _buscaNotifier,
                  builder: (_, busca, __) {
                    return ValueListenableBuilder<String>(
                      valueListenable: _statusNotifier,
                      builder: (_, filtroSelecionado, __) {
                        final enquetes = _filtrar(
                          lista: lista,
                          busca: busca,
                          filtro: filtroSelecionado,
                        );

                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                          child: Column(
                            children: [
                              _header(
                                total: enquetes.length,
                                isSindico: isSindico,
                                filtroSelecionado: filtroSelecionado,
                                enquetesFiltradas: enquetes,
                                nomeCondominio: usuario.cond,
                              ),
                              Expanded(
                                child: enquetes.isEmpty
                                    ? _estadoVazio(busca)
                                    : AppAnimations.animatedList(
                                        padding: EdgeInsets.zero,
                                        itemCount: enquetes.length,
                                        beginOffset: const Offset(0, 0.06),
                                        itemBuilder: (context, index) {
                                          final enquete = enquetes[index];
                                          final isAberta = _isAberta(enquete);

                                          return _EnqueteCard(
                                            enquete: enquete,
                                            isAberta: isAberta,
                                            totalVotos: _totalVotosEnquete(
                                              enquete,
                                            ),
                                            isSindico: isSindico,
                                            onTap: () {
                                              if (isSindico) {
                                                _push(
                                                  DetalhesEnqueteSindicoPage(
                                                    enquete: enquete,
                                                  ),
                                                );
                                              } else {
                                                _push(
                                                  DetalhesEnqueteMoradorPage(
                                                    enquete: enquete,
                                                  ),
                                                );
                                              }
                                            },
                                            onEditar: isSindico && isAberta
                                                ? () => _push(
                                                    EditarEnquetePage(
                                                      enqueteId: enquete.id,
                                                    ),
                                                  )
                                                : null,
                                            onFechar: isSindico && isAberta
                                                ? () =>
                                                      _confirmarFechar(enquete)
                                                : null,
                                            onExcluir: isSindico && !isAberta
                                                ? () =>
                                                      _confirmarExcluir(enquete)
                                                : null,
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
            ),
          ),
        );
      },
    );
  }
}

class _EnqueteCard extends StatelessWidget {
  final EnqueteModel enquete;
  final bool isAberta;
  final int totalVotos;
  final bool isSindico;
  final VoidCallback onTap;
  final VoidCallback? onEditar;
  final VoidCallback? onFechar;
  final VoidCallback? onExcluir;

  const _EnqueteCard({
    required this.enquete,
    required this.isAberta,
    required this.totalVotos,
    required this.isSindico,
    required this.onTap,
    this.onEditar,
    this.onFechar,
    this.onExcluir,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = isAberta ? Colors.green : Colors.red;

    return AppAnimations.fadeSlide(
      index: 0,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.black.withOpacity(0.05)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.deepPurple.withOpacity(0.12),
                        ),
                      ),
                      child: const Icon(
                        Icons.how_to_vote_rounded,
                        color: Colors.deepPurple,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        enquete.titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isAberta ? 'Aberta' : 'Fechada',
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    if (isSindico) ...[
                      const SizedBox(width: 2),
                      PopupMenuButton<String>(
                        icon: Icon(
                          Icons.more_vert,
                          color: Colors.black.withOpacity(0.55),
                        ),
                        onSelected: (v) {
                          if (v == 'editar') onEditar?.call();
                          if (v == 'fechar') onFechar?.call();
                          if (v == 'excluir') onExcluir?.call();
                        },
                        itemBuilder: (context) => [
                          if (onEditar != null)
                            const PopupMenuItem(
                              value: 'editar',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_outlined, size: 18),
                                  SizedBox(width: 10),
                                  Text('Editar enquete'),
                                ],
                              ),
                            ),
                          if (onFechar != null)
                            const PopupMenuItem(
                              value: 'fechar',
                              child: Row(
                                children: [
                                  Icon(Icons.lock_rounded, size: 18),
                                  SizedBox(width: 10),
                                  Text('Fechar enquete'),
                                ],
                              ),
                            ),
                          if (onExcluir != null)
                            const PopupMenuItem(
                              value: 'excluir',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: Colors.red,
                                  ),
                                  SizedBox(width: 10),
                                  Text('Excluir enquete'),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  enquete.descricao,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.black87, height: 1.3),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _MiniInfoChip(
                      icon: Icons.poll_outlined,
                      label: '${enquete.opcoes.length} opções',
                    ),
                    _MiniInfoChip(
                      icon: Icons.people_alt_outlined,
                      label: '$totalVotos votos',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Spacer(),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.black.withOpacity(0.35),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Ver detalhes',
                      style: TextStyle(
                        color: Colors.black.withOpacity(0.55),
                        fontWeight: FontWeight.w600,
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

class _MiniInfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MiniInfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.deepPurple.withOpacity(0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.deepPurple),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.deepPurple,
            ),
          ),
        ],
      ),
    );
  }
}
