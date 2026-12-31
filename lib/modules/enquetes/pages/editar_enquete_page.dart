import 'package:flutter/material.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../models/enquete_model.dart';
import '../services/enquete_service.dart';

class EditarEnquetePage extends StatefulWidget {
  final String enqueteId;

  const EditarEnquetePage({super.key, required this.enqueteId});

  @override
  State<EditarEnquetePage> createState() => _EditarEnquetePageState();
}

class _EditarEnquetePageState extends State<EditarEnquetePage> {
  final _tituloCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  static const int _maxOpcoes = 5;

  DateTime? _expiracao;

  bool _init = false;
  bool _salvando = false;

  final List<_OpcaoEdit> _opcoes = [];

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descCtrl.dispose();
    for (final o in _opcoes) {
      o.ctrl.dispose();
    }
    super.dispose();
  }

  DateTime _minAmanha(DateTime base) {
    final hoje = DateTime(base.year, base.month, base.day);
    return hoje.add(const Duration(days: 1));
  }

  void _initFrom(EnqueteModel e) {
    if (_init) return;

    _tituloCtrl.text = e.titulo;
    _descCtrl.text = e.descricao;

    final now = DateTime.now();
    final min = _minAmanha(now);

    final exp = e.expiracao != null
        ? DateTime(e.expiracao!.year, e.expiracao!.month, e.expiracao!.day)
        : min;

    _expiracao = exp.isBefore(min) ? min : exp;

    _opcoes.clear();

    final base = e.opcoes.isNotEmpty
        ? e.opcoes
        : [
            OpcaoEnquete(id: 'A', texto: '', votos: 0),
            OpcaoEnquete(id: 'B', texto: '', votos: 0),
          ];

    for (final op in base) {
      _opcoes.add(
        _OpcaoEdit(
          id: op.id,
          votos: op.votos,
          ctrl: TextEditingController(text: op.texto),
        ),
      );
    }

    _init = true;
  }

  Future<void> _selecionarData() async {
    final now = DateTime.now();
    final min = _minAmanha(now);

    final initial = (_expiracao != null && !_expiracao!.isBefore(min))
        ? _expiracao!
        : min;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: min,
      lastDate: DateTime(now.year + 2),
    );

    if (picked != null && mounted) {
      setState(() {
        _expiracao = DateTime(picked.year, picked.month, picked.day);
      });
    }
  }

  String _novoIdUnico() {
    final existentes = _opcoes.map((e) => e.id).toSet();

    for (int i = 0; i < 26; i++) {
      final id = String.fromCharCode(65 + i);
      if (!existentes.contains(id)) return id;
    }

    for (int i = 0; i < 26; i++) {
      final letra = String.fromCharCode(65 + i);
      for (int n = 1; n < 100; n++) {
        final id = '$letra$n';
        if (!existentes.contains(id)) return id;
      }
    }

    return DateTime.now().millisecondsSinceEpoch.toString();
  }

  void _adicionarOpcao() {
    if (_opcoes.length >= _maxOpcoes) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Máximo de 5 opções.')));
      return;
    }

    setState(() {
      _opcoes.add(
        _OpcaoEdit(id: _novoIdUnico(), votos: 0, ctrl: TextEditingController()),
      );
    });
  }

  Future<void> _removerOpcao(int index) async {
    if (_opcoes.length <= 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A enquete precisa ter no mínimo 2 opções.'),
        ),
      );
      return;
    }

    final op = _opcoes[index];
    if (op.votos > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não dá para remover uma opção que já tem votos.'),
        ),
      );
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remover opção?'),
        content: Text('Tem certeza que deseja remover a opção "${op.id}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Remover'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    setState(() {
      final removed = _opcoes.removeAt(index);
      removed.ctrl.dispose();
    });
  }

  Future<void> _salvar() async {
    if (_salvando) return;

    final titulo = _tituloCtrl.text.trim();
    final desc = _descCtrl.text.trim();

    if (titulo.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informe um título.')));
      return;
    }

    if (desc.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informe uma descrição.')));
      return;
    }

    final exp = _expiracao;
    if (exp == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione uma data de expiração.')),
      );
      return;
    }

    final now = DateTime.now();
    final min = _minAmanha(now);
    final exp0 = DateTime(exp.year, exp.month, exp.day);

    if (exp0.isBefore(min)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A expiração deve ser no mínimo amanhã.')),
      );
      return;
    }

    if (_opcoes.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A enquete deve ter no mínimo 2 opções.')),
      );
      return;
    }

    for (final o in _opcoes) {
      if (o.ctrl.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nenhuma opção pode ficar vazia.')),
        );
        return;
      }
    }

    setState(() => _salvando = true);

    try {
      await EnqueteService().atualizarEnquete(
        enqueteId: widget.enqueteId,
        titulo: titulo,
        descricao: desc,
        expiracao: exp0,
        opcoes: _opcoes
            .map((o) => {'id': o.id, 'texto': o.ctrl.text.trim()})
            .toList(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enquete atualizada!')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_salvando,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6FA),
        appBar: AppBarPadrao(titleWidget: const Text('Editar Enquete')),
        body: SafeArea(
          child: StreamBuilder<EnqueteModel>(
            stream: EnqueteService().streamEnquete(widget.enqueteId),
            builder: (context, snap) {
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final enquete = snap.data!;
              _initFrom(enquete);

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
                child: Column(
                  children: [
                    _HeaderCard(
                      titulo: 'Editar enquete',
                      subtitulo:
                          'A expiração é obrigatória e deve ser no mínimo amanhã.',
                      icon: Icons.how_to_vote_rounded,
                    ),
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: 'Informações',
                      icon: Icons.edit_note_rounded,
                      child: Column(
                        children: [
                          _ModernField(
                            controller: _tituloCtrl,
                            label: 'Título',
                            icon: Icons.title,
                            enabled: !_salvando,
                            maxLines: 1,
                          ),
                          const SizedBox(height: 12),
                          _ModernField(
                            controller: _descCtrl,
                            label: 'Descrição',
                            icon: Icons.description_outlined,
                            enabled: !_salvando,
                            maxLines: 3,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: 'Opções',
                      icon: Icons.list_alt_rounded,
                      trailing: ElevatedButton.icon(
                        onPressed: (_salvando || _opcoes.length >= _maxOpcoes)
                            ? null
                            : _adicionarOpcao,
                        icon: const Icon(Icons.add),
                        label: Text(
                          _opcoes.length >= _maxOpcoes
                              ? 'Limite atingido'
                              : 'Adicionar',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                      ),
                      child: Column(
                        children: [
                          ...List.generate(_opcoes.length, (i) {
                            final o = _opcoes[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _OptionTile(
                                id: o.id,
                                votos: o.votos,
                                enabled: !_salvando,
                                controller: o.ctrl,
                                onRemove: () => _removerOpcao(i),
                              ),
                            );
                          }),
                          const SizedBox(height: 2),
                          _DateTile(
                            date: _expiracao,
                            onTap: _salvando ? null : _selecionarData,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: _salvando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_rounded),
                label: Text(
                  _salvando ? 'Salvando...' : 'Salvar alterações',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onPressed: _salvando ? null : _salvar,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OpcaoEdit {
  final String id;
  final int votos;
  final TextEditingController ctrl;

  _OpcaoEdit({required this.id, required this.votos, required this.ctrl});
}

class _HeaderCard extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final IconData icon;

  const _HeaderCard({
    required this.titulo,
    required this.subtitulo,
    required this.icon,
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
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.deepPurple.withOpacity(0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.deepPurple.withOpacity(0.18)),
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
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitulo,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.black.withOpacity(0.55),
                    height: 1.2,
                  ),
                ),
              ],
            ),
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
  final Widget? trailing;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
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
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _ModernField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool enabled;
  final int maxLines;

  const _ModernField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.enabled,
    required this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: const Color(0xFFF6F7FB),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.black.withOpacity(0.06)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.deepPurple, width: 1.4),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String id;
  final int votos;
  final bool enabled;
  final TextEditingController controller;
  final VoidCallback onRemove;

  const _OptionTile({
    required this.id,
    required this.votos,
    required this.enabled,
    required this.controller,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hasVotes = votos > 0;

    return Row(
      children: [
        Container(
          width: 40,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.deepPurple.withOpacity(0.10),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.deepPurple.withOpacity(0.16)),
          ),
          child: Text(
            id,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: Colors.deepPurple,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            enabled: enabled,
            decoration: InputDecoration(
              labelText: 'Opção',
              prefixIcon: const Icon(Icons.list_alt_rounded),
              filled: true,
              fillColor: const Color(0xFFF6F7FB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.black.withOpacity(0.06)),
              ),
              helperText: hasVotes ? '$votos voto(s)' : null,
            ),
          ),
        ),
        const SizedBox(width: 10),
        IconButton(
          tooltip: hasVotes ? 'Não pode remover (já tem votos)' : 'Remover',
          onPressed: (!enabled || hasVotes) ? null : onRemove,
          icon: const Icon(Icons.delete_outline_rounded),
          color: Colors.red,
        ),
      ],
    );
  }
}

class _DateTile extends StatelessWidget {
  final DateTime? date;
  final VoidCallback? onTap;

  const _DateTile({required this.date, required this.onTap});

  String _fmt(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final label = (date == null)
        ? 'Selecionar expiração'
        : 'Expira em ${_fmt(date!)}';

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.event),
        label: Text(label),
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: BorderSide(color: Colors.black.withOpacity(0.10)),
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}
