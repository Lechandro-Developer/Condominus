import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/sindico_only.dart';

import '../models/aviso_model.dart';
import '../services/aviso_service.dart';

class DetalhesAvisoPage extends StatefulWidget {
  final String avisoId;
  const DetalhesAvisoPage({super.key, required this.avisoId});

  @override
  State<DetalhesAvisoPage> createState() => _DetalhesAvisoPageState();
}

class _DetalhesAvisoPageState extends State<DetalhesAvisoPage> {
  bool _visualizacaoRegistrada = false;

  bool _isAtivo(AvisoModel aviso) {
    if (aviso.expiracao == null) return true;
    return DateTime.now().isBefore(aviso.expiracao!);
  }

  Future<void> _registrarVisualizacaoUmaVez() async {
    if (_visualizacaoRegistrada) return;
    _visualizacaoRegistrada = true;

    try {
      await AvisoService.registrarVisualizacao(widget.avisoId);
    } catch (_) {
      _visualizacaoRegistrada = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: const AppBarPadrao(
        titulo: 'Detalhes do Aviso',
        titleWidget: Text('Detalhes do Aviso'),
      ),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('avisos')
              .doc(widget.avisoId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.data!.exists) {
              return const Center(child: Text('Aviso não encontrado.'));
            }

            final doc = snapshot.data!;
            final aviso = AvisoModel.fromFirestore(
              doc.data() as Map<String, dynamic>,
              doc.id,
            );

            WidgetsBinding.instance.addPostFrameCallback((_) {
              _registrarVisualizacaoUmaVez();
            });

            final ativo = _isAtivo(aviso);

            final criadoEmTxt = DateFormat(
              'dd/MM/yyyy • HH:mm',
            ).format(aviso.criadoEm);

            final expiracaoTxt = aviso.expiracao == null
                ? 'Sem expiração'
                : DateFormat('dd/MM/yyyy').format(aviso.expiracao!);

            final statusText = ativo ? 'Ativo' : 'Expirado';
            final statusColor = ativo ? Colors.green : Colors.red;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppAnimations.fadeSlide(
                    index: 0,
                    beginOffset: const Offset(0, 0.10),
                    child: _HeroHeader(
                      avisoId: aviso.id,
                      title: aviso.titulo.isEmpty ? 'Aviso' : aviso.titulo,
                      statusText: statusText,
                      statusColor: statusColor,
                      createdText: 'Criado em $criadoEmTxt',
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppAnimations.fadeSlide(
                    index: 1,
                    child: _SectionCard(
                      title: 'Informações',
                      icon: Icons.info_outline,
                      child: Column(
                        children: [
                          _InfoRow(
                            icon: Icons.person_outline,
                            label: 'Autor',
                            value: aviso.autorNome.isEmpty
                                ? 'Não informado'
                                : aviso.autorNome,
                          ),
                          const SizedBox(height: 10),
                          _InfoRow(
                            icon: Icons.event_available_outlined,
                            label: 'Expiração',
                            value: expiracaoTxt,
                            valueColor: aviso.expiracao == null
                                ? Colors.grey.shade800
                                : (ativo
                                      ? Colors.grey.shade800
                                      : Colors.red.shade700),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppAnimations.fadeSlide(
                    index: 2,
                    child: _SectionCard(
                      title: 'Descrição',
                      icon: Icons.description_outlined,
                      child: Text(
                        aviso.descricao.trim().isEmpty
                            ? 'Sem descrição.'
                            : aviso.descricao.trim(),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SindicoOnly(
                    child: AppAnimations.fadeSlide(
                      index: 3,
                      child: _SectionCard(
                        title: 'Ações',
                        icon: Icons.flash_on_outlined,
                        child: Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.delete_outline_rounded),
                                label: const Text('Excluir aviso'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: () async {
                                  final ok = await _confirmarExclusao(context);
                                  if (ok != true) return;

                                  try {
                                    await AvisoService.excluirAviso(aviso.id);
                                    if (context.mounted) Navigator.pop(context);
                                  } catch (e) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Erro ao excluir: $e'),
                                      ),
                                    );
                                  }
                                },
                              ),
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest
                                    .withOpacity(0.6),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.black.withOpacity(0.05),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: Colors.orange.shade800,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'A exclusão remove o aviso para todos os moradores.',
                                      style: TextStyle(
                                        color: Colors.grey.shade800,
                                        height: 1.2,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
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
  }

  Future<bool?> _confirmarExclusao(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Excluir aviso?'),
        content: const Text('Tem certeza que deseja excluir este aviso?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  final String avisoId;
  final String title;
  final String statusText;
  final Color statusColor;
  final String createdText;

  const _HeroHeader({
    required this.avisoId,
    required this.title,
    required this.statusText,
    required this.statusColor,
    required this.createdText,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              _StatusPill(text: statusText, color: statusColor),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.schedule_outlined,
                size: 18,
                color: Colors.grey.shade700,
              ),
              const SizedBox(width: 8),
              Text(createdText, style: TextStyle(color: Colors.grey.shade700)),
              const Spacer(),
              SindicoOnly(
                child: StreamBuilder<int>(
                  stream: FirebaseFirestore.instance
                      .collection('avisos')
                      .doc(avisoId)
                      .collection('visualizacoes')
                      .snapshots()
                      .map((s) => s.size),
                  builder: (context, snapshot) {
                    final total = snapshot.data ?? 0;

                    return Row(
                      children: [
                        Icon(
                          Icons.remove_red_eye_outlined,
                          size: 18,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          total.toString(),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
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
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Colors.grey.shade700),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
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

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = valueColor ?? Colors.grey.shade800;

    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey.shade700),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(color: c, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
