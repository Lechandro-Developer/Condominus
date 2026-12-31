import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/assembleias/pages/detalhes_assembleia_page.dart';
import 'package:projeto_condomin/modules/avisos/pages/detalhes_aviso_page.dart';
import 'package:projeto_condomin/modules/correspondencias/models/correspondencia_model.dart';
import 'package:projeto_condomin/modules/correspondencias/pages/detalhes_correspondencia_page.dart';
import 'package:projeto_condomin/modules/enquetes/models/enquete_model.dart';
import 'package:projeto_condomin/modules/enquetes/pages/detalhes_enquete_morador.dart';
import 'package:projeto_condomin/modules/manutencoes/pages/manutencao_detalhes_page.dart';
import 'package:projeto_condomin/modules/manutencoes/pages/manutencoes_sindico_page.dart';
import 'package:projeto_condomin/modules/notificacoes/models/notificacao_model.dart';
import 'package:projeto_condomin/modules/notificacoes/services/notificacoes_service.dart';
import 'package:projeto_condomin/modules/reclamacoes/models/reclamacao_model.dart';
import 'package:projeto_condomin/modules/reclamacoes/pages/detalhe_reclamacao_page.dart';
import 'package:projeto_condomin/modules/reservas/pages/reservas_page.dart';
import 'package:projeto_condomin/services/users_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class NotificacoesPage extends StatefulWidget {
  const NotificacoesPage({super.key});

  @override
  State<NotificacoesPage> createState() => _NotificacoesPageState();
}

class _NotificacoesPageState extends State<NotificacoesPage> {
  bool _marcandoVista = false;
  bool _fazendoAcao = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      setState(() => _marcandoVista = true);
      try {
        await NotificacoesService.marcarTodasComoVistaAoAbrir();
      } finally {
        if (mounted) setState(() => _marcandoVista = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final roxo = Colors.deepPurple;

    return Scaffold(
      appBar: const AppBarPadrao(titulo: 'Notificações'),
      body: StreamBuilder<List<NotificacaoModel>>(
        stream: NotificacoesService.streamUltimas(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final list = snap.data ?? [];
          final novas = list.where((n) => !n.lida).toList();
          final lidas = list.where((n) => n.lida).toList();

          final bool temAlgoNaTela = list.isNotEmpty;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
            children: [
              if (_marcandoVista)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Atualizando...',
                    style: TextStyle(
                      color: Colors.black.withOpacity(0.55),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),

              _acoesTopo(
                roxo: roxo,
                desabilitar: _fazendoAcao,
                temNovas: novas.isNotEmpty,
                temAlgoNaTela: temAlgoNaTela,
              ),
              const SizedBox(height: 16),

              if (!temAlgoNaTela)
                const Center(child: Text('Nenhuma notificação'))
              else ...[
                if (novas.isNotEmpty) ...[
                  _header('Novas', roxo),
                  const SizedBox(height: 10),
                  ...novas.map((n) => _card(context, n, isNova: true)),
                  const SizedBox(height: 16),
                ],
                if (lidas.isNotEmpty) ...[
                  _header('Anteriores', roxo),
                  const SizedBox(height: 10),
                  ...lidas.map((n) => _card(context, n, isNova: false)),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _acoesTopo({
    required Color roxo,
    required bool desabilitar,
    required bool temNovas,
    required bool temAlgoNaTela,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: roxo.withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: (desabilitar || !temNovas)
                  ? null
                  : _marcarTodasComoLidas,
              icon: desabilitar
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.done_all_rounded),
              label: const Text('Marcar como lidas'),
              style: OutlinedButton.styleFrom(
                foregroundColor: roxo,
                side: BorderSide(color: roxo.withOpacity(0.35)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: desabilitar ? null : _confirmarLimparTudo,
              icon: desabilitar
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline_rounded),
              label: const Text('Limpar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: roxo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _marcarTodasComoLidas() async {
    if (!mounted) return;
    setState(() => _fazendoAcao = true);
    try {
      await NotificacoesService.marcarTodasComoLidas();
      if (!mounted) return;
      ScaffoldMessenger.of(context);
    } finally {
      if (mounted) setState(() => _fazendoAcao = false);
    }
  }

  Future<void> _confirmarLimparTudo() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Limpar notificações?'),
          content: const Text(
            'Isso vai apagar todas as suas notificações. Essa ação não pode ser desfeita.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Limpar'),
            ),
          ],
        );
      },
    );

    if (ok != true) return;

    if (!mounted) return;
    setState(() => _fazendoAcao = true);
    try {
      await NotificacoesService.limparTodas();
      if (!mounted) return;
      ScaffoldMessenger.of(context);
    } finally {
      if (mounted) setState(() => _fazendoAcao = false);
    }
  }

  Widget _header(String text, Color roxo) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w900,
        color: Colors.black.withOpacity(0.70),
      ),
    );
  }

  Widget _card(
    BuildContext context,
    NotificacaoModel n, {
    required bool isNova,
  }) {
    final roxo = Colors.deepPurple;

    final Color bg = isNova ? const Color(0xFFEFE6FF) : Colors.white;
    final Color iconColor = isNova ? roxo : roxo.withOpacity(0.75);
    final FontWeight titleWeight = isNova ? FontWeight.w900 : FontWeight.w800;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: bg,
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
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: roxo.withOpacity(0.10),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(_getIconePorTipo(n), color: iconColor),
        ),
        title: Text(
          n.titulo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontWeight: titleWeight),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            n.descricao,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        trailing: isNova
            ? Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(999),
                ),
              )
            : null,
        onTap: () async {
          if (isNova) {
            await NotificacoesService.marcarComoLida(n.id);
          }
          if (!mounted) return;
          await _abrirPagina(context, n);
        },
      ),
    );
  }

  Future<void> _abrirPagina(BuildContext context, NotificacaoModel n) async {
    final refId = (n.refId ?? '').trim();

    if (n.tipo == 'aviso' && refId.isNotEmpty) {
      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => DetalhesAvisoPage(avisoId: refId)),
      );
      return;
    }

    if (n.tipo == 'assembleia' && refId.isNotEmpty) {
      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DetalhesAssembleiaPage(assembleiaId: refId),
        ),
      );
      return;
    }

    if (n.tipo == 'manutencao') {
      final usuario = await UserService.buscarUsuarioAtual();
      final isSindico =
          (usuario?.role ?? '').toString().trim().toLowerCase() == 'sindico';

      if (!mounted) return;

      if (refId.isNotEmpty) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ManutencaoDetalhesPage(
              manutencaoId: refId,
              isSindico: isSindico,
            ),
          ),
        );
      } else {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ManutencoesSindicoPage()),
        );
      }
      return;
    }

    if (n.tipo == 'correspondencia' && refId.isNotEmpty) {
      final doc = await FirebaseFirestore.instance
          .collection('correspondencias')
          .doc(refId)
          .get();
      if (!doc.exists) return;

      final correspondencia = CorrespondenciaModel.fromFirestore(doc);
      final usuario = await UserService.buscarUsuarioAtual();
      if (!mounted || usuario == null) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DetalhesCorrespondenciaPage(
            correspondencia: correspondencia,
            usuarioLogado: usuario,
          ),
        ),
      );
      return;
    }

    if (n.tipo == 'enquete' && refId.isNotEmpty) {
      final doc = await FirebaseFirestore.instance
          .collection('enquetes')
          .doc(refId)
          .get();
      if (!doc.exists) return;

      final enquete = EnqueteModel.fromFirestore(doc);
      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DetalhesEnqueteMoradorPage(enquete: enquete),
        ),
      );
      return;
    }

    if (n.tipo == 'reclamacao' && refId.isNotEmpty) {
      final doc = await FirebaseFirestore.instance
          .collection('reclamacoes')
          .doc(refId)
          .get();
      if (!doc.exists) return;

      final reclamacao = ReclamacaoModel.fromFirestore(doc);
      if (!mounted) return;

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DetalheReclamacaoPage(reclamacao: reclamacao),
        ),
      );
      return;
    }

    if (n.tipo == 'reserva') {
      if (!mounted) return;

      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const ReservasPage()));
      return;
    }
  }

  IconData _getIconePorTipo(NotificacaoModel n) {
    switch (n.tipo) {
      case 'aviso':
        return Icons.campaign;
      case 'manutencao':
        return Icons.build;
      case 'correspondencia':
        return Icons.inventory_2;
      case 'enquete':
        return Icons.poll;
      case 'reclamacao':
        return Icons.report_problem;
      default:
        return Icons.notifications;
    }
  }
}
