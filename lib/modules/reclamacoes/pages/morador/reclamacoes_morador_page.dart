import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/reclamacoes/models/reclamacao_model.dart';
import 'package:projeto_condomin/modules/reclamacoes/pages/detalhe_reclamacao_page.dart';
import 'package:projeto_condomin/modules/reclamacoes/pages/morador/criar_reclamacao_page.dart';
import 'package:projeto_condomin/modules/reclamacoes/services/reclamacoes_service.dart';
import 'package:projeto_condomin/services/users_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';

import '../../../../shared/widgets/app_bar_padrao.dart';

class ReclamacoesMoradorPage extends StatefulWidget {
  final String userId;
  final String cond;

  const ReclamacoesMoradorPage({
    super.key,
    required this.userId,
    required this.cond,
  });

  @override
  State<ReclamacoesMoradorPage> createState() => _ReclamacoesMoradorPageState();
}

class _ReclamacoesMoradorPageState extends State<ReclamacoesMoradorPage> {
  final service = ReclamacoesService();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: UserService.buscarUsuarioAtual(),
      builder: (context, snapshotUser) {
        if (!snapshotUser.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final usuarioLogado = snapshotUser.data!;

        final podeCriar =
            usuarioLogado.role == 'morador' &&
            usuarioLogado.id == widget.userId;

        return Scaffold(
          appBar: AppBarPadrao(
            titulo: podeCriar ? 'Minhas Reclamações' : 'Reclamações',
          ),
          floatingActionButton: podeCriar
              ? AppAnimations.fadeSlide(
                  index: 0,
                  beginOffset: const Offset(0, 0.20),
                  child: FloatingActionButton(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CriarReclamacaoPage(),
                        ),
                      );
                    },
                    child: const Icon(Icons.add),
                  ),
                )
              : null,
          body: SafeArea(
            child: StreamBuilder<List<ReclamacaoModel>>(
              stream: service.listarReclamacoesPorMorador(
                moradorId: widget.userId,
                cond: widget.cond,
              ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return AppAnimations.switcher(
                    key: const ValueKey('erro'),
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6F7FB),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.black.withOpacity(0.06),
                          ),
                        ),
                        child: Text(
                          snapshot.error.toString(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return AppAnimations.switcher(
                    key: const ValueKey('loading'),
                    child: _loadingState(),
                  );
                }

                final reclamacoes = snapshot.data ?? [];

                if (reclamacoes.isEmpty) {
                  return AppAnimations.switcher(
                    key: const ValueKey('empty'),
                    child: _emptyState(podeCriar: podeCriar),
                  );
                }

                return AppAnimations.switcher(
                  key: ValueKey('lista_${reclamacoes.length}'),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
                    itemCount: reclamacoes.length,
                    itemBuilder: (_, i) => AppAnimations.fadeSlide(
                      index: i,
                      child: _cardReclamacao(reclamacoes[i]),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _loadingState() {
    return const Center(child: CircularProgressIndicator());
  }

  Widget _emptyState({required bool podeCriar}) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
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
              'Nenhuma reclamação registrada',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              podeCriar
                  ? 'Toque no botão + para criar sua primeira reclamação.'
                  : 'Quando houver reclamações, elas vão aparecer aqui.',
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

  Widget _cardReclamacao(ReclamacaoModel r) {
    final info = _statusInfo(r.status);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetalheReclamacaoPage(reclamacao: r),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: info.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(info.icon, color: info.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    maxLines: 1,
                    r.tipoExibicao,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    maxLines: 1,
                    'Bloco ${r.bloco ?? '-'} • Ap ${r.apartamento ?? '-'}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.black.withOpacity(0.55),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if ((r.local ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      maxLines: 1,
                      'Local: ${r.local}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.black.withOpacity(0.60),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    r.descricao,
                    maxLines: 1,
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
            const SizedBox(width: 10),
            _statusBadge(info),
          ],
        ),
      ),
    );
  }

  _StatusInfo _statusInfo(String status) {
    switch (status) {
      case 'aberta':
        return _StatusInfo(
          label: 'Aberta',
          color: Colors.orange,
          icon: Icons.schedule_rounded,
        );
      case 'em_analise':
        return _StatusInfo(
          label: 'Em análise',
          color: Colors.blue,
          icon: Icons.search_rounded,
        );
      case 'resolvida':
        return _StatusInfo(
          label: 'Resolvida',
          color: Colors.green,
          icon: Icons.verified_rounded,
        );
      default:
        return _StatusInfo(
          label: status,
          color: Colors.grey,
          icon: Icons.help_outline_rounded,
        );
    }
  }

  Widget _statusBadge(_StatusInfo info) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: info.color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        info.label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _StatusInfo {
  final String label;
  final Color color;
  final IconData icon;

  _StatusInfo({required this.label, required this.color, required this.icon});
}
