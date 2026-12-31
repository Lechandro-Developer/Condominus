import 'package:flutter/material.dart';
import 'package:projeto_condomin/models/users_model.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../../models/tipo_reclamacao_model.dart';
import '../../services/reclamacoes_service.dart';

class TiposReclamacaoPage extends StatefulWidget {
  final UsersModel sindico;

  const TiposReclamacaoPage({super.key, required this.sindico});

  @override
  State<TiposReclamacaoPage> createState() => _TiposReclamacaoPageState();
}

class _TiposReclamacaoPageState extends State<TiposReclamacaoPage> {
  final _tituloController = TextEditingController();
  final _service = ReclamacoesService();

  bool _salvando = false;

  @override
  void dispose() {
    _tituloController.dispose();
    super.dispose();
  }

  Future<void> _criarTipo() async {
    final titulo = _tituloController.text.trim();
    if (titulo.isEmpty) return;

    setState(() => _salvando = true);

    try {

      await _service.criarTipoReclamacao(
        titulo: titulo,
        sindico: widget.sindico,
      );

      _tituloController.clear();

    } catch (e) {

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
        ),
      );

    } finally {

      setState(() => _salvando = false);

    }
  }

  void _editarTipo(TipoReclamacaoModel tipo) {
    final controller = TextEditingController(text: tipo.titulo);

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Editar tipo'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: 'Nome do tipo',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final novoTitulo = controller.text.trim();
              if (novoTitulo.isEmpty) return;

              await _service.atualizarTipoReclamacao(
                tipoId: tipo.id,
                novoTitulo: novoTitulo,
                sindico: widget.sindico,
              );

              Navigator.pop(context);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  void _excluirTipo(TipoReclamacaoModel tipo) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Excluir tipo'),
        content: Text(
          'Deseja excluir o tipo "${tipo.titulo}"?\n\n'
          'Ele não ficará mais disponível para os moradores.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () async {
              await _service.excluirTipoReclamacao(tipo.id);
              Navigator.pop(context);
            },
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBarPadrao(titulo: 'Tipos de Reclamação'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Column(
            children: [
              AppAnimations.fadeSlide(index: 0, child: _cardCriar()),

              const SizedBox(height: 16),

              Expanded(
                child: StreamBuilder<List<TipoReclamacaoModel>>(
                  stream: _service.listarTiposPorCond(widget.sindico.cond),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return AppAnimations.switcher(
                        key: const ValueKey('loading'),
                        child: _loadingState(),
                      );
                    }

                    final tipos = snapshot.data ?? [];

                    if (tipos.isEmpty) {
                      return AppAnimations.switcher(
                        key: const ValueKey('empty'),
                        child: _emptyState(),
                      );
                    }

                    return AppAnimations.switcher(
                      key: ValueKey('lista_${tipos.length}'),
                      child: AppAnimations.animatedList(
                        padding: const EdgeInsets.only(top: 2, bottom: 10),
                        itemCount: tipos.length,
                        itemBuilder: (context, index) {
                          final tipo = tipos[index];
                          return _tileTipo(tipo, index);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cardCriar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// TITULO DO BLOCO
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.deepPurple.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.library_add_rounded,
                  color: Colors.deepPurple,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Cadastrar novo tipo de reclamação',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          /// CAMPO
          TextField(
            controller: _tituloController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _criarTipo(),
            decoration: InputDecoration(
              labelText: 'Nome do tipo',
              hintText: 'Ex.: Barulho, Vazamento, Garagem...',
              prefixIcon: const Icon(Icons.edit_note_rounded),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.black.withOpacity(0.12)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.black.withOpacity(0.10)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Colors.deepPurpleAccent, width: 1.6),
              ),
            ),
          ),

          const SizedBox(height: 12),

          /// BOTÃO CLARO
          SizedBox(
            width: double.infinity,
            height: 50,
            child: _salvando
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton.icon(
                    onPressed: _criarTipo,
                    icon: const Icon(Icons.add_box_rounded),
                    label: const Text(
                      'Criar tipo de reclamação',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6A5AE0),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                  ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.auto_fix_high_rounded),
              label: const Text(
                'Adicionar reclamações padrão',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              onPressed: () async {
                final tipos = await _service
                    .listarTiposPorCond(widget.sindico.cond)
                    .first;

                await _adicionarPadroes(tipos);
              },
            ),
          ),
          /// MICRO TEXTO
          Text(
            'Esse tipo ficará disponível para os moradores ao abrir uma reclamação.',
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.black.withOpacity(0.55),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadingState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F7FB),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            SizedBox(width: 12),
            Text(
              'Carregando tipos...',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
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
                color: Colors.orange.withOpacity(0.14),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.report_problem_rounded,
                size: 34,
                color: Colors.orange,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Nenhum tipo cadastrado',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              'Crie um tipo acima para os moradores escolherem ao reclamar.',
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

  Widget _tileTipo(TipoReclamacaoModel tipo, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.orange.withOpacity(0.14),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.report_problem_rounded,
              color: Colors.orange,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              tipo.titulo,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => _editarTipo(tipo),
          ),
          IconButton(
            tooltip: 'Excluir',
            icon: const Icon(Icons.delete_rounded, color: Colors.red),
            onPressed: () => _excluirTipo(tipo),
          ),
        ],
      ),
    );
  }
  Future<void> _adicionarPadroes(List<TipoReclamacaoModel> existentes) async {
    setState(() => _salvando = true);

    await _service.criarTiposPadraoReclamacao(
      sindico: widget.sindico,
    );

    setState(() => _salvando = false);
  }
}
