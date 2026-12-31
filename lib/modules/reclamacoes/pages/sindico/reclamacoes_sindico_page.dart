import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/reclamacoes/models/reclamacao_model.dart';
import 'package:projeto_condomin/modules/reclamacoes/models/tipo_reclamacao_model.dart';
import 'package:projeto_condomin/modules/reclamacoes/pages/detalhe_reclamacao_page.dart';
import 'package:projeto_condomin/modules/reclamacoes/pages/sindico/criar_tipos_reclamacao_page.dart';
import 'package:projeto_condomin/services/users_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';

import '../../../../shared/widgets/app_bar_padrao.dart';
import '../../services/reclamacoes_service.dart';

class ReclamacoesSindicoPage extends StatefulWidget {
  const ReclamacoesSindicoPage({super.key});

  @override
  State<ReclamacoesSindicoPage> createState() => _ReclamacoesSindicoPageState();
}

class _ReclamacoesSindicoPageState extends State<ReclamacoesSindicoPage> {
  final service = ReclamacoesService();

  String filtroSelecionado = 'Abertas';

  Color _statusColor(String status) {
    switch (status) {
      case 'aberta':
        return Colors.orange;
      case 'em_analise':
        return Colors.blue;
      case 'resolvida':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'aberta':
        return Icons.schedule_rounded;
      case 'em_analise':
        return Icons.search_rounded;
      case 'resolvida':
        return Icons.verified_rounded;
      default:
        return Icons.help_outline_rounded;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'aberta':
        return 'Aberta';
      case 'em_analise':
        return 'Em análise';
      case 'resolvida':
        return 'Resolvida';
      default:
        return status;
    }
  }

  String? _statusFiltroFirestore() {
    switch (filtroSelecionado) {
      case 'Abertas':
        return 'aberta';
      case 'Em análise':
        return 'em_analise';
      case 'Resolvidas':
        return 'resolvida';
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBarPadrao(titulo: 'Reclamações'),
      body: SafeArea(
        child: FutureBuilder(
          future: UserService.buscarUsuarioAtual(),
          builder: (context, snapshotUser) {
            if (!snapshotUser.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final sindico = snapshotUser.data!;

            return Column(
              children: [
                StreamBuilder<List<TipoReclamacaoModel>>(
                  stream: service.listarTiposPorCond(sindico.cond),
                  builder: (context, snapshot) {
                    final contador = snapshot.data?.length ?? 0;

                    return AppAnimations.fadeSlide(
                      index: 0,
                      child: _cardTipos(
                        contador: contador,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  TiposReclamacaoPage(sindico: sindico),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: _filtros(),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: StreamBuilder<List<ReclamacaoModel>>(
                    stream: service.listarReclamacoesSindico(
                      cond: sindico.cond,
                      status: _statusFiltroFirestore(),
                    ),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final reclamacoes = snapshot.data ?? [];

                      if (reclamacoes.isEmpty) {
                        return _emptyState();
                      }

                      return AppAnimations.animatedList(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 16),
                        itemCount: reclamacoes.length,
                        itemBuilder: (_, i) {
                          final r = reclamacoes[i];

                          return AppAnimations.fadeSlide(
                            index: i,
                            child: _cardReclamacao(
                              reclamacao: r,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        DetalheReclamacaoPage(reclamacao: r),
                                  ),
                                );
                              },
                              onStatusChange: (status) {
                                service.atualizarStatus(
                                  reclamacaoId: r.id,
                                  status: status,
                                );
                              },
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _cardTipos({required int contador, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6A5AE0), Color(0xFFA452BA)],
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.10),
              blurRadius: 14,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.report_problem_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tipos de reclamação',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Gerencie os tipos disponíveis',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Toque para gerenciar',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                contador.toString(),
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1B3A57),
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filtros() {
    final filtros = ['Abertas', 'Em análise', 'Resolvidas'];

    return SizedBox(
      height: 44,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemBuilder: (_, i) {
          final label = filtros[i];
          final ativo = filtroSelecionado == label;

          return GestureDetector(
            onTap: () => setState(() => filtroSelecionado = label),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: ativo ? Colors.deepPurple : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: ativo
                      ? Colors.deepPurple
                      : Colors.black.withOpacity(0.08),
                ),
              ),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    color: ativo ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemCount: filtros.length,
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 18),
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
                color: Colors.deepPurple.withOpacity(0.10),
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
              'Nenhuma reclamação por aqui',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              'Quando surgir uma reclamação, ela vai aparecer nesta lista.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.black54,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardReclamacao({
    required ReclamacaoModel reclamacao,
    required VoidCallback onTap,
    required void Function(String status) onStatusChange,
  }) {
    final status = reclamacao.status;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        onTap: onTap,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _statusColor(status).withOpacity(0.15),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            _statusIcon(status),
            color: _statusColor(status),
            size: 24,
          ),
        ),
        title: Text(
          maxLines: 1,
          reclamacao.tipoExibicao,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                maxLines: 1,
                'Bloco ${reclamacao.bloco ?? '-'} • Ap ${reclamacao.apartamento ?? '-'}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Colors.black.withOpacity(0.55),
                  fontWeight: FontWeight.w700,
                ),
              ),
              if ((reclamacao.local ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  maxLines: 1,
                  'Local: ${reclamacao.local}',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.black.withOpacity(0.55),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                reclamacao.descricao,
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
        trailing: PopupMenuButton<String>(
          onSelected: onStatusChange,
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'em_analise', child: Text('Em análise')),
            PopupMenuItem(value: 'resolvida', child: Text('Resolvida')),
          ],
          child: _statusBadge(status),
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: _statusColor(status),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white,
            size: 18,
          ),
          const SizedBox(width: 2),
          Text(
            _statusLabel(status),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
