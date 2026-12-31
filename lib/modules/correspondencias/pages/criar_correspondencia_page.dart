import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/models/users_model.dart';
import 'package:projeto_condomin/modules/correspondencias/models/correspondencia_model.dart';
import 'package:projeto_condomin/modules/correspondencias/services/correspondencia_service.dart';
import 'package:projeto_condomin/services/users_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class CriarCorrespondenciaPage extends StatefulWidget {
  const CriarCorrespondenciaPage({super.key});

  @override
  State<CriarCorrespondenciaPage> createState() =>
      _CriarCorrespondenciaPageState();
}

class _CriarCorrespondenciaPageState extends State<CriarCorrespondenciaPage> {
  final _descricaoController = TextEditingController();

  final TextEditingController _autoController = TextEditingController();
  final FocusNode _autoFocusNode = FocusNode();

  final TextEditingController _aptoController = TextEditingController();

  final _correspondenciasService = CorrespondenciasService();

  UsersModel? moradorSelecionado;
  UsersModel? usuarioLogado;

  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _carregarUsuario();
  }

  Future<void> _carregarUsuario() async {
    final user = await UserService.buscarUsuarioAtual();
    if (!mounted) return;
    setState(() => usuarioLogado = user);
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _autoController.dispose();
    _autoFocusNode.dispose();
    _aptoController.dispose();
    super.dispose();
  }

  InputDecoration _inputDeco(String label, {String? hint, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  void _limparMorador({bool limparTexto = true}) {
    setState(() {
      moradorSelecionado = null;
      _aptoController.text = '';
      if (limparTexto) _autoController.clear();
    });
  }

  Future<void> _salvar() async {
    final desc = _descricaoController.text.trim();

    if (moradorSelecionado == null || desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione um morador e preencha a descrição'),
        ),
      );
      return;
    }

    if (_salvando) return;
    setState(() => _salvando = true);

    try {
      final correspondencia = CorrespondenciaModel(
        id: '',
        moradorId: moradorSelecionado!.id,
        moradorNome: moradorSelecionado!.nome,
        apartamento: moradorSelecionado!.apartamento,
        bloco: moradorSelecionado!.bloco,
        cond: usuarioLogado!.cond,
        descricao: desc,
        status: 'pendente',
        criadoEm: Timestamp.now(),
      );

      await _correspondenciasService.criarCorrespondencia(correspondencia);

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBarPadrao(titleWidget: const Text('Nova Correspondência')),
      body: SafeArea(
        child: usuarioLogado == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppAnimations.fadeSlide(
                      index: 0,
                      beginOffset: const Offset(0, 0.10),
                      child: _SectionCard(
                        title: 'Morador',
                        icon: Icons.person_outline,
                        child: StreamBuilder<List<UsersModel>>(
                          stream: UserService.buscarMoradoresPorCond(
                            usuarioLogado!.cond,
                          ),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: theme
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
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Carregando moradores...',
                                        style: TextStyle(
                                          color: Colors.grey.shade800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            final moradores = snapshot.data ?? [];
                            if (moradores.isEmpty) {
                              return Text(
                                'Nenhum morador encontrado.',
                                style: TextStyle(color: Colors.grey.shade700),
                              );
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RawAutocomplete<UsersModel>(
                                  textEditingController: _autoController,
                                  focusNode: _autoFocusNode,
                                  displayStringForOption: (m) =>
                                      m.bloco?.trim().isNotEmpty == true
                                      ? '${m.nome} • Bloco ${m.bloco} • Apto ${m.apartamento ?? '-'}'
                                      : '${m.nome} • Apto ${m.apartamento ?? '-'}',
                                  optionsBuilder: (textEditingValue) {
                                    if (moradorSelecionado != null) {
                                      return const Iterable<UsersModel>.empty();
                                    }

                                    final query = textEditingValue.text
                                        .trim()
                                        .toLowerCase();
                                    if (query.isEmpty) {
                                      return const Iterable<UsersModel>.empty();
                                    }

                                    return moradores.where((m) {
                                      final nome = m.nome.toLowerCase();
                                      final ap = (m.apartamento ?? '')
                                          .toString()
                                          .toLowerCase();
                                      final bloco = (m.bloco ?? '')
                                          .toString()
                                          .toLowerCase();

                                      return nome.contains(query) ||
                                          ap.contains(query) ||
                                          bloco.contains(query);
                                    });
                                  },
                                  onSelected: (m) {
                                    setState(() {
                                      moradorSelecionado = m;
                                      _autoController.text = m.nome;
                                      _aptoController.text =
                                          (m.apartamento ?? '').toString();
                                    });
                                    _autoFocusNode.unfocus();
                                  },
                                  fieldViewBuilder:
                                      (context, controller, focusNode, _) {
                                        return TextFormField(
                                          controller: controller,
                                          focusNode: focusNode,
                                          decoration: _inputDeco(
                                            'Buscar morador *',
                                            hint: 'Nome ou apartamento',
                                            icon: Icons.search,
                                          ),
                                          onChanged: (_) {
                                            if (moradorSelecionado != null) {
                                              _limparMorador(
                                                limparTexto: false,
                                              );
                                            }
                                          },
                                        );
                                      },
                                  optionsViewBuilder: (context, onSelected, options) {
                                    return Align(
                                      alignment: Alignment.topLeft,
                                      child: Material(
                                        elevation: 6,
                                        borderRadius: BorderRadius.circular(14),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxHeight: 260,
                                          ),
                                          child: ListView.separated(
                                            padding: const EdgeInsets.all(8),
                                            shrinkWrap: true,
                                            itemCount: options.length,
                                            separatorBuilder: (_, __) =>
                                                const Divider(height: 1),
                                            itemBuilder: (context, index) {
                                              final opt = options.elementAt(
                                                index,
                                              );
                                              return ListTile(
                                                dense: true,
                                                leading: const CircleAvatar(
                                                  radius: 16,
                                                  child: Icon(
                                                    Icons.person,
                                                    size: 16,
                                                  ),
                                                ),
                                                title: Text(opt.nome),
                                                subtitle: Text(
                                                  opt.bloco
                                                              ?.trim()
                                                              .isNotEmpty ==
                                                          true
                                                      ? 'Bloco ${opt.bloco} • Apto ${opt.apartamento ?? '-'}'
                                                      : 'Apto ${opt.apartamento ?? '-'}',
                                                ),
                                                onTap: () => onSelected(opt),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),

                                const SizedBox(height: 12),

                                TextFormField(
                                  controller: _aptoController,
                                  enabled: false,
                                  decoration: _inputDeco(
                                    'Apartamento',
                                    icon: Icons.apartment,
                                  ),
                                ),
                                if (moradorSelecionado?.bloco
                                        ?.trim()
                                        .isNotEmpty ==
                                    true) ...[
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    initialValue: moradorSelecionado!.bloco!,
                                    enabled: false,
                                    decoration: _inputDeco(
                                      'Bloco',
                                      icon: Icons.apartment_outlined,
                                    ),
                                  ),
                                ],

                                if (moradorSelecionado != null) ...[
                                  const SizedBox(height: 10),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton.icon(
                                      onPressed: () {
                                        _limparMorador(limparTexto: true);
                                        _autoFocusNode.requestFocus();
                                      },
                                      icon: const Icon(Icons.refresh_rounded),
                                      label: const Text('Trocar morador'),
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    AppAnimations.fadeSlide(
                      index: 1,
                      child: _SectionCard(
                        title: 'Descrição',
                        icon: Icons.description_outlined,
                        child: TextFormField(
                          controller: _descricaoController,
                          minLines: 4,
                          maxLines: 8,
                          decoration: _inputDeco(
                            'Descrição da correspondência *',
                            hint: 'Ex: Chegou uma encomenda...',
                            icon: Icons.edit_note_rounded,
                          ).copyWith(alignLabelWithHint: true),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    AppAnimations.fadeSlide(
                      index: 2,
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: _salvando
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save_rounded),
                          label: Text(_salvando ? 'Salvando...' : 'Salvar'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _salvando ? null : _salvar,
                        ),
                      ),
                    ),
                  ],
                ),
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
