import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:projeto_condomin/models/users_model.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/pdf_page.dart';
import 'package:projeto_condomin/modules/visitantes/models/visitante_model.dart';
import 'package:projeto_condomin/modules/visitantes/pages/criar/criar_visitante_page.dart';
import 'package:projeto_condomin/modules/visitantes/pages/detalhes_visitante_page.dart';
import 'package:projeto_condomin/modules/visitantes/pages/validador/validador_visitante_page.dart';
import 'package:projeto_condomin/modules/visitantes/services/visitante_excel_service.dart';
import 'package:projeto_condomin/modules/visitantes/services/visitante_pdf_services.dart';
import 'package:projeto_condomin/modules/visitantes/services/visitante_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:share_plus/share_plus.dart';

class VisitantesSindicoPage extends StatefulWidget {
  final UsersModel usuarioLogado;
  final UsersModel? moradorSelecionado;

  const VisitantesSindicoPage({
    super.key,
    required this.usuarioLogado,
    this.moradorSelecionado,
  });

  @override
  State<VisitantesSindicoPage> createState() => _VisitantesSindicoPageState();
}

class _VisitantesSindicoPageState extends State<VisitantesSindicoPage> {
  final _service = VisitantesService();
  final _pdfService = VisitantePdfService();
  final _excelService = VisitanteExcelService();

  final _df = DateFormat('dd/MM');
  final _dfHora = DateFormat('HH:mm');
  final _dfMesAno = DateFormat('MMMM/yyyy', 'pt_BR');

  final TextEditingController _buscaController = TextEditingController();

  final ValueNotifier<String> _buscaNotifier = ValueNotifier('');
  final ValueNotifier<String> _tipoNotifier = ValueNotifier('Todos');
  final ValueNotifier<String> _statusNotifier = ValueNotifier('Ativos');

  @override
  void dispose() {
    _buscaController.dispose();
    _buscaNotifier.dispose();
    _tipoNotifier.dispose();
    _statusNotifier.dispose();
    super.dispose();
  }

  String _roleLabel(String? role) {
    final r = (role ?? '').trim().toLowerCase();
    switch (r) {
      case 'sindico':
        return 'Síndico';
      case 'porteiro':
        return 'Porteiro';
      case 'morador':
        return 'Morador';
      default:
        return (role ?? '').trim().isEmpty ? '—' : role!.trim();
    }
  }

  String _criadoPorText(VisitanteModel v) {
    final role = (v.criadoPorRole ?? '').trim().toLowerCase();
    final nome = (v.criadoPorNome ?? '').trim();

    if (role == 'sindico' || role == 'porteiro') {
      return _roleLabel(role);
    }

    if (role == 'morador') {
      return nome.isEmpty ? 'Morador' : nome;
    }

    return _roleLabel(role);
  }

  bool get _podeCancelar {
    final role = widget.usuarioLogado.role.trim().toLowerCase();
    return role == 'sindico' || role == 'porteiro';
  }

  bool get _podeExportar {
    final role = widget.usuarioLogado.role.trim().toLowerCase();
    return role == 'sindico';
  }

  bool _podeCancelarEsteConvite(VisitanteModel v) {
    final meuRole = widget.usuarioLogado.role.trim().toLowerCase();
    final status = v.status.trim().toLowerCase();

    if (status != 'ativo') return false;

    if (meuRole == 'sindico') return true;
    if (meuRole == 'porteiro') {
      final criadoRole = (v.criadoPorRole ?? '').trim().toLowerCase();
      final criadoPorId = (v.criadoPorId ?? '').trim();
      final meuId = widget.usuarioLogado.id.trim();

      return criadoRole == 'porteiro' &&
          criadoPorId.isNotEmpty &&
          criadoPorId == meuId;
    }

    return false;
  }

  String? _tipoFirestore(String filtroTipo) {
    switch (filtroTipo) {
      case 'Visitantes':
        return 'visitante';
      case 'Prestadores':
        return 'prestador';
      default:
        return null;
    }
  }

  String? _statusFirestore(String filtroStatus) {
    switch (filtroStatus) {
      case 'Ativos':
        return 'ativo';
      case 'Usados':
        return 'usado';
      case 'Expirados':
        return 'expirado';
      case 'Cancelados':
        return 'cancelado';
      default:
        return null;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'ativo':
        return Colors.blue;
      case 'usado':
        return Colors.green;
      case 'cancelado':
        return Colors.red;
      case 'expirado':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'ativo':
        return 'Ativo';
      case 'usado':
        return 'Usado';
      case 'cancelado':
        return 'Cancelado';
      case 'expirado':
        return 'Expirado';
      default:
        return status;
    }
  }

  String _labelMesAno(DateTime data) {
    final texto = _dfMesAno.format(DateTime(data.year, data.month));
    return texto.isNotEmpty
        ? '${texto[0].toUpperCase()}${texto.substring(1)}'
        : '';
  }

  String _norm(String s) {
    final v = s.trim().toLowerCase();
    const map = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'í': 'i',
      'ì': 'i',
      'î': 'i',
      'ó': 'o',
      'ò': 'o',
      'ô': 'o',
      'õ': 'o',
      'ú': 'u',
      'ù': 'u',
      'û': 'u',
      'ç': 'c',
    };
    final sb = StringBuffer();
    for (final ch in v.split('')) {
      sb.write(map[ch] ?? ch);
    }
    return sb.toString();
  }

  bool _matchBusca(VisitanteModel v, String termo) {
    final t = _norm(termo);
    if (t.isEmpty) return true;

    final nome = _norm(v.nome);
    final cpf = _norm(v.cpf ?? '');
    final placa = _norm(v.placa);
    final codigo = _norm(v.codigo);
    final morador = _norm(v.moradorNome);
    final ap = _norm(v.apartamento ?? '');
    final bloco = _norm(v.bloco ?? '');

    return nome.contains(t) ||
        cpf.contains(t) ||
        placa.contains(t) ||
        codigo.contains(t) ||
        morador.contains(t) ||
        ap.contains(t) ||
        bloco.contains(t);
  }

  Future<String?> _buscarBlocoExibicao(VisitanteModel v) async {
    final blocoDoConvite = (v.bloco ?? '').trim();
    if (blocoDoConvite.isNotEmpty) return blocoDoConvite;

    final moradorId = v.moradorId.trim();
    if (moradorId.isEmpty) return null;

    final snap = await FirebaseFirestore.instance
        .collection('users')
        .doc(moradorId)
        .get();

    if (!snap.exists) return null;

    final data = snap.data() ?? {};
    final bloco = (data['bloco'] ?? '').toString().trim();
    return bloco.isEmpty ? null : bloco;
  }

  List<VisitanteModel> _filtrarVisitantes({
    required List<VisitanteModel> lista,
    required String filtro,
    required String tipoSelecionado,
    required String statusSelecionado,
  }) {
    return lista.where((v) {
      final matchBusca = _matchBusca(v, filtro);

      final tipoAtual = v.tipo.trim().toLowerCase();
      final matchTipo =
          tipoSelecionado == 'Todos' ||
          (tipoSelecionado == 'Visitantes' && tipoAtual == 'visitante') ||
          (tipoSelecionado == 'Prestadores' && tipoAtual == 'prestador');

      final statusAtual = v.status.trim().toLowerCase();
      final matchStatus =
          statusSelecionado == 'Todos' ||
          (statusSelecionado == 'Ativos' && statusAtual == 'ativo') ||
          (statusSelecionado == 'Usados' && statusAtual == 'usado') ||
          (statusSelecionado == 'Expirados' && statusAtual == 'expirado') ||
          (statusSelecionado == 'Cancelados' && statusAtual == 'cancelado');

      return matchBusca && matchTipo && matchStatus;
    }).toList();
  }

  List<VisitanteModel> _filtrarVisitantesDoMes(
    List<VisitanteModel> visitantes,
    DateTime mes,
  ) {
    final inicio = DateTime(mes.year, mes.month, 1);
    final fim = DateTime(mes.year, mes.month + 1, 1);

    return visitantes.where((v) {
      final data = v.validoDe;
      return !data.isBefore(inicio) && data.isBefore(fim);
    }).toList()..sort((a, b) => a.validoDe.compareTo(b.validoDe));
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

  Future<void> _exportarPdf(List<VisitanteModel> visitantes) async {
    if (!_podeExportar) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Apenas o síndico pode exportar visitantes'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final mes = await _selecionarMesParaExportacao(acao: 'Gerar PDF');
    if (mes == null) return;

    final visitantesDoMes = _filtrarVisitantesDoMes(visitantes, mes);

    if (visitantesDoMes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não há visitantes em ${_labelMesAno(mes)} para exportar.',
          ),
        ),
      );
      return;
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gerando PDF de ${_labelMesAno(mes)}...'),
          duration: const Duration(seconds: 1),
        ),
      );

      final arquivo = await _pdfService.gerarPdfVisitantes(
        visitantes: visitantesDoMes,
        nomeCondominio: widget.usuarioLogado.cond,
        tituloRelatorio: 'Relatório de Visitantes',
        mesReferencia: mes,
      );

      if (!await arquivo.exists()) {
        throw Exception('Arquivo PDF não encontrado após geração.');
      }

      if (!mounted) return;

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo: 'Visitantes PDF - ${_labelMesAno(mes)}',
        abrirVisualizadorPdf: true,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao exportar PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _exportarExcel(List<VisitanteModel> visitantes) async {
    if (!_podeExportar) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Apenas o síndico pode exportar visitantes'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final mes = await _selecionarMesParaExportacao(acao: 'Gerar Excel');
    if (mes == null) return;

    final visitantesDoMes = _filtrarVisitantesDoMes(visitantes, mes);

    if (visitantesDoMes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não há visitantes em ${_labelMesAno(mes)} para exportar.',
          ),
        ),
      );
      return;
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gerando Excel de ${_labelMesAno(mes)}...'),
          duration: const Duration(seconds: 1),
        ),
      );

      final arquivo = await _excelService.gerarExcelVisitantes(
        visitantes: visitantesDoMes,
        nomeCondominio: widget.usuarioLogado.cond,
        tituloRelatorio: 'Relatório de Visitantes',
        mesReferencia: mes,
      );

      if (!await arquivo.exists()) {
        throw Exception('Arquivo Excel não encontrado após geração.');
      }

      if (!mounted) return;

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo: 'Visitantes Excel - ${_labelMesAno(mes)}',
        abrirVisualizadorPdf: false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao exportar Excel: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _confirmarCancelar(VisitanteModel v) async {
    if (!_podeCancelar) return;
    if (v.status.trim().toLowerCase() != 'ativo') return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Cancelar visitante'),
          ],
        ),
        content: Text(
          'Tem certeza que deseja cancelar o convite de "${v.nome}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancelar convite'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await _service.cancelarVisitante(
        cond: widget.usuarioLogado.cond,
        visitanteId: v.id,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao cancelar: $e')));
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
            DropdownMenuItem(value: 'Todos', child: Text('Todos')),
            DropdownMenuItem(value: 'Visitantes', child: Text('Visitantes')),
            DropdownMenuItem(value: 'Prestadores', child: Text('Prestadores')),
          ],
          onChanged: (value) {
            if (value != null) _tipoNotifier.value = value;
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Todos'),
              _buildDropdownSelected(label: 'Visitantes'),
              _buildDropdownSelected(label: 'Prestadores'),
            ];
          },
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
            DropdownMenuItem(value: 'Todos', child: Text('Todos')),
            DropdownMenuItem(value: 'Ativos', child: Text('Ativos')),
            DropdownMenuItem(value: 'Usados', child: Text('Usados')),
            DropdownMenuItem(value: 'Expirados', child: Text('Expirados')),
            DropdownMenuItem(value: 'Cancelados', child: Text('Cancelados')),
          ],
          onChanged: (value) {
            if (value != null) _statusNotifier.value = value;
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Todos'),
              _buildDropdownSelected(label: 'Ativos'),
              _buildDropdownSelected(label: 'Usados'),
              _buildDropdownSelected(label: 'Expirados'),
              _buildDropdownSelected(label: 'Cancelados'),
            ];
          },
        ),
      ),
    );
  }

  Widget _header({
    required int total,
    required String tipoSelecionado,
    required String statusSelecionado,
    required List<VisitanteModel> visitantesParaExportar,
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
                  Icons.badge_outlined,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Visitantes',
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
                  if (_podeExportar)
                    InkWell(
                      onTap: () => _exportarPdf(visitantesParaExportar),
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
                  if (_podeExportar) const SizedBox(width: 8),
                  if (_podeExportar)
                    InkWell(
                      onTap: () => _exportarExcel(visitantesParaExportar),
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
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CriarVisitantePage(
                            cond: widget.usuarioLogado.cond,
                            usuarioLogado: widget.usuarioLogado,
                          ),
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
              hintText: 'Buscar visitante, CPF, placa, código...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _buscaController.text.trim().isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _buscaController.clear();
                        _buscaNotifier.value = '';
                        setState(() {});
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
            onChanged: (v) {
              _buscaNotifier.value = v;
              setState(() {});
            },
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
                  child: _tipoDropdown(tipoSelecionado),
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
              'Nenhum visitante encontrado',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'Ajuste os filtros ou toque no botão + para criar um visitante.',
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

  Widget _cardVisitante(VisitanteModel v) {
    final cor = _statusColor(v.status.trim().toLowerCase());
    final pillText = _statusLabel(v.status.trim().toLowerCase());

    final validade =
        '${_df.format(v.validoDe)} • até • ${_df.format(v.validoAte)}';
    final validadeHora =
        '${_dfHora.format(v.validoDe)} • até • ${_dfHora.format(v.validoAte)}';

    final tipo = v.tipo.trim().toLowerCase() == 'prestador'
        ? 'Prestador'
        : 'Visitante';

    final podeMostrarCancelar = _podeCancelarEsteConvite(v);

    return FutureBuilder<String?>(
      future: _buscarBlocoExibicao(v),
      builder: (context, snapshot) {
        final bloco = (snapshot.data ?? '').trim();
        final apartamento = (v.apartamento ?? '').trim();

        final local = [
          if (bloco.isNotEmpty) 'Bloco $bloco',
          if (apartamento.isNotEmpty) 'Ap $apartamento',
        ].join(' • ');

        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DetalhesVisitantePage(
                    visitante: v,
                    usuarioLogado: widget.usuarioLogado,
                  ),
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.black.withOpacity(0.06)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 14,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.badge_outlined,
                        color: Color(0xFF6A5AE0),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          v.nome,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (podeMostrarCancelar) ...[
                        _btnCancelar(onPressed: () => _confirmarCancelar(v)),
                        const SizedBox(width: 8),
                      ],
                      _pill(text: pillText, color: cor),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '$tipo • Código: ${v.codigo}',
                    style: TextStyle(
                      color: Colors.grey[800],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (local.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      local,
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    'Criado por: ${_criadoPorText(v)}',
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Data: $validade',
                    style: TextStyle(
                      color: Colors.deepPurple[700],
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (v.tipo.trim().toLowerCase() == 'prestador') ...[
                    const SizedBox(height: 6),
                    Text(
                      'Horário: $validadeHora',
                      style: TextStyle(
                        color: Colors.deepPurple[700],
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _pill({required String text, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _btnCancelar({required VoidCallback onPressed}) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.10),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.red.withOpacity(0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.close_rounded, size: 18, color: Colors.red[700]),
            const SizedBox(width: 6),
            Text(
              'Cancelar',
              style: TextStyle(
                color: Colors.red[700],
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.usuarioLogado;
    final morador = widget.moradorSelecionado;

    final titulo = morador == null
        ? 'Visitantes'
        : 'Visitantes • ${morador.nome}';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBarPadrao(
        titleWidget: Text(titulo),
        actions: [
          IconButton(
            tooltip: 'Validar código',
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: () async {
              final atualizou = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ValidadorVisitantePage(
                    usuarioLogado: user,
                    cond: user.cond,
                  ),
                ),
              );
              if (atualizou == true) setState(() {});
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ValueListenableBuilder<String>(
          valueListenable: _buscaNotifier,
          builder: (_, filtroBusca, __) {
            return ValueListenableBuilder<String>(
              valueListenable: _tipoNotifier,
              builder: (_, filtroTipo, __) {
                return ValueListenableBuilder<String>(
                  valueListenable: _statusNotifier,
                  builder: (_, filtroStatus, __) {
                    final tipo = _tipoFirestore(filtroTipo);
                    final status = _statusFirestore(filtroStatus);

                    final Stream<List<VisitanteModel>> stream =
                        (morador == null)
                        ? _service.listarPorCond(
                            cond: user.cond,
                            status: status,
                            tipo: tipo,
                          )
                        : _service.listarDoMorador(
                            cond: morador.cond,
                            moradorId: morador.id,
                            status: status,
                            tipo: tipo,
                          );

                    return StreamBuilder<List<VisitanteModel>>(
                      stream: stream,
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return AppAnimations.switcher(
                            key: const ValueKey('loading_visitantes'),
                            child: _loadingState(
                              text: 'Carregando visitantes...',
                            ),
                          );
                        }

                        final listaOriginal = snapshot.data ?? [];
                        final filtrados = _filtrarVisitantes(
                          lista: listaOriginal,
                          filtro: filtroBusca,
                          tipoSelecionado: filtroTipo,
                          statusSelecionado: filtroStatus,
                        )..sort((a, b) => b.validoDe.compareTo(a.validoDe));

                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                          child: Column(
                            children: [
                              _header(
                                total: filtrados.length,
                                tipoSelecionado: filtroTipo,
                                statusSelecionado: filtroStatus,
                                visitantesParaExportar: filtrados,
                              ),
                              Expanded(
                                child: filtrados.isEmpty
                                    ? _emptyState()
                                    : AppAnimations.animatedList(
                                        padding: EdgeInsets.zero,
                                        itemCount: filtrados.length,
                                        beginOffset: const Offset(0, 0.06),
                                        itemBuilder: (context, idx) {
                                          return _cardVisitante(filtrados[idx]);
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
