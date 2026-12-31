import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/pdf_page.dart';
import 'package:projeto_condomin/modules/reservas/models/recurso_model.dart';
import 'package:projeto_condomin/modules/reservas/models/reserva_model.dart';
import 'package:projeto_condomin/modules/reservas/pages/criarReservas/criar_reservas_page.dart';
import 'package:projeto_condomin/modules/reservas/pages/recursos/recursos_page.dart';
import 'package:projeto_condomin/modules/reservas/services/recurso_service.dart';
import 'package:projeto_condomin/modules/reservas/services/reserva_excel_service.dart';
import 'package:projeto_condomin/modules/reservas/services/reserva_pdf_service.dart';
import 'package:projeto_condomin/modules/reservas/services/reserva_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:share_plus/share_plus.dart';

class ReservasPage extends StatefulWidget {
  const ReservasPage({super.key});

  @override
  State<ReservasPage> createState() => _ReservasPageState();
}

class _ReservasPageState extends State<ReservasPage> {
  final _pdfService = ReservaPdfService();
  final _excelService = ReservaExcelService();
  final _reservaService = ReservaService();
  final _recursoService = RecursoService();

  final TextEditingController _buscaController = TextEditingController();

  final ValueNotifier<String> _buscaNotifier = ValueNotifier('');
  final ValueNotifier<String> _tipoNotifier = ValueNotifier('Todos');
  final ValueNotifier<String> _recursoNotifier = ValueNotifier('Todos');
  final ValueNotifier<String> _statusNotifier = ValueNotifier('Todos');

  String? _condUsuario;
  String? _role;
  String? _uid;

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
    _tipoNotifier.dispose();
    _recursoNotifier.dispose();
    _statusNotifier.dispose();
    super.dispose();
  }

  Future<void> _carregarUsuario() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;
      setState(() {
        _condUsuario = '';
        _role = 'morador';
        _uid = null;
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

  String _labelPeriodoDaReserva(ReservaModel r) {
    if (r.tipo == 'dia') return '00:00 até 23:59';

    final ini = (r.periodoInicio ?? '').trim();
    final fim = (r.periodoFim ?? '').trim();

    if (ini.isEmpty && fim.isEmpty) return '-';
    if (fim.isEmpty) return 'Início: $ini';

    return '$ini até $fim';
  }

  String _statusLabel(ReservaModel r) {
    final status = r.status.toString().trim().toLowerCase();

    if (status == 'cancelada') return 'Cancelada';
    if (status == 'expirada') return 'Expirada';
    if (status == 'concluida') return 'Utilizada';

    return 'Reservada';
  }

  String get _tituloRelatorioPdf {
    return _role == 'sindico'
        ? 'Relatório de Reservas do Condomínio'
        : 'Relatório das Minhas Reservas';
  }

  String _labelMesAno(DateTime data) {
    final texto = _dfMesAno.format(DateTime(data.year, data.month));
    return texto.isNotEmpty
        ? '${texto[0].toUpperCase()}${texto.substring(1)}'
        : '';
  }

  List<ReservaModel> _filtrarReservas({
    required List<ReservaModel> lista,
    required String filtro,
    required String tipoSelecionado,
    required String recursoSelecionado,
    required String statusSelecionado,
  }) {
    return lista.where((r) {
      final busca = filtro.trim().toLowerCase();

      final recursoNome = r.recursoNome.toLowerCase();
      final moradorNome = r.moradorNome.toLowerCase();
      final bloco = (r.bloco ?? '').toLowerCase();
      final apartamento = (r.apartamento ?? '').toLowerCase();
      final periodo = _labelPeriodoDaReserva(r).toLowerCase();
      final data = _dfData.format(r.data).toLowerCase();
      final status = _statusLabel(r).toLowerCase();

      final multa = (r.valorMultaCancelamento ?? 0).toStringAsFixed(2);

      final matchBusca =
          busca.isEmpty ||
          recursoNome.contains(busca) ||
          moradorNome.contains(busca) ||
          bloco.contains(busca) ||
          apartamento.contains(busca) ||
          periodo.contains(busca) ||
          data.contains(busca) ||
          status.contains(busca) ||
          multa.contains(busca);

      final matchTipo =
          tipoSelecionado == 'Todos' ||
          (tipoSelecionado == 'Dia inteiro' && r.tipo == 'dia') ||
          (tipoSelecionado == 'Período' && r.tipo == 'periodo');

      final matchRecurso =
          recursoSelecionado == 'Todos' || r.recursoNome == recursoSelecionado;

      final statusAtual = (r.status).toString().trim().toLowerCase();
      final bool ativa = statusAtual == 'ativa';
      final bool cancelada = statusAtual == 'cancelada';
      final bool expirada = statusAtual == 'expirada';
      final bool utilizada = statusAtual == 'concluida';

      final matchStatus =
          statusSelecionado == 'Todos' ||
          statusSelecionado == 'Todas' ||
          (statusSelecionado == 'Reservadas' && ativa) ||
          (statusSelecionado == 'Ativas' && ativa) ||
          (statusSelecionado == 'Canceladas' && cancelada) ||
          (statusSelecionado == 'Expiradas' && expirada) ||
          (statusSelecionado == 'Utilizadas' && utilizada);

      return matchBusca && matchTipo && matchRecurso && matchStatus;
    }).toList();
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

  List<ReservaModel> _filtrarReservasDoMes(
    List<ReservaModel> reservas,
    DateTime mes,
  ) {
    final inicio = DateTime(mes.year, mes.month, 1);
    final fim = DateTime(mes.year, mes.month + 1, 1);

    final lista = reservas.where((r) {
      return !r.data.isBefore(inicio) && r.data.isBefore(fim);
    }).toList()..sort((a, b) => a.data.compareTo(b.data));

    return lista;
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

  Future<void> _exportarPdf(List<ReservaModel> reservas) async {
    if (_role != 'sindico') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Apenas o síndico pode exportar reservas'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final mes = await _selecionarMesParaExportacao(acao: 'Gerar PDF');
    if (mes == null) return;

    final reservasDoMes = _filtrarReservasDoMes(reservas, mes);

    if (reservasDoMes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não há reservas em ${_labelMesAno(mes)} para exportar.',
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

      final File arquivo = await _pdfService.gerarPdfReservas(
        reservas: reservasDoMes,
        tituloRelatorio: _tituloRelatorioPdf,
        nomeCondominio: _condUsuario,
        mesReferencia: mes,
      );

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfViewerPage(
            url: arquivo.path,
            titulo: 'Reservas - ${_labelMesAno(mes)}',
          ),
        ),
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

  Future<void> _exportarExcel(List<ReservaModel> reservas) async {
    if (_role != 'sindico') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Apenas o síndico pode exportar reservas'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final mes = await _selecionarMesParaExportacao(acao: 'Gerar Excel');
    if (mes == null) return;

    final reservasDoMes = _filtrarReservasDoMes(reservas, mes);

    if (reservasDoMes.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Não há reservas em ${_labelMesAno(mes)} para exportar.',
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

      final File arquivo = await _excelService.gerarExcelReservas(
        reservas: reservasDoMes,
        nomeCondominio: _condUsuario,
        mesReferencia: mes,
      );

      if (!await arquivo.exists()) {
        throw Exception('Arquivo não encontrado após geração.');
      }

      if (!mounted) return;

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo: 'Reservas Excel - ${_labelMesAno(mes)}',
        abrirVisualizadorPdf: false,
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
            DropdownMenuItem(value: 'Dia inteiro', child: Text('Dia inteiro')),
            DropdownMenuItem(value: 'Período', child: Text('Período')),
          ],
          onChanged: (value) {
            if (value != null) {
              _tipoNotifier.value = value;
            }
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Todos'),
              _buildDropdownSelected(label: 'Dia inteiro'),
              _buildDropdownSelected(label: 'Período'),
            ];
          },
        ),
      ),
    );
  }

  Widget _recursoDropdown({
    required String recursoSelecionado,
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
          value: recursoSelecionado,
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
              _recursoNotifier.value = value;
            }
          },
          selectedItemBuilder: (context) {
            return opcoes.map((e) => _buildDropdownSelected(label: e)).toList();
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
            DropdownMenuItem(value: 'Todos', child: Text('Todas')),
            DropdownMenuItem(value: 'Ativas', child: Text('Ativas')),
            DropdownMenuItem(value: 'Canceladas', child: Text('Canceladas')),
            DropdownMenuItem(value: 'Expiradas', child: Text('Expiradas')),
          ],
          onChanged: (value) {
            if (value != null) {
              _statusNotifier.value = value;
            }
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Todas'),
              _buildDropdownSelected(label: 'Ativas'),
              _buildDropdownSelected(label: 'Canceladas'),
              _buildDropdownSelected(label: 'Expiradas'),
            ];
          },
        ),
      ),
    );
  }

  Widget _header({
    required int total,
    required List<String> opcoesRecursos,
    required String tipoSelecionado,
    required String recursoSelecionado,
    required String statusSelecionado,
    required List<ReservaModel> reservasParaExportar,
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
                  Icons.event_available_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Reservas',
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
                      onTap: () => _exportarPdf(reservasParaExportar),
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
                  if (_role == 'sindico')
                    InkWell(
                      onTap: () => _exportarExcel(reservasParaExportar),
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
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CriarReservaPage(),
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
              hintText: 'Buscar reserva, morador, bloco...',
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
                  child: _tipoDropdown(tipoSelecionado),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildFiltroComTitulo(
                  titulo: 'Recurso',
                  child: _recursoDropdown(
                    recursoSelecionado: recursoSelecionado,
                    opcoes: opcoesRecursos,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmarCancelar(ReservaModel reserva) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Cancelar reserva'),
        content: Text(
          'Deseja cancelar a reserva de "${reserva.recursoNome}"?\n\n'
          'Essa ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await _reservaService.cancelarReserva(id: reserva.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reserva cancelada com sucesso'),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao cancelar reserva: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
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
              'Nenhuma reserva cadastrada',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'Ajuste os filtros ou toque no botão + para criar uma reserva.',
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
    if (_condUsuario == null || _role == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final uid = _uid ?? FirebaseAuth.instance.currentUser?.uid;

    final Stream<List<ReservaModel>> streamReservas = (_role == 'sindico')
        ? _reservaService.listarReservasPorCond(_condUsuario!)
        : _reservaService.listarReservasDoMorador(
            cond: _condUsuario!,
            moradorId: uid ?? '',
          );

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBarPadrao(
        titulo: 'Reservas',
        actions: [
          if (_role == 'sindico')
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (value) {
                if (value == 'recursos') {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RecursosPage()),
                  );
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem<String>(
                  value: 'recursos',
                  child: Row(
                    children: [
                      Icon(
                        Icons.meeting_room_rounded,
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
        child: StreamBuilder<List<RecursoModel>>(
          stream: _recursoService.listarRecursos(),
          builder: (context, snapRecursos) {
            if (!snapRecursos.hasData) {
              return AppAnimations.switcher(
                key: const ValueKey('loading_recursos'),
                child: _loadingState(text: 'Carregando recursos...'),
              );
            }

            final recursos = snapRecursos.data ?? [];

            return StreamBuilder<List<ReservaModel>>(
              stream: streamReservas,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return AppAnimations.switcher(
                    key: const ValueKey('loading_reservas'),
                    child: _loadingState(text: 'Carregando reservas...'),
                  );
                }

                final reservas = snapshot.data ?? [];
                final opcoesRecursos = <String>[
                  'Todos',
                  ...{
                    ...recursos
                        .map((e) => e.nome.trim())
                        .where((e) => e.isNotEmpty),
                    ...reservas
                        .map((e) => e.recursoNome.trim())
                        .where((e) => e.isNotEmpty),
                  },
                ];

                return ValueListenableBuilder<String>(
                  valueListenable: _buscaNotifier,
                  builder: (_, filtro, __) {
                    return ValueListenableBuilder<String>(
                      valueListenable: _tipoNotifier,
                      builder: (_, tipoSelecionado, __) {
                        return ValueListenableBuilder<String>(
                          valueListenable: _recursoNotifier,
                          builder: (_, recursoSelecionado, __) {
                            return ValueListenableBuilder<String>(
                              valueListenable: _statusNotifier,
                              builder: (_, statusSelecionado, __) {
                                final filtrados = _filtrarReservas(
                                  lista: reservas,
                                  filtro: filtro,
                                  tipoSelecionado: tipoSelecionado,
                                  recursoSelecionado: recursoSelecionado,
                                  statusSelecionado: statusSelecionado,
                                );

                                return Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    14,
                                    16,
                                    16,
                                  ),
                                  child: Column(
                                    children: [
                                      _header(
                                        total: filtrados.length,
                                        opcoesRecursos: opcoesRecursos,
                                        tipoSelecionado: tipoSelecionado,
                                        recursoSelecionado: recursoSelecionado,
                                        statusSelecionado: statusSelecionado,
                                        reservasParaExportar: filtrados,
                                      ),
                                      Expanded(
                                        child: filtrados.isEmpty
                                            ? _emptyState()
                                            : AppAnimations.animatedList(
                                                padding: EdgeInsets.zero,
                                                itemCount: filtrados.length,
                                                beginOffset: const Offset(
                                                  0,
                                                  0.06,
                                                ),
                                                itemBuilder: (context, idx) {
                                                  return _ReservaCard(
                                                    reserva: filtrados[idx],
                                                    dfData: _dfData,
                                                    moeda: _moeda,
                                                    onCancelar: () =>
                                                        _confirmarCancelar(
                                                          filtrados[idx],
                                                        ),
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
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ReservaCard extends StatefulWidget {
  final ReservaModel reserva;
  final DateFormat dfData;
  final NumberFormat moeda;
  final VoidCallback onCancelar;

  const _ReservaCard({
    required this.reserva,
    required this.dfData,
    required this.moeda,
    required this.onCancelar,
  });

  @override
  State<_ReservaCard> createState() => _ReservaCardState();
}

class _ReservaCardState extends State<_ReservaCard> {
  bool expandido = false;

  String _labelPeriodoDaReserva(ReservaModel r) {
    if (r.tipo == 'dia') return '00:00 até 23:59';

    final ini = (r.periodoInicio ?? '').trim();
    final fim = (r.periodoFim ?? '').trim();

    if (ini.isEmpty && fim.isEmpty) return '-';
    if (fim.isEmpty) return 'Início: $ini';

    return '$ini até $fim';
  }

  Widget _infoLine({required IconData icon, required String text}) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.black54),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.black.withOpacity(0.65),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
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

  Widget _cardAdicionais(ReservaModel reserva) {
    if (reserva.adicionaisSelecionados.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F7FB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Adicionais escolhidos',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
            ),
            const SizedBox(height: 6),
            ...reserva.adicionaisSelecionados.map(
              (a) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• ${a.nome} (+ ${widget.moeda.format(a.valor)})',
                  style: TextStyle(
                    color: Colors.black.withOpacity(0.72),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardValoresReserva(ReservaModel reserva) {
    final valorBase = reserva.valorBase;
    final valorAdicionais = reserva.valorAdicionais;
    final valorTotal = reserva.valorTotal ?? reserva.valor;

    final valorMulta = reserva.valorMultaCancelamento ?? 0;
    final geraMulta = reserva.geraMultaCancelamento == true && valorMulta > 0;

    final totalComMulta =
        reserva.valorTotalComMulta ??
        ((valorTotal ?? 0) + (geraMulta ? valorMulta : 0));

    final temAlgo =
        valorBase != null ||
        valorAdicionais != null ||
        valorTotal != null ||
        geraMulta;

    if (!temAlgo) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F7FB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Valores',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
            ),
            const SizedBox(height: 6),
            if (valorBase != null)
              Text(
                'Base: ${widget.moeda.format(valorBase)}',
                style: TextStyle(
                  color: Colors.black.withOpacity(0.72),
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (valorAdicionais != null)
              Text(
                'Adicionais: ${widget.moeda.format(valorAdicionais)}',
                style: TextStyle(
                  color: Colors.black.withOpacity(0.72),
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (valorTotal != null)
              Text(
                geraMulta
                    ? 'Total original: ${widget.moeda.format(valorTotal)}'
                    : 'Total: ${widget.moeda.format(valorTotal)}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            if (geraMulta) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.18)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Multa por cancelamento',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.moeda.format(valorMulta),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Total com multa: ${widget.moeda.format(totalComMulta)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    if (reserva.cancelamentoForaPrazo == true)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Aplicada por cancelamento fora do prazo.',
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.3,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reserva = widget.reserva;
    final dataLabel = widget.dfData.format(reserva.data);
    final periodoLabel = _labelPeriodoDaReserva(reserva);
    final bool cancelada =
        reserva.status.toString().trim().toLowerCase() == 'cancelada';
    final bool temMulta =
        (reserva.geraMultaCancelamento == true) &&
        ((reserva.valorMultaCancelamento ?? 0) > 0);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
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
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() => expandido = !expandido),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: cancelada
                          ? Colors.red.withOpacity(0.10)
                          : Colors.deepPurple.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      cancelada
                          ? Icons.cancel_rounded
                          : reserva.tipo == 'dia'
                          ? Icons.event_available_rounded
                          : Icons.schedule_rounded,
                      color: cancelada ? Colors.red : Colors.deepPurple,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reserva.recursoNome,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        _infoLine(
                          icon: Icons.person_rounded,
                          text: 'Morador: ${reserva.moradorNome}',
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Data: $dataLabel',
                          style: TextStyle(
                            color: Colors.black.withOpacity(0.62),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _tag(
                              cancelada ? 'Cancelada' : 'Reservada',
                              cancelada ? Colors.red : Colors.green,
                            ),
                            _tag(
                              reserva.tipo == 'dia' ? 'Dia inteiro' : 'Período',
                              reserva.tipo == 'dia'
                                  ? Colors.deepPurple
                                  : Colors.blue,
                            ),
                            _tag(periodoLabel, Colors.orange),
                            if (temMulta)
                              _tag(
                                'Multa ${widget.moeda.format(reserva.valorMultaCancelamento ?? 0)}',
                                Colors.red,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expandido
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: Colors.black54,
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _infoLine(
                    icon: Icons.access_time_rounded,
                    text: 'Período: $periodoLabel',
                  ),
                  const SizedBox(height: 6),
                  _infoLine(
                    icon: Icons.home_work_rounded,
                    text:
                        'Bloco: ${((reserva.bloco ?? '').trim().isEmpty) ? 'Não informado' : reserva.bloco!} | '
                        'Apartamento: ${((reserva.apartamento ?? '').trim().isEmpty) ? 'Não informado' : reserva.apartamento!}',
                  ),
                  _cardValoresReserva(reserva),
                  _cardAdicionais(reserva),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: cancelada ? null : widget.onCancelar,
                      icon: Icon(
                        cancelada ? Icons.block_rounded : Icons.cancel_rounded,
                        size: 18,
                      ),
                      label: Text(
                        cancelada ? 'Reserva cancelada' : 'Cancelar reserva',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cancelada
                            ? Colors.grey.shade400
                            : Colors.red,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            crossFadeState: expandido
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 180),
          ),
        ],
      ),
    );
  }
}
