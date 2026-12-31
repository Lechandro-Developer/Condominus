import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class NovaOcorrenciaPage extends StatefulWidget {
  final String? moradorId;
  final String? moradorNome;
  final String? apartamento;

  const NovaOcorrenciaPage({
    super.key,
    this.moradorId,
    this.moradorNome,
    this.apartamento,
  });

  @override
  State<NovaOcorrenciaPage> createState() => _NovaOcorrenciaPageState();
}

class _NovaOcorrenciaPageState extends State<NovaOcorrenciaPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _autoController = TextEditingController();
  final FocusNode _autoFocusNode = FocusNode();

  String? _tipoId;
  String? _tipoNome;
  double? _tipoValor;

  String? _moradorId;
  String? _moradorNome;
  String? _apartamento;
  String? _cond;
  String? _bloco;

  final _aptoController = TextEditingController();
  final _descricaoController = TextEditingController();

  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _carregarCond();

    if (widget.moradorId != null) {
      _moradorId = widget.moradorId;
      _moradorNome = widget.moradorNome;
      _apartamento = widget.apartamento;
      _bloco = null;

      _autoController.text = widget.moradorNome ?? '';
      _aptoController.text = (widget.apartamento ?? '').toString();
    }
  }

  Future<void> _carregarCond() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (!mounted) return;
    setState(() {
      _cond = userDoc.data()?['cond'];
    });
  }

  @override
  void dispose() {
    _autoController.dispose();
    _autoFocusNode.dispose();
    _aptoController.dispose();
    _descricaoController.dispose();
    super.dispose();
  }

  InputDecoration _inputDeco(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  void _limparMoradorSelecionado({bool limparTexto = true}) {
    setState(() {
      _moradorId = null;
      _moradorNome = null;
      _apartamento = null;
      _bloco = null;
      _aptoController.text = '';
      if (limparTexto) _autoController.clear();
    });
  }

  Future<void> _salvar() async {
    final valido = _formKey.currentState?.validate() ?? false;
    if (!valido) return;

    if (_cond == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Condomínio não carregado.')),
      );
      return;
    }

    if (_salvando) return;

    setState(() => _salvando = true);

    try {
      await FirebaseFirestore.instance.collection('ocorrencias').add({
        'tipoId': _tipoId,
        'tipoNome': _tipoNome,
        'valor': _tipoValor,
        'descricao': _descricaoController.text.trim(),
        'status': 'aberta',
        'userId': _moradorId,
        'moradorNome': _moradorNome,
        'apartamento': (_apartamento ?? '').trim().isEmpty
            ? null
            : _apartamento,
        'bloco': (_bloco ?? '').trim().isEmpty ? null : _bloco,
        'cond': _cond,
        'criadoEm': FieldValue.serverTimestamp(),
      });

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
      appBar: const AppBarPadrao(
        titulo: 'Nova Advertência',
        titleWidget: Text('Nova Advertência'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppAnimations.fadeSlide(
                  index: 0,
                  beginOffset: const Offset(0, 0.10),
                  child: _SectionCard(
                    title: 'Ocorrência',
                    icon: Icons.report_outlined,
                    child: Column(
                      children: [
                        if (_cond == null)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: CircularProgressIndicator(),
                          )
                        else
                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('ocorrencias_tipos')
                                .where('cond', isEqualTo: _cond)
                                .where('ativo', isEqualTo: true)
                                .orderBy('nome')
                                .snapshots(),
                            builder: (context, snap) {
                              if (!snap.hasData) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 8),
                                  child: CircularProgressIndicator(),
                                );
                              }

                              final tipos = snap.data!.docs;

                              if (tipos.isEmpty) {
                                return Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withOpacity(0.10),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.orange.withOpacity(0.25),
                                    ),
                                  ),
                                  child: const Text(
                                    'Nenhum recurso de advertência foi criado.\n'
                                    'Crie um em: Advertências → Recursos.',
                                  ),
                                );
                              }

                              final ids = tipos.map((d) => d.id).toSet();
                              if (_tipoId != null && !ids.contains(_tipoId)) {
                                _tipoId = null;
                                _tipoNome = null;
                                _tipoValor = null;
                              }

                              return DropdownButtonFormField<String>(
                                initialValue: _tipoId,
                                items: tipos.map((d) {
                                  final data = d.data() as Map<String, dynamic>;
                                  final nome = (data['nome'] ?? '').toString();
                                  final valor =
                                      (data['valor'] as num?)?.toDouble() ??
                                      0.0;

                                  return DropdownMenuItem(
                                    value: d.id,
                                    child: Text(
                                      valor > 0
                                          ? '$nome • R\$ ${valor.toStringAsFixed(2)}'
                                          : nome,
                                    ),
                                  );
                                }).toList(),
                                onChanged: (id) {
                                  if (id == null) return;

                                  final doc = tipos.firstWhere(
                                    (x) => x.id == id,
                                  );
                                  final data =
                                      doc.data() as Map<String, dynamic>;

                                  setState(() {
                                    _tipoId = id;
                                    _tipoNome = (data['nome'] ?? '').toString();
                                    _tipoValor = (data['valor'] as num?)
                                        ?.toDouble();
                                  });
                                },
                                validator: (v) =>
                                    v == null ? 'Selecione o recurso' : null,
                                decoration: _inputDeco('Recurso *'),
                              );
                            },
                          ),

                        const SizedBox(height: 12),

                        TextFormField(
                          controller: _descricaoController,
                          maxLines: 5,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Informe a descrição da ocorrência';
                            }
                            return null;
                          },
                          decoration: _inputDeco(
                            'Descrição *',
                            hint: 'Descreva o ocorrido...',
                          ).copyWith(alignLabelWithHint: true),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                AppAnimations.fadeSlide(
                  index: 1,
                  child: _SectionCard(
                    title: 'Morador',
                    icon: Icons.person_outline,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_cond == null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest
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
                                    'Carregando moradores do condomínio...',
                                    style: TextStyle(
                                      color: Colors.grey.shade800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('users')
                                .where('role', isEqualTo: 'morador')
                                .where('ativo', isEqualTo: true)
                                .where('cond', isEqualTo: _cond)
                                .snapshots(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }

                              final moradores = snapshot.data!.docs;

                              return RawAutocomplete<QueryDocumentSnapshot>(
                                textEditingController: _autoController,
                                focusNode: _autoFocusNode,
                                displayStringForOption: (doc) {
                                  final data =
                                      doc.data() as Map<String, dynamic>;
                                  final bloco = (data['bloco'] ?? '')
                                      .toString()
                                      .trim();
                                  final apartamento =
                                      (data['apartamento'] ?? '').toString();

                                  return bloco.isNotEmpty
                                      ? '${data['nome']} • Bloco $bloco • Apto $apartamento'
                                      : '${data['nome']} • Apto $apartamento';
                                },
                                optionsBuilder: (textEditingValue) {
                                  if (_moradorId != null) {
                                    return const Iterable<
                                      QueryDocumentSnapshot
                                    >.empty();
                                  }

                                  final query = textEditingValue.text
                                      .trim()
                                      .toLowerCase();
                                  if (query.isEmpty) {
                                    return const Iterable<
                                      QueryDocumentSnapshot
                                    >.empty();
                                  }

                                  return moradores.where((doc) {
                                    final data =
                                        doc.data() as Map<String, dynamic>;
                                    final nome = (data['nome'] ?? '')
                                        .toString()
                                        .toLowerCase();
                                    final apt = (data['apartamento'] ?? '')
                                        .toString()
                                        .toLowerCase();
                                    final bloco = (data['bloco'] ?? '')
                                        .toString()
                                        .toLowerCase();

                                    return nome.contains(query) ||
                                        apt.contains(query) ||
                                        bloco.contains(query);
                                  });
                                },
                                onSelected: (doc) {
                                  final data =
                                      doc.data() as Map<String, dynamic>;
                                  setState(() {
                                    _moradorId = doc.id;
                                    _moradorNome = data['nome'];
                                    _apartamento = data['apartamento'];
                                    _bloco = data['bloco']?.toString();
                                    _aptoController.text =
                                        (data['apartamento'] ?? '').toString();
                                    _autoController.text = (data['nome'] ?? '')
                                        .toString();
                                  });

                                  _autoFocusNode.unfocus();
                                },
                                fieldViewBuilder:
                                    (context, controller, focusNode, onSubmit) {
                                      return TextFormField(
                                        controller: controller,
                                        focusNode: focusNode,
                                        enabled: widget.moradorId == null,
                                        validator: (_) {
                                          if (_moradorId == null) {
                                            return 'Selecione um morador';
                                          }
                                          return null;
                                        },
                                        decoration: _inputDeco('Morador *'),
                                        onChanged: (_) {
                                          if (_moradorId != null) {
                                            _limparMoradorSelecionado(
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
                                            final data =
                                                opt.data()
                                                    as Map<String, dynamic>;

                                            return ListTile(
                                              dense: true,
                                              title: Text('${data['nome']}'),
                                              subtitle: Text(
                                                (data['bloco'] ?? '')
                                                        .toString()
                                                        .trim()
                                                        .isNotEmpty
                                                    ? 'Bloco ${data['bloco']} • Apto ${data['apartamento']}'
                                                    : 'Apto ${data['apartamento']}',
                                              ),
                                              onTap: () => onSelected(opt),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                          if (_moradorId != null &&
                              widget.moradorId == null) ...[
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: () {
                                  _limparMoradorSelecionado(limparTexto: true);
                                  _autoFocusNode.requestFocus();
                                },
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Trocar morador'),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _aptoController,
                            enabled: false,
                            decoration: _inputDeco('Apartamento'),
                          ),
                          if ((_bloco ?? '').trim().isNotEmpty) ...[
                            const SizedBox(height: 12),
                            TextFormField(
                              initialValue: _bloco,
                              enabled: false,
                              decoration: _inputDeco('Bloco'),
                            ),
                          ],
                        ],
                      ],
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
                              child: CircularProgressIndicator(strokeWidth: 2),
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
                      onPressed: (_salvando || _cond == null) ? null : _salvar,
                    ),
                  ),
                ),
              ],
            ),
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
