import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/achados_perdidos/pages/visualizar_imagem_page.dart';

import '../../../shared/widgets/app_animations.dart';
import '../../../shared/widgets/app_bar_padrao.dart';
import '../models/achado_model.dart';
import '../services/achados_service.dart';
import '../widgets/status_badge.dart';

class DetalhesAchadoPage extends StatelessWidget {
  final String cond;
  final AchadoModel item;
  final bool podeGerenciar;

  const DetalhesAchadoPage({
    super.key,
    required this.cond,
    required this.item,
    required this.podeGerenciar,
  });

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: const AppBarPadrao(titulo: 'Detalhes'),
      body: AppAnimations.fadeSlide(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            children: [
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (item.imagemUrl == null) return;

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VisualizarImagemPage(
                              imageUrl: item.imagemUrl!,
                              heroTag: item.id, nome: '',
                            ),
                          ),
                        );
                      },
                      child: Hero(
                        tag: item.id,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            height: 190,
                            width: double.infinity,
                            color: Colors.deepPurple.withOpacity(0.05),
                            child: item.imagemUrl == null
                                ? Center(
                                    child: Icon(
                                      Icons.inventory_2_rounded,
                                      size: 54,
                                      color: Colors.deepPurple.withOpacity(
                                        0.35,
                                      ),
                                    ),
                                  )
                                : Image.network(
                                    item.imagemUrl!,
                                    fit: BoxFit.contain,
                                  ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),
                    Text(
                      item.titulo,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    StatusBadge(status: item.status),
                    const SizedBox(height: 14),
                    _infoRow(Icons.place_rounded, item.local),
                    const SizedBox(height: 8),
                    _infoRow(
                      Icons.schedule_rounded,
                      'Registrado em ${df.format(item.criadoEm)}',
                    ),
                    if (item.status == 'entregue') ...[
                      const SizedBox(height: 8),
                      _infoRow(
                        Icons.person_rounded,
                        'Entregue para: ${item.entreguePara ?? '-'}',
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      item.descricao,
                      style: TextStyle(
                        color: Colors.black.withOpacity(0.70),
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Morador: botão "é meu"
              if (!podeGerenciar && item.status == 'encontrado')
                _card(
                  child: SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () => _dialogReivindicar(context),
                      icon: const Icon(Icons.report_gmailerrorred_rounded),
                      label: const Text(
                        'Esse item é meu',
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
                  ),
                ),

              // Síndico/Porteiro: ações
              if (podeGerenciar) ...[
                _card(
                  child: Column(
                    children: [
                      _action(
                        context,
                        icon: Icons.inventory_2_rounded,
                        title: 'Marcar como perdido',
                        subtitle: 'Volta o item para a lista de disponíveis',
                        onTap: () => AchadosService.atualizarStatus(
                          cond: cond,
                          achadoId: item.id,
                          status: 'encontrado',
                        ).then((_) => Navigator.pop(context)),
                      ),
                      const Divider(height: 18),
                      _action(
                        context,
                        icon: Icons.verified_rounded,
                        title: 'Marcar como devolvido',
                        subtitle:
                            'Registra entrega e opcionalmente o nome de quem pegou',
                        onTap: () => _dialogEntregar(context),
                      ),
                      const Divider(height: 18),
                      _action(
                        context,
                        icon: Icons.archive_rounded,
                        title: 'Arquivar',
                        subtitle: 'Item sai da lista principal',
                        onTap: () => AchadosService.atualizarStatus(
                          cond: cond,
                          achadoId: item.id,
                          status: 'arquivado',
                        ).then((_) => Navigator.pop(context)),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.07)),
        boxShadow: [
          BoxShadow(
            blurRadius: 18,
            offset: const Offset(0, 8),
            color: Colors.black.withOpacity(0.05),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.black.withOpacity(0.6)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.black.withOpacity(0.72),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _action(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.deepPurple.withOpacity(0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Colors.deepPurple, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.black.withOpacity(0.65),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.black.withOpacity(0.45),
            ),
          ],
        ),
      ),
    );
  }

  void _dialogReivindicar(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Esse item é meu'),
        content: const Text(
          'Procure a portaria/síndico e informe os detalhes do item para retirar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Ok'),
          ),
        ],
      ),
    );
  }

  void _dialogEntregar(BuildContext context) {
    final ctrl = TextEditingController(text: item.entreguePara ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Marcar como entregue'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'Entregue para (opcional)',
            prefixIcon: Icon(Icons.person_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              await AchadosService.atualizarStatus(
                cond: cond,
                achadoId: item.id,
                status: 'entregue',
                entreguePara: ctrl.text,
              );
              if (context.mounted) Navigator.pop(context); // fecha dialog
              if (context.mounted) Navigator.pop(context); // volta detalhes
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'Confirmar',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}
