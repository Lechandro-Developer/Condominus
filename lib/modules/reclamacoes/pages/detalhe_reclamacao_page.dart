import 'package:flutter/material.dart';

import '../../../services/users_service.dart';
import '../../../shared/widgets/app_animations.dart';
import '../../../shared/widgets/app_bar_padrao.dart';
import '../models/reclamacao_model.dart';
import '../services/reclamacoes_service.dart';

class DetalheReclamacaoPage extends StatefulWidget {
  final ReclamacaoModel reclamacao;

  const DetalheReclamacaoPage({super.key, required this.reclamacao});

  @override
  State<DetalheReclamacaoPage> createState() => _DetalheReclamacaoPageState();
}

class _DetalheReclamacaoPageState extends State<DetalheReclamacaoPage> {
  final _service = ReclamacoesService();

  late String _statusAtual;
  bool _atualizandoStatus = false;

  @override
  void initState() {
    super.initState();
    _statusAtual = widget.reclamacao.status;
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'aberta':
        return const Color(0xFFFF9800);
      case 'em_analise':
        return const Color(0xFF2196F3);
      case 'resolvida':
        return const Color(0xFF4CAF50);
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

  String? _tryGetMoradorLabel() {
    final nome = widget.reclamacao.moradorNome.trim();
    if (nome.isNotEmpty) return nome;
    if (widget.reclamacao.moradorId.trim().isNotEmpty) {
      return 'ID: ${widget.reclamacao.moradorId.trim()}';
    }
    return null;
  }

  String _formatDateTime(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} ${two(dt.hour)}:${two(dt.minute)}';
  }

  Future<void> _alterarStatus(String novoStatus) async {
    if (_atualizandoStatus || _statusAtual == novoStatus) return;

    setState(() => _atualizandoStatus = true);

    try {
      await _service.atualizarStatus(
        reclamacaoId: widget.reclamacao.id,
        status: novoStatus,
      );

      if (!mounted) return;

      setState(() => _statusAtual = novoStatus);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status atualizado com sucesso.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() => _atualizandoStatus = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final criadoEm = widget.reclamacao.criadoEm?.toDate();
    final moradorLabel = _tryGetMoradorLabel();
    final statusColor = _statusColor(_statusAtual);

    return Scaffold(
      appBar: const AppBarPadrao(titulo: 'Detalhe da Reclamação'),
      backgroundColor: const Color(0xFFF6F7FB),
      body: SafeArea(
        child: FutureBuilder(
          future: UserService.buscarUsuarioAtual(),
          builder: (context, snapshotUser) {
            if (!snapshotUser.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final user = snapshotUser.data!;
            final bool ehSindico = user.role == 'sindico';

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: AppAnimations.fadeSlide(
                index: 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [statusColor.withOpacity(0.12), Colors.white],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: statusColor.withOpacity(0.12),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 18,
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
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: statusColor.withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Icon(
                                  _statusIcon(_statusAtual),
                                  color: statusColor,
                                  size: 30,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.reclamacao.tipoExibicao,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        height: 1.1,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: statusColor,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        _statusLabel(_statusAtual),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    _secao(
                      titulo: 'Informações',
                      child: Column(
                        children: [
                          _linhaInfo(
                            icon: Icons.person_rounded,
                            titulo: 'Morador',
                            valor: moradorLabel ?? '-',
                          ),
                          _divisor(),
                          _linhaInfo(
                            icon: Icons.apartment_rounded,
                            titulo: 'Unidade',
                            valor:
                                'Bloco ${widget.reclamacao.bloco ?? '-'} • Ap ${widget.reclamacao.apartamento ?? '-'}',
                          ),
                          if ((widget.reclamacao.local ?? '')
                              .trim()
                              .isNotEmpty) ...[
                            _divisor(),
                            _linhaInfo(
                              icon: Icons.place_rounded,
                              titulo: 'Local',
                              valor: widget.reclamacao.local!,
                            ),
                          ],
                          if ((widget.reclamacao.horario ?? '')
                              .trim()
                              .isNotEmpty) ...[
                            _divisor(),
                            _linhaInfo(
                              icon: Icons.access_time_rounded,
                              titulo: 'Horário',
                              valor: widget.reclamacao.horario!,
                            ),
                          ],
                          if ((widget.reclamacao.recorrencia ?? '')
                              .trim()
                              .isNotEmpty) ...[
                            _divisor(),
                            _linhaInfo(
                              icon: Icons.repeat_rounded,
                              titulo: 'Recorrência',
                              valor: widget.reclamacao.recorrencia!,
                            ),
                          ],
                          if (criadoEm != null) ...[
                            _divisor(),
                            _linhaInfo(
                              icon: Icons.calendar_today_rounded,
                              titulo: 'Criada em',
                              valor: _formatDateTime(criadoEm),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    _secao(
                      titulo: 'Descrição da reclamação',
                      child: Text(
                        widget.reclamacao.descricao.isEmpty
                            ? '-'
                            : widget.reclamacao.descricao,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          height: 1.45,
                          color: Color(0xFF2B2B2B),
                        ),
                      ),
                    ),

                    if (ehSindico) ...[
                      const SizedBox(height: 16),
                      _secao(
                        titulo: 'Atualizar status',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _statusActionButton(
                              label: 'Marcar como aberta',
                              status: 'aberta',
                            ),
                            const SizedBox(height: 10),
                            _statusActionButton(
                              label: 'Marcar em análise',
                              status: 'em_analise',
                            ),
                            const SizedBox(height: 10),
                            _statusActionButton(
                              label: 'Marcar como resolvida',
                              status: 'resolvida',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _secao({required String titulo, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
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
          Text(
            titulo,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _linhaInfo({
    required IconData icon,
    required String titulo,
    required String valor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.deepPurple.withOpacity(0.10),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Colors.deepPurple, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Colors.black.withOpacity(0.52),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                valor,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _divisor() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Divider(
        height: 1,
        thickness: 1,
        color: Colors.black.withOpacity(0.05),
      ),
    );
  }

  Widget _statusActionButton({required String label, required String status}) {
    final ativo = _statusAtual == status;
    final color = _statusColor(status);

    return SizedBox(
      height: 50,
      child: ElevatedButton.icon(
        onPressed: _atualizandoStatus ? null : () => _alterarStatus(status),
        icon: _atualizandoStatus && ativo
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              )
            : Icon(_statusIcon(status), size: 20),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: ativo ? color : color.withOpacity(0.10),
          foregroundColor: ativo ? Colors.white : color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: BorderSide(color: ativo ? color : color.withOpacity(0.20)),
        ),
      ),
    );
  }
}
