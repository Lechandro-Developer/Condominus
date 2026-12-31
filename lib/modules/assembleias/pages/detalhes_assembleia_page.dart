import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:projeto_condomin/modules/assembleias/models/assembleias_model.dart';
import 'package:projeto_condomin/modules/assembleias/pages/finalizar_ata_assembleia_page.dart';
import 'package:projeto_condomin/modules/assembleias/services/assembleia_excel_service.dart';
import 'package:projeto_condomin/modules/assembleias/services/assembleia_pdf_service.dart';
import 'package:projeto_condomin/modules/assembleias/services/assembleias_service.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/pdf_page.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/sindico_only.dart';
import 'package:share_plus/share_plus.dart';

class DetalhesAssembleiaPage extends StatefulWidget {
  final String assembleiaId;

  const DetalhesAssembleiaPage({super.key, required this.assembleiaId});

  @override
  State<DetalhesAssembleiaPage> createState() => _DetalhesAssembleiaPageState();
}

class _DetalhesAssembleiaPageState extends State<DetalhesAssembleiaPage> {
  final _pdfService = AssembleiaPdfService();
  final _excelService = AssembleiaExcelService();

  bool _isSindico = false;
  String _condUsuario = '';
  bool _exportandoPdf = false;
  bool _exportandoExcel = false;

  @override
  void initState() {
    super.initState();
    _carregarUsuario();
  }

  Future<void> _carregarUsuario() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!mounted) return;

    final data = doc.data() ?? {};
    final role = (data['role'] ?? '').toString().trim().toLowerCase();
    final cond = (data['cond'] ?? '').toString().trim();

    setState(() {
      _isSindico = role == 'sindico';
      _condUsuario = cond;
    });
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

  Future<void> _exportarPdf(AssembleiaModel a) async {
    if (!_isSindico || _exportandoPdf) return;

    setState(() => _exportandoPdf = true);

    try {
      final arquivo = await _pdfService.gerarPdfAssembleia(
        assembleia: a,
        nomeCondominio: _condUsuario,
      );

      if (!mounted) return;

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo:
            'Ata Assembleia - ${a.titulo.trim().isEmpty ? 'Assembleia' : a.titulo.trim()}',
        abrirVisualizadorPdf: true,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao gerar PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _exportandoPdf = false);
    }
  }

  Future<void> _exportarExcel(AssembleiaModel a) async {
    if (!_isSindico || _exportandoExcel) return;

    setState(() => _exportandoExcel = true);

    try {
      final arquivo = await _excelService.gerarExcelAssembleia(
        assembleia: a,
        nomeCondominio: _condUsuario,
      );

      if (!mounted) return;

      await _mostrarAcoesArquivo(
        arquivo: arquivo,
        titulo:
            'Ata Assembleia Excel - ${a.titulo.trim().isEmpty ? 'Assembleia' : a.titulo.trim()}',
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
    } finally {
      if (mounted) setState(() => _exportandoExcel = false);
    }
  }

  Future<void> _onMenuSelected(String value, AssembleiaModel a) async {
    if (value == 'pdf') {
      await _exportarPdf(a);
      return;
    }

    if (value == 'excel') {
      await _exportarExcel(a);
      return;
    }
  }

  Future<void> _confirmarEncerrar(
    BuildContext context,
    AssembleiaModel a,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Encerrar assembleia?'),
        content: const Text(
          'Depois de encerrar, o síndico será levado para finalizar a ata.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Encerrar'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    await AssembleiasService.encerrarAssembleia(assembleiaId: a.id);

    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FinalizarAtaAssembleiaPage(assembleiaId: a.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<AssembleiaModel?>(
      stream: AssembleiasService.streamPorId(widget.assembleiaId),
      builder: (context, snapshot) {
        final assembleia = snapshot.data;

        return Scaffold(
          backgroundColor: const Color(0xFFF4F6FA),
          appBar: AppBarPadrao(
            titulo: 'Detalhes da Assembleia',
            titleWidget: const Text('Detalhes da Assembleia'),
            actions: [
              if (_isSindico && assembleia != null)
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: (value) => _onMenuSelected(value, assembleia),
                  itemBuilder: (context) => [
                    PopupMenuItem<String>(
                      value: 'pdf',
                      child: Row(
                        children: [
                          Icon(
                            _exportandoPdf
                                ? Icons.hourglass_top_rounded
                                : Icons.picture_as_pdf_rounded,
                            color: Colors.red,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _exportandoPdf ? 'Gerando PDF...' : 'Exportar PDF',
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: 'excel',
                      child: Row(
                        children: [
                          Icon(
                            _exportandoExcel
                                ? Icons.hourglass_top_rounded
                                : Icons.grid_on_rounded,
                            color: const Color(0xFF1D6F42),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _exportandoExcel
                                ? 'Gerando Excel...'
                                : 'Exportar Excel',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
          body: SafeArea(
            child: Builder(
              builder: (context) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data == null) {
                  return _EmptyState(onBack: () => Navigator.pop(context));
                }

                final a = snapshot.data!;
                final dataFormatada = DateFormat(
                  'dd/MM/yyyy • HH:mm',
                ).format(a.dataAssembleia);

                final localText = a.local.trim().isEmpty
                    ? 'Não informado'
                    : a.local.trim();

                final statusLabel = _formatStatus(a.status);
                final statusColor = _statusColor(a.status);
                final tipoLabel = _formatTipo(a.tipo);

                final podeIniciar = a.status == 'agendada';
                final podeEncerrar = a.status == 'andamento';

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppAnimations.fadeSlide(
                        index: 0,
                        beginOffset: const Offset(0, 0.12),
                        child: _HeroHeaderV2(
                          titulo: a.titulo.trim().isEmpty
                              ? tipoLabel
                              : a.titulo,
                          tipo: tipoLabel,
                          dateText: dataFormatada,
                          statusText: statusLabel,
                          statusColor: statusColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppAnimations.fadeSlide(
                        index: 1,
                        child: _InfoGrid(
                          items: [
                            _InfoItem(
                              icon: Icons.calendar_month_rounded,
                              label: 'Data',
                              value: DateFormat('dd/MM/yyyy').format(
                                DateTime(
                                  a.dataAssembleia.year,
                                  a.dataAssembleia.month,
                                  a.dataAssembleia.day,
                                ),
                              ),
                            ),
                            _InfoItem(
                              icon: Icons.schedule_rounded,
                              label: 'Hora',
                              value: DateFormat(
                                'HH:mm',
                              ).format(a.dataAssembleia),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppAnimations.fadeSlide(
                        index: 2,
                        child: _SectionCardV2(
                          title: 'Local',
                          icon: Icons.place_outlined,
                          child: Text(
                            localText,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              height: 1.25,
                              fontWeight: FontWeight.w700,
                              color: Colors.black.withOpacity(0.80),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppAnimations.fadeSlide(
                        index: 3,
                        child: _SectionCardV2(
                          title: 'Descrição',
                          icon: Icons.description_outlined,
                          child: Text(
                            a.descricao.trim().isEmpty
                                ? 'Sem descrição.'
                                : a.descricao.trim(),
                            style: theme.textTheme.bodyLarge?.copyWith(
                              height: 1.45,
                              color: Colors.black.withOpacity(0.75),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppAnimations.fadeSlide(
                        index: 4,
                        child: _SectionCardV2(
                          title: 'Pessoas presentes',
                          icon: Icons.how_to_reg_rounded,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${a.presencas.length} presente(s)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                ),
                              ),
                              if (a.presencas.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                ...a.presencas.map(
                                  (p) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.person_rounded,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${p.nome} • Bloco ${p.bloco.isEmpty ? '-' : p.bloco} • Apto ${p.apartamento.isEmpty ? '-' : p.apartamento}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppAnimations.fadeSlide(
                        index: 5,
                        child: _MoradorConfirmacaoCard(
                          assembleiaId: a.id,
                          status: a.status,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SindicoOnly(
                        child: AppAnimations.fadeSlide(
                          index: 6,
                          child: _SectionCardV2(
                            title: 'Ações',
                            icon: Icons.flash_on_outlined,
                            child: Column(
                              children: [
                                if (podeIniciar) ...[
                                  _PrimaryAction(
                                    label: 'Iniciar assembleia',
                                    icon: Icons.play_arrow_rounded,
                                    color: Colors.orange,
                                    onTap: () async {
                                      try {
                                        await AssembleiasService.iniciarAssembleia(
                                          assembleiaId: a.id,
                                        );
                                      } catch (e) {
                                        if (!context.mounted) return;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(content: Text('Erro: $e')),
                                        );
                                      }
                                    },
                                  ),
                                ],
                                if (podeEncerrar) ...[
                                  _PrimaryAction(
                                    label: 'Encerrar assembleia',
                                    icon: Icons.check_circle_rounded,
                                    color: Colors.green,
                                    onTap: () => _confirmarEncerrar(context, a),
                                  ),
                                ],
                                if (a.status == 'encerrada') ...[
                                  _PrimaryAction(
                                    label: 'Abrir ata',
                                    icon: Icons.article_rounded,
                                    color: Colors.deepPurple,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              FinalizarAtaAssembleiaPage(
                                                assembleiaId: a.id,
                                              ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'agendada':
        return Colors.deepPurple;
      case 'andamento':
        return Colors.orange;
      case 'encerrada':
        return Colors.green;
      case 'cancelada':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatTipo(String tipo) {
    switch (tipo) {
      case 'ordinaria':
        return 'Assembleia Ordinária';
      case 'extraordinaria':
        return 'Assembleia Extraordinária';
      default:
        return 'Assembleia';
    }
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'agendada':
        return 'Agendada';
      case 'andamento':
        return 'Em andamento';
      case 'encerrada':
        return 'Encerrada';
      case 'cancelada':
        return 'Cancelada';
      default:
        return 'Indefinido';
    }
  }
}

class _MoradorConfirmacaoCard extends StatelessWidget {
  final String assembleiaId;
  final String status;

  const _MoradorConfirmacaoCard({
    required this.assembleiaId,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return _SectionCardV2(
      title: 'Minha presença',
      icon: Icons.verified_user_outlined,
      child: status == 'andamento'
          ? SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () async {
                  try {
                    await AssembleiasService.confirmarPresenca(
                      assembleiaId: assembleiaId,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Presença confirmada com sucesso'),
                      ),
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Erro ao confirmar: $e')),
                    );
                  }
                },
                icon: const Icon(Icons.how_to_reg_rounded),
                label: const Text(
                  'Confirmar presença',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            )
          : Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F7FB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.black.withOpacity(0.06)),
              ),
              child: Text(
                status == 'agendada'
                    ? 'Aguarde o síndico iniciar a assembleia.'
                    : status == 'encerrada'
                    ? 'A assembleia já foi encerrada.'
                    : 'Presença indisponível.',
                style: TextStyle(
                  color: Colors.black.withOpacity(0.75),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
    );
  }
}

class _HeroHeaderV2 extends StatelessWidget {
  final String titulo;
  final String tipo;
  final String dateText;
  final String statusText;
  final Color statusColor;

  const _HeroHeaderV2({
    required this.titulo,
    required this.tipo,
    required this.dateText,
    required this.statusText,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: statusColor.withOpacity(0.18)),
            ),
            child: Icon(Icons.groups_rounded, color: statusColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tipo,
                  style: TextStyle(
                    color: Colors.black.withOpacity(0.60),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: Colors.black.withOpacity(0.55),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        dateText,
                        style: TextStyle(
                          color: Colors.black.withOpacity(0.60),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _StatusPill(text: statusText, color: statusColor),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String text;
  final Color color;

  const _StatusPill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.24)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 12.5,
        ),
      ),
    );
  }
}

class _InfoGrid extends StatelessWidget {
  final List<_InfoItem> items;

  const _InfoGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: items
          .map(
            (it) => Expanded(
              child: Container(
                margin: EdgeInsets.only(right: it == items.last ? 0 : 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F7FB),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.black.withOpacity(0.06)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(it.icon, color: Colors.deepPurple),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            it.label,
                            style: TextStyle(
                              color: Colors.black.withOpacity(0.55),
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            it.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.black.withOpacity(0.82),
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _InfoItem {
  final IconData icon;
  final String label;
  final String value;

  _InfoItem({required this.icon, required this.label, required this.value});
}

class _SectionCardV2 extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCardV2({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.deepPurple.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 20, color: Colors.deepPurple),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _PrimaryAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 22),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onBack;

  const _EmptyState({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.deepPurple.withOpacity(0.10),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.event_busy_rounded,
                color: Colors.deepPurple,
                size: 30,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Assembleia não encontrada',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            const SizedBox(height: 6),
            Text(
              'Pode ter sido removida ou você não tem acesso.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.black.withOpacity(0.60),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded),
                label: const Text(
                  'Voltar',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
