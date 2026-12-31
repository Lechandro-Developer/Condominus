import 'package:flutter/material.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../../../services/users_service.dart';
import '../models/enquete_model.dart';
import '../services/enquete_service.dart';

class DetalhesEnqueteMoradorPage extends StatefulWidget {
  final EnqueteModel enquete;

  const DetalhesEnqueteMoradorPage({super.key, required this.enquete});

  @override
  State<DetalhesEnqueteMoradorPage> createState() =>
      _DetalhesEnqueteMoradorPageState();
}

class _DetalhesEnqueteMoradorPageState
    extends State<DetalhesEnqueteMoradorPage> {
  String? minhaEscolha;
  bool carregando = false;

  @override
  void initState() {
    super.initState();
    _verificarVoto();
  }

  String _fmt(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  bool _isAberta(EnqueteModel enquete) {
    final agora = DateTime.now();
    return enquete.expiracao == null || enquete.expiracao!.isAfter(agora);
  }

  double _pct(int votos, int total) {
    if (total <= 0) return 0.0;
    return (votos / total).clamp(0.0, 1.0);
  }

  Future<void> _verificarVoto() async {
    final user = await UserService.buscarUsuarioAtual();
    if (!mounted || user == null) return;

    final votoDoc = await EnqueteService().getVotoUsuario(
      widget.enquete.id,
      user.id,
    );

    if (!mounted) return;
    if (votoDoc != null && votoDoc.opcaoId.trim().isNotEmpty) {
      setState(() => minhaEscolha = votoDoc.opcaoId);
    }
  }

  Future<void> _confirmarVoto(
    OpcaoEnquete opcao, {
    required bool aberta,
  }) async {
    if (!aberta) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Esta enquete está fechada.')),
      );
      return;
    }
    if (carregando) return;

    setState(() => carregando = true);

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirmar voto'),
        content: Text('Deseja confirmar sua escolha: "${opcao.texto}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmar != true) {
      if (!mounted) return;
      setState(() => carregando = false);
      return;
    }

    final user = await UserService.buscarUsuarioAtual();
    if (!mounted || user == null) return;

    try {
      await EnqueteService().votar(widget.enquete.id, opcao.id, user.id);

      if (!mounted) return;
      setState(() {
        minhaEscolha = opcao.id;
        carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => carregando = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao votar: $e')));
    }
  }

  Future<void> _alterarVoto() async {
    if (carregando) return;

    setState(() => carregando = true);

    try {
      final user = await UserService.buscarUsuarioAtual();
      if (!mounted || user == null) return;

      await EnqueteService().removerVoto(widget.enquete.id, user.id);

      if (!mounted) return;
      setState(() {
        minhaEscolha = null;
        carregando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Voto removido. Escolha novamente.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => carregando = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao remover voto: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBarPadrao(titleWidget: const Text('Enquete')),
      body: SafeArea(
        child: StreamBuilder<EnqueteModel>(
          stream: EnqueteService().streamEnquete(widget.enquete.id),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final enquete = snapshot.data!;
            final aberta = _isAberta(enquete);
            final jaVotei = minhaEscolha != null;

            final totalVotos = enquete.opcoes.fold<int>(
              0,
              (p, e) => p + e.votos,
            );
            final mostrarResultados = !aberta;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
              child: Column(
                children: [
                  _HeaderCard(
                    titulo: enquete.titulo,
                    descricao: enquete.descricao.trim().isEmpty
                        ? 'Sem descrição.'
                        : enquete.descricao,
                    expiracao: enquete.expiracao == null
                        ? null
                        : _fmt(enquete.expiracao!),
                    aberta: aberta,
                    jaVotei: jaVotei,
                    totalVotos: totalVotos,
                  ),
                  const SizedBox(height: 14),

                  _SectionCard(
                    title: mostrarResultados ? 'Resultados' : 'Alternativas',
                    icon: mostrarResultados
                        ? Icons.bar_chart_rounded
                        : Icons.how_to_vote_rounded,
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
                            final selecionada = minhaEscolha == o.id;

                            final desabilitada =
                                (!aberta) ||
                                carregando ||
                                (minhaEscolha != null && !selecionada);

                            final pct = _pct(o.votos, totalVotos);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _OptionTile(
                                texto: o.texto,
                                marcada: selecionada,
                                desabilitada: desabilitada,
                                carregando: carregando && selecionada,
                                aberta: aberta,
                                jaVotei: jaVotei,

                                mostrarResultados: mostrarResultados,
                                votos: o.votos,
                                totalVotos: totalVotos,
                                percentual: pct,

                                onTap: () => _confirmarVoto(o, aberta: aberta),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            );
          },
        ),
      ),

      bottomNavigationBar: SafeArea(
        child: StreamBuilder<EnqueteModel>(
          stream: EnqueteService().streamEnquete(widget.enquete.id),
          builder: (context, snap) {
            final aberta = snap.hasData ? _isAberta(snap.data!) : true;

            return Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 14,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: (!aberta || minhaEscolha == null || carregando)
                      ? null
                      : _alterarVoto,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text(
                    'Alterar voto',
                    style: TextStyle(fontWeight: FontWeight.w800),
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

class _HeaderCard extends StatelessWidget {
  final String titulo;
  final String descricao;
  final String? expiracao;
  final bool aberta;
  final bool jaVotei;

  final int totalVotos;

  const _HeaderCard({
    required this.titulo,
    required this.descricao,
    required this.expiracao,
    required this.aberta,
    required this.jaVotei,
    required this.totalVotos,
  });

  @override
  Widget build(BuildContext context) {
    final statusLabel = aberta ? 'Aberta' : 'Fechada';
    final statusColor = aberta ? Colors.green : Colors.red;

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
                      descricao,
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
                icon: Icons.circle,
                iconColor: statusColor,
                label: 'Status',
                value: statusLabel,
              ),
              if (expiracao != null)
                _Pill(
                  icon: Icons.event_rounded,
                  iconColor: Colors.deepPurple,
                  label: 'Expira em',
                  value: expiracao!,
                ),

              if (!aberta)
                _Pill(
                  icon: Icons.groups_rounded,
                  iconColor: Colors.deepPurple,
                  label: 'Votos',
                  value: totalVotos.toString(),
                ),

              if (jaVotei)
                const _Pill(
                  icon: Icons.verified_rounded,
                  iconColor: Colors.deepPurple,
                  label: 'Seu voto',
                  value: 'Registrado',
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
  final Color iconColor;
  final String label;
  final String value;

  const _Pill({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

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
          Icon(icon, size: 18, color: iconColor),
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

class _OptionTile extends StatelessWidget {
  final String texto;
  final bool marcada;
  final bool desabilitada;
  final bool carregando;

  final bool aberta;
  final bool jaVotei;

  final bool mostrarResultados;
  final int votos;
  final int totalVotos;
  final double percentual;

  final VoidCallback onTap;

  const _OptionTile({
    required this.texto,
    required this.marcada,
    required this.desabilitada,
    required this.carregando,
    required this.aberta,
    required this.jaVotei,
    required this.mostrarResultados,
    required this.votos,
    required this.totalVotos,
    required this.percentual,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = texto.trim().isEmpty ? 'Opção sem texto' : texto.trim();

    final borderColor = marcada
        ? Colors.deepPurple.withOpacity(0.35)
        : Colors.black.withOpacity(0.07);

    final bg = marcada ? Colors.deepPurple.withOpacity(0.06) : Colors.white;

    final titleColor = desabilitada
        ? Colors.black.withOpacity(0.45)
        : Colors.black.withOpacity(0.88);

    final subtitleColor = Colors.black.withOpacity(0.55);

    final podeVotar = aberta && !jaVotei && !desabilitada && !carregando;

    final pct = percentual.clamp(0.0, 1.0);
    final pctLabel = (pct * 100).toStringAsFixed(1);

    return Material(
      color: bg,
      elevation: 0,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: desabilitada ? null : onTap,
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: marcada
                          ? Colors.deepPurple.withOpacity(0.14)
                          : const Color(0xFFF6F7FB),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: marcada
                            ? Colors.deepPurple.withOpacity(0.24)
                            : Colors.black.withOpacity(0.06),
                      ),
                    ),
                    child: Icon(
                      marcada ? Icons.check_rounded : Icons.how_to_vote_rounded,
                      color: marcada
                          ? Colors.deepPurple
                          : Colors.black.withOpacity(0.55),
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          !aberta
                              ? 'Enquete encerrada'
                              : marcada
                              ? 'Seu voto está registrado'
                              : jaVotei
                              ? 'Você já votou (use “Alterar voto”)'
                              : 'Escolha sua opção',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.15,
                            color: subtitleColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 12),

                  if (carregando && marcada)
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 3),
                    )
                  else if (marcada)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.deepPurple.withOpacity(0.18),
                        ),
                      ),
                      child: const Text(
                        'Seu voto',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          color: Colors.deepPurple,
                        ),
                      ),
                    )
                  else if (!mostrarResultados)
                    SizedBox(
                      height: 36,
                      child: OutlinedButton.icon(
                        onPressed: podeVotar ? onTap : null,
                        icon: const Icon(Icons.how_to_vote_rounded, size: 18),
                        label: const Text(
                          'Votar',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.deepPurple,
                          side: BorderSide(
                            color: Colors.deepPurple.withOpacity(0.25),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                    ),
                ],
              ),

              if (mostrarResultados) ...[
                const SizedBox(height: 12),

                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final w = c.maxWidth;
                      final fill = (w * pct).clamp(0.0, w);
                      return Stack(
                        children: [
                          Container(
                            height: 12,
                            width: w,
                            color: Colors.black.withOpacity(0.08),
                          ),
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

                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      '$pctLabel%',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '• $votos voto(s)',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: Colors.black.withOpacity(0.60),
                      ),
                    ),
                    const Spacer(),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
