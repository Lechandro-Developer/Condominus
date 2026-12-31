import 'package:flutter/material.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../../../services/users_service.dart';
import '../models/enquete_model.dart';
import '../services/enquete_service.dart';

class CriarEnquetePage extends StatefulWidget {
  const CriarEnquetePage({super.key});

  @override
  State<CriarEnquetePage> createState() => _CriarEnquetePageState();
}

class _CriarEnquetePageState extends State<CriarEnquetePage> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descricaoController = TextEditingController();

  static const int _maxOpcoes = 5;

  final List<TextEditingController> _opcaoControllers = List.generate(
    _maxOpcoes,
    (_) => TextEditingController(),
  );

  DateTime? _expiracao;
  bool _salvando = false;

  @override
  void dispose() {
    _tituloController.dispose();
    _descricaoController.dispose();
    for (final c in _opcaoControllers) {
      c.dispose();
    }
    super.dispose();
  }

  DateTime _minAmanha(DateTime base) {
    final hoje = DateTime(base.year, base.month, base.day);
    return hoje.add(const Duration(days: 1));
  }

  String _fmt(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}';
  }

  Future<void> _selecionarData() async {
    final now = DateTime.now();
    final min = _minAmanha(now);

    final picked = await showDatePicker(
      context: context,
      initialDate: (_expiracao != null && !_expiracao!.isBefore(min))
          ? _expiracao!
          : min,
      firstDate: min,
      lastDate: DateTime(now.year + 5),
    );

    if (picked != null && mounted) {
      setState(
        () => _expiracao = DateTime(picked.year, picked.month, picked.day),
      );
    }
  }

  Future<void> _criarEnquete() async {
    if (_salvando) return;

    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) return;

    setState(() => _salvando = true);

    try {
      final usuario = await UserService.buscarUsuarioAtual();
      if (usuario == null) {
        if (!mounted) return;
        setState(() => _salvando = false);
        return;
      }
      

      final now = DateTime.now();
      final min = _minAmanha(now);

      if (_expiracao == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecione uma data de expiração.')),
        );
        setState(() => _salvando = false);
        return;
      }

      final exp = DateTime(
        _expiracao!.year,
        _expiracao!.month,
        _expiracao!.day,
      );
      if (exp.isBefore(min)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('A expiração deve ser no mínimo amanhã.'),
          ),
        );
        setState(() => _salvando = false);
        return;
      }

      final opcoes = <OpcaoEnquete>[];
      for (int i = 0; i < _maxOpcoes; i++) {
        final texto = _opcaoControllers[i].text.trim();
        if (texto.isNotEmpty) {
          opcoes.add(
            OpcaoEnquete(id: String.fromCharCode(65 + i), texto: texto),
          );
        }
      }

      if (opcoes.length < 2) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Digite pelo menos 2 opções.')),
        );
        setState(() => _salvando = false);
        return;
      }

      final enquete = EnqueteModel(
        id: '',
        cond: usuario.cond,
        titulo: _tituloController.text.trim(),
        descricao: _descricaoController.text.trim(),
        criadoEm: DateTime.now(),
        expiracao: exp,
        opcoes: opcoes,
      );

      await EnqueteService().criarEnquete(enquete);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enquete criada com sucesso!')),
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Erro ao criar enquete')));
      setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expLabel = _expiracao == null
        ? 'Selecionar expiração (obrigatório)'
        : 'Expira em: ${_fmt(_expiracao!)}';

    return PopScope(
      canPop: !_salvando,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6FA),
        appBar: AppBarPadrao(titleWidget: const Text('Criar Enquete')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const _HeaderCard(
                    titulo: 'Criar enquete',
                    subtitulo:
                        'Defina um título, descrição opcional, no máximo 5 opções e uma data de expiração (mínimo amanhã).',
                    icon: Icons.how_to_vote_rounded,
                  ),
                  const SizedBox(height: 14),

                  _SectionCard(
                    title: 'Informações',
                    icon: Icons.edit_note_rounded,
                    child: Column(
                      children: [
                        _ModernField(
                          controller: _tituloController,
                          label: 'Título',
                          icon: Icons.title,
                          enabled: !_salvando,
                          maxLines: 1,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Digite o título'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        _ModernField(
                          controller: _descricaoController,
                          label: 'Descrição',
                          icon: Icons.description_outlined,
                          enabled: !_salvando,
                          maxLines: 3,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Digite a descrição'
                              : null,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  _SectionCard(
                    title: 'Opções (máx. 5)',
                    icon: Icons.list_alt_rounded,
                    child: Column(
                      children: [
                        ...List.generate(_maxOpcoes, (i) {
                          final letra = String.fromCharCode(65 + i);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _OptionField(
                              letra: letra,
                              enabled: !_salvando,
                              controller: _opcaoControllers[i],
                            ),
                          );
                        }),
                        const SizedBox(height: 2),
                        _DateTile(
                          label: expLabel,
                          onTap: _salvando ? null : _selecionarData,
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Dica: preencha pelo menos 2 opções.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.black.withOpacity(0.55),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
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
                onPressed: _salvando ? null : _criarEnquete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  elevation: 0,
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
                    : const Icon(Icons.check_circle_rounded),
                label: Text(
                  _salvando ? 'Criando...' : 'Criar Enquete',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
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
            child: Icon(icon, color: Colors.deepPurple),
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

class _ModernField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool enabled;
  final int maxLines;
  final String? Function(String?)? validator;

  const _ModernField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.enabled,
    required this.maxLines,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      maxLines: maxLines,
      validator: validator,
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

class _OptionField extends StatelessWidget {
  final String letra;
  final bool enabled;
  final TextEditingController controller;

  const _OptionField({
    required this.letra,
    required this.enabled,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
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
            letra,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              color: Colors.deepPurple,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextFormField(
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
            ),
          ),
        ),
      ],
    );
  }
}

class _DateTile extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _DateTile({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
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
