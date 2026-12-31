import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:projeto_condomin/modules/achados_perdidos/pages/visualizar_imagem_page.dart';
import 'package:projeto_condomin/modules/documentos/pages/visualizador/pdf_page.dart';
import 'package:projeto_condomin/modules/manutencoes/models/manutencao_model.dart';
import 'package:projeto_condomin/modules/manutencoes/pages/finalizar_manutencao_page.dart';
import 'package:projeto_condomin/modules/manutencoes/services/manutencao_service.dart';
import 'package:projeto_condomin/modules/manutencoes/services/manutencoes_pdf_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:share_plus/share_plus.dart';

class ManutencaoDetalhesPage extends StatelessWidget {
  final String manutencaoId;
  final bool isSindico;

  const ManutencaoDetalhesPage({
    super.key,
    required this.manutencaoId,
    required this.isSindico,
  });

  String _formatarData(DateTime? d) {
    if (d == null) return '—';
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();
    return '$dd/$mm/$yyyy';
  }

  Future<void> _mostrarAcoesArquivo({
    required BuildContext context,
    required File arquivo,
    required String titulo,
    required bool abrirVisualizadorPdf,
  }) async {
    if (!context.mounted) return;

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

  Future<void> _exportarPdfDetalhe(
    BuildContext context,
    ManutencaoModel manutencao,
  ) async {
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
      final pdfService = ManutencoesPdfService();

      final arquivo = await pdfService.gerarPdfManutencoes(
        manutencoes: [manutencao],
        tituloRelatorio: 'Detalhes da manutenção',
        nomeCondominio: manutencao.cond,
        filtroStatus: manutencao.status,
        filtroPrioridade: manutencao.prioridade,
        filtroBusca: manutencao.titulo,
      );

      if (!context.mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      await _mostrarAcoesArquivo(
        context: context,
        arquivo: arquivo,
        titulo: 'Detalhes da manutenção',
        abrirVisualizadorPdf: true,
      );
    } catch (e) {
      if (!context.mounted) return;

      Navigator.of(context, rootNavigator: true).pop();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao gerar PDF: $e')));
    }
  }

  Future<void> _confirmarEncerrarPreventiva(
    BuildContext context,
    ManutencaoModel manutencao,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Encerrar manutenção preventiva'),
        content: Text(
          'Tem certeza que deseja encerrar "${manutencao.titulo}"?\n\nA manutenção será marcada como concluída.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Encerrar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await ManutencaoService.registrarExecucaoPreventiva(
        manutencao: manutencao,
      );

      if (!context.mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Manutenção preventiva encerrada com sucesso'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao encerrar: $e')));
    }
  }

  void _abrirImagem(
    BuildContext context, {
    required String imageUrl,
    required String heroTag,
    required String nome,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VisualizarImagemPage(
          imageUrl: imageUrl,
          heroTag: heroTag,
          nome: nome,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('manutencao')
          .doc(manutencaoId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: const Color(0xFFF4F6FA),
            appBar: const AppBarPadrao(
              titleWidget: Text('Detalhes da manutenção'),
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.data!.exists) {
          return Scaffold(
            backgroundColor: const Color(0xFFF4F6FA),
            appBar: const AppBarPadrao(
              titleWidget: Text('Detalhes da manutenção'),
            ),
            body: const Center(child: Text('Manutenção não encontrada')),
          );
        }

        final manutencao = ManutencaoModel.fromFirestore(snapshot.data!);

        return Scaffold(
          backgroundColor: const Color(0xFFF4F6FA),
          appBar: AppBarPadrao(
            titleWidget: const Text('Detalhes da manutenção'),

            actions: [
              if (isSindico)
                PopupMenuButton<String>(
                  tooltip: 'Mais opções',
                  onSelected: (value) async {
                    if (value == 'pdf') {
                      await _exportarPdfDetalhe(context, manutencao);
                    }

                    if (value == 'encerrar') {
                      await _confirmarEncerrarPreventiva(context, manutencao);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem<String>(
                      value: 'pdf',
                      child: Row(
                        children: [
                          Icon(Icons.picture_as_pdf_rounded, color: Colors.red),
                          SizedBox(width: 10),
                          Text('Exportar PDF'),
                        ],
                      ),
                    ),
                    if (manutencao.isPreventiva &&
                        manutencao.status == 'Em andamento')
                      const PopupMenuItem<String>(
                        value: 'encerrar',
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_outline_rounded,
                              color: Colors.green,
                            ),
                            SizedBox(width: 10),
                            Text('Encerrar preventiva'),
                          ],
                        ),
                      ),
                  ],
                ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              children: [
                AppAnimations.fadeSlide(
                  index: 0,
                  beginOffset: const Offset(0, 0.08),
                  child: _TopCard(manutencao: manutencao),
                ),
                const SizedBox(height: 14),
                AppAnimations.fadeSlide(
                  index: 1,
                  beginOffset: const Offset(0, 0.08),
                  child: _BoxCard(
                    title: 'Descrição',
                    icon: Icons.description_outlined,
                    child: Text(
                      manutencao.descricao.isEmpty
                          ? 'Sem descrição'
                          : manutencao.descricao,
                      style: const TextStyle(
                        color: Color(0xFF20242C),
                        fontSize: 14.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                AppAnimations.fadeSlide(
                  index: 2,
                  beginOffset: const Offset(0, 0.08),
                  child: _BoxCard(
                    title: 'Informações',
                    icon: Icons.info_outline_rounded,
                    child: Column(
                      children: [
                        _InfoLine(label: 'Local', value: manutencao.local),
                        _InfoLine(
                          label: 'Prioridade',
                          value: manutencao.prioridade,
                        ),
                        _InfoLine(label: 'Status', value: manutencao.status),
                        _InfoLine(
                          label: 'Responsável',
                          value: (manutencao.responsavel ?? '').trim().isEmpty
                              ? '—'
                              : manutencao.responsavel!,
                        ),
                        _InfoLine(
                          label: 'Observações',
                          value: (manutencao.observacoes ?? '').trim().isEmpty
                              ? '—'
                              : manutencao.observacoes!,
                        ),
                        _InfoLine(
                          label: 'Criado em',
                          value: _formatarData(manutencao.criadoEm),
                        ),
                        _InfoLine(
                          label: 'Data de execução',
                          value: _formatarData(manutencao.ultimaExecucaoEm),
                        ),
                        _InfoLine(
                          label: 'Concluída em',
                          value: _formatarData(manutencao.ultimaExecucaoEm),
                          isLast: true,
                        ),
                      ],
                    ),
                  ),
                ),
                if (manutencao.isPreventiva &&
                    manutencao.status != 'Concluída') ...[
                  const SizedBox(height: 14),
                  AppAnimations.fadeSlide(
                    index: 3,
                    beginOffset: const Offset(0, 0.08),
                    child: _BoxCard(
                      title: 'Recorrência preventiva',
                      icon: Icons.schedule_rounded,
                      child: Column(
                        children: [
                          _InfoLine(label: 'Tipo', value: 'Preventiva'),
                          _InfoLine(
                            label: 'Lembrete',
                            value: manutencao.lembreteAtivo
                                ? 'Ativo'
                                : 'Inativo',
                          ),
                          _InfoLine(
                            label: 'Recorrência',
                            value: manutencao.recorrenciaDescricao,
                          ),
                          _InfoLine(
                            label: 'Data base',
                            value: _formatarData(manutencao.dataBasePreventiva),
                          ),
                          _InfoLine(
                            label: 'Próximo lembrete',
                            value: _formatarData(manutencao.proximoLembreteEm),
                          ),
                          _InfoLine(
                            label: 'Última execução',
                            value: _formatarData(manutencao.ultimaExecucaoEm),
                          ),
                          _InfoLine(
                            label: 'Execuções registradas',
                            value: manutencao.execucoesPreventivas.length
                                .toString(),
                            isLast: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if ((manutencao.fotoAntes ?? []).isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _GaleriaCard(
                    title: 'Fotos antes',
                    urls: manutencao.fotoAntes ?? const [],
                    heroPrefix: 'manutencao_antes_${manutencao.id}',
                    nomeBase: manutencao.titulo,
                    onTapImagem:
                        ({
                          required String imageUrl,
                          required String heroTag,
                          required String nome,
                        }) {
                          _abrirImagem(
                            context,
                            imageUrl: imageUrl,
                            heroTag: heroTag,
                            nome: nome,
                          );
                        },
                  ),
                ],
                if (manutencao.isPreventiva &&
                    manutencao.execucoesPreventivas.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _ExecucoesCard(
                    execucoes: manutencao.execucoesPreventivas,
                    manutencaoTitulo: manutencao.titulo,
                    onTapImagem:
                        ({
                          required String imageUrl,
                          required String heroTag,
                          required String nome,
                        }) {
                          _abrirImagem(
                            context,
                            imageUrl: imageUrl,
                            heroTag: heroTag,
                            nome: nome,
                          );
                        },
                  ),
                ],
                if (!manutencao.isPreventiva &&
                    (manutencao.fotoDepois ?? []).isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _GaleriaCard(
                    title: 'Fotos depois',
                    urls: manutencao.fotoDepois ?? const [],
                    heroPrefix: 'manutencao_depois_${manutencao.id}',
                    nomeBase: manutencao.titulo,
                    onTapImagem:
                        ({
                          required String imageUrl,
                          required String heroTag,
                          required String nome,
                        }) {
                          _abrirImagem(
                            context,
                            imageUrl: imageUrl,
                            heroTag: heroTag,
                            nome: nome,
                          );
                        },
                  ),
                ],
                if (isSindico && manutencao.status == 'Em andamento') ...[
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5B4FE9),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FinalizarManutencaoPage(
                              manutencaoId: manutencao.id,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: Text(
                        manutencao.isPreventiva
                            ? 'Registrar execução'
                            : 'Concluir manutenção',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TopCard extends StatelessWidget {
  final ManutencaoModel manutencao;

  const _TopCard({required this.manutencao});

  Color _statusColor(String s) {
    switch (s) {
      case 'Concluída':
        return const Color.fromARGB(255, 0, 255, 94);
      case 'Em andamento':
        return const Color.fromARGB(255, 255, 162, 0);
      default:
        return const Color(0xFF64748B);
    }
  }

  Color _prioridadeColor(String s) {
    switch (s) {
      case 'Alta':
        return const Color.fromARGB(255, 132, 0, 0);
      case 'Média':
        return const Color.fromARGB(255, 122, 51, 0);
      default:
        return const Color.fromARGB(255, 0, 79, 29);
    }
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
          Text(
            manutencao.titulo,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 6),
          Text(manutencao.local, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip(manutencao.status, _statusColor(manutencao.status)),
              _chip(
                'Prioridade: ${manutencao.prioridade}',
                _prioridadeColor(manutencao.prioridade),
              ),
              if (manutencao.isPreventiva)
                _chip('Preventiva', const Color.fromARGB(255, 0, 0, 0)),
            ],
          ),
        ],
      ),
    );
  }
}

class _BoxCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _BoxCard({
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
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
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
              Icon(icon, color: const Color(0xFF374151), size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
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

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;

  const _InfoLine({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF4B5563),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111827),
                ),
              ),
            ),
          ],
        ),
        if (!isLast) const SizedBox(height: 10),
      ],
    );
  }
}

class _GaleriaCard extends StatelessWidget {
  final String title;
  final List<String> urls;
  final String heroPrefix;
  final String nomeBase;
  final void Function({
    required String imageUrl,
    required String heroTag,
    required String nome,
  })
  onTapImagem;

  const _GaleriaCard({
    required this.title,
    required this.urls,
    required this.heroPrefix,
    required this.nomeBase,
    required this.onTapImagem,
  });

  @override
  Widget build(BuildContext context) {
    return _BoxCard(
      title: title,
      icon: Icons.photo_library_outlined,
      child: SizedBox(
        height: 120,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: urls.length,
          itemBuilder: (_, i) {
            final url = urls[i];
            final heroTag = '${heroPrefix}_$i';

            return GestureDetector(
              onTap: () {
                onTapImagem(imageUrl: url, heroTag: heroTag, nome: nomeBase);
              },
              child: Container(
                width: 120,
                margin: EdgeInsets.only(right: i == urls.length - 1 ? 0 : 10),
                child: Hero(
                  tag: heroTag,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      color: const Color(0xFFF3F4F6),
                      child: Image.network(
                        url,
                        fit: BoxFit.cover,
                        width: 120,
                        height: 120,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ExecucoesCard extends StatelessWidget {
  final List<ManutencaoExecucaoModel> execucoes;
  final String manutencaoTitulo;
  final void Function({
    required String imageUrl,
    required String heroTag,
    required String nome,
  })
  onTapImagem;

  const _ExecucoesCard({
    required this.execucoes,
    required this.manutencaoTitulo,
    required this.onTapImagem,
  });

  String _formatarData(DateTime? d) {
    if (d == null) return '—';
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();
    return '$dd/$mm/$yyyy';
  }

  @override
  Widget build(BuildContext context) {
    final lista = execucoes.reversed.toList();

    return _BoxCard(
      title: 'Histórico de execuções',
      icon: Icons.history_rounded,
      child: Column(
        children: List.generate(lista.length, (index) {
          final item = lista[index];

          return Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 190),
            margin: EdgeInsets.only(bottom: index == lista.length - 1 ? 0 : 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDCE3EC)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Execução em ${_formatarData(item.executadoEm)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.observacoes.trim().isEmpty
                      ? 'Sem observações'
                      : item.observacoes,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF374151),
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.proximoLembreteGeradoEm != null
                      ? 'Próximo lembrete gerado: ${_formatarData(item.proximoLembreteGeradoEm)}'
                      : 'Próximo lembrete gerado: —',
                  style: const TextStyle(
                    color: Color(0xFF5B4FE9),
                    fontWeight: FontWeight.w700,
                    fontSize: 12.8,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 92,
                  child: item.fotos.isNotEmpty
                      ? ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: item.fotos.length,
                          itemBuilder: (_, i) {
                            final url = item.fotos[i];
                            final heroTag =
                                'execucao_${_formatarData(item.executadoEm)}_${index}_$i';

                            return GestureDetector(
                              onTap: () {
                                onTapImagem(
                                  imageUrl: url,
                                  heroTag: heroTag,
                                  nome:
                                      '$manutencaoTitulo - ${_formatarData(item.executadoEm)}',
                                );
                              },
                              child: Container(
                                width: 92,
                                margin: EdgeInsets.only(
                                  right: i == item.fotos.length - 1 ? 0 : 8,
                                ),
                                child: Hero(
                                  tag: heroTag,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      color: const Color(0xFFEFF3F8),
                                      child: Image.network(
                                        url,
                                        fit: BoxFit.cover,
                                        width: 92,
                                        height: 92,
                                        errorBuilder: (_, __, ___) =>
                                            const Center(
                                              child: Icon(
                                                Icons.broken_image_outlined,
                                                color: Colors.grey,
                                              ),
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        )
                      : Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: const Color(0xFFF1F5F9),
                            border: Border.all(color: const Color(0xFFD9E2EC)),
                          ),
                          child: const Center(
                            child: Text(
                              'Sem fotos nesta execução',
                              style: TextStyle(
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
