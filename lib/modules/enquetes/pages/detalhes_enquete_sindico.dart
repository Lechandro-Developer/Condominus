import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../models/enquete_model.dart';

class DetalhesEnqueteSindicoPage extends StatelessWidget {
  final EnqueteModel enquete;

  const DetalhesEnqueteSindicoPage({super.key, required this.enquete});

  String _fmt(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final totalVotos = enquete.opcoes.fold<int>(
      0,
      (prev, element) => prev + element.votos,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBarPadrao(titleWidget: const Text('Detalhes da Enquete')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            children: [
              _HeaderCard(
                titulo: enquete.titulo,
                descricao: enquete.descricao,
                expiracao: enquete.expiracao == null
                    ? null
                    : _fmt(enquete.expiracao!),
                totalVotos: totalVotos,
              ),
              const SizedBox(height: 14),
              _SectionCard(
                title: 'Resultados',
                icon: Icons.bar_chart_rounded,
                child: Column(
                  children: [
                    if (enquete.opcoes.isEmpty)
                      Text(
                        'Sem opções cadastradas.',
                        style: TextStyle(
                          color: Colors.black.withOpacity(0.55),
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    else
                      ...enquete.opcoes.map((o) {
                        final pct = totalVotos == 0
                            ? 0.0
                            : (o.votos / totalVotos);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _OptionBar(
                            texto: o.texto,
                            votos: o.votos,
                            percentual: pct,
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final String titulo;
  final String descricao;
  final String? expiracao;
  final int totalVotos;

  const _HeaderCard({
    required this.titulo,
    required this.descricao,
    required this.expiracao,
    required this.totalVotos,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.deepPurple.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.deepPurple.withOpacity(0.18),
                  ),
                ),
                child: const Icon(
                  Icons.how_to_vote_rounded,
                  color: Colors.deepPurple,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      descricao.trim().isEmpty ? 'Sem descrição.' : descricao,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black.withOpacity(0.60),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _Pill(
                icon: Icons.groups_rounded,
                label: 'Total de votos',
                value: totalVotos.toString(),
              ),
              if (expiracao != null)
                _Pill(
                  icon: Icons.event_rounded,
                  label: 'Expira em',
                  value: expiracao!,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _Pill({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: Colors.deepPurple),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.black.withOpacity(0.55),
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900),
          ),
        ],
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.deepPurple),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _OptionBar extends StatelessWidget {
  final String texto;
  final int votos;
  final double percentual;

  const _OptionBar({
    required this.texto,
    required this.votos,
    required this.percentual,
  });

  @override
  Widget build(BuildContext context) {
    final pct = percentual.clamp(0.0, 1.0);
    final pctLabel = (pct * 100).toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            texto.trim().isEmpty ? 'Opção sem texto' : texto,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth;
                final fill = math.max(8.0, w * pct);
                return Stack(
                  children: [
                    Container(height: 12, width: w, color: Colors.black12),
                    Container(
                      height: 12,
                      width: fill,
                      color: Colors.deepPurple,
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$votos voto(s) • $pctLabel%',
            style: TextStyle(
              fontSize: 13,
              color: Colors.black.withOpacity(0.60),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
