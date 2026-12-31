import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../services/aviso_service.dart';

class CriarAvisoPage extends StatefulWidget {
  const CriarAvisoPage({super.key});

  @override
  State<CriarAvisoPage> createState() => _CriarAvisoPageState();
}

class _CriarAvisoPageState extends State<CriarAvisoPage> {
  static const roxoApp = Color(0xFF5B2EFF);

  final _formKey = GlobalKey<FormState>();

  final _tituloController = TextEditingController();
  final _descricaoController = TextEditingController();

  DateTime? _dataExpiracao;
  bool _autorizado = false;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _dataExpiracao = today.add(const Duration(days: 7));

    _verificarPermissao();
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descricaoController.dispose();
    super.dispose();
  }

  Future<void> _verificarPermissao() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final role = (doc.data()?['role'] ?? '').toString().trim();

    if (!mounted) return;

    if (role == 'sindico') {
      setState(() => _autorizado = true);
    } else {
      Navigator.pop(context);
    }
  }

  InputDecoration _inputDeco(String label, {String? hint, Widget? prefixIcon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: const Color(0xFFF6F7FB),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: roxoApp, width: 1.4),
      ),
    );
  }

  Future<void> _selecionarData() async {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day);
    final last = DateTime(now.year + 1, now.month, now.day);

    final initial = (_dataExpiracao != null && _dataExpiracao!.isAfter(first))
        ? _dataExpiracao!
        : first;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );

    if (picked != null && mounted) {
      setState(() => _dataExpiracao = picked);
    }
  }

  Future<void> _salvar() async {
    final valido = _formKey.currentState?.validate() ?? false;
    if (!valido) return;

    if (_salvando) return;

    if (_dataExpiracao == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione a data de expiração.')),
      );
      return;
    }

    setState(() => _salvando = true);

    try {
      await AvisoService.criarAviso(
        titulo: _tituloController.text.trim(),
        descricao: _descricaoController.text.trim(),
        expiracao: _dataExpiracao!,
      );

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

    if (!_autorizado) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final expText = _formatarData(_dataExpiracao!);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6FA),
        appBar: const AppBarPadrao(
          titulo: 'Criar Aviso',
          titleWidget: Text('Criar Aviso'),
        ),
        body: SafeArea(
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppAnimations.fadeSlide(
                        index: 0,
                        beginOffset: const Offset(0, 0.08),
                        child: const _Header(
                          title: 'Novo aviso',
                          subtitle:
                              'Crie um comunicado para os moradores e defina uma data de expiração.',
                        ),
                      ),
                      const SizedBox(height: 14),
                      AppAnimations.fadeSlide(
                        index: 1,
                        beginOffset: const Offset(0, 0.08),
                        child: _SectionCard(
                          title: 'Conteúdo',
                          icon: Icons.campaign_outlined,
                          child: Column(
                            children: [
                              TextFormField(
                                controller: _tituloController,
                                textInputAction: TextInputAction.next,
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Informe o título'
                                    : null,
                                decoration: _inputDeco(
                                  'Título *',
                                  hint: 'Ex: Manutenção no elevador',
                                  prefixIcon: const Icon(Icons.title_rounded),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _descricaoController,
                                maxLines: 6,
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? 'Informe a descrição'
                                    : null,
                                decoration: _inputDeco(
                                  'Descrição *',
                                  hint: 'Descreva o aviso...',
                                  prefixIcon: const Icon(
                                    Icons.description_outlined,
                                  ),
                                ).copyWith(alignLabelWithHint: true),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      AppAnimations.fadeSlide(
                        index: 2,
                        beginOffset: const Offset(0, 0.08),
                        child: _SectionCard(
                          title: 'Expiração',
                          icon: Icons.event_available_outlined,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _ExpiracaoTile(
                                value: expText,
                                onTap: _salvando ? null : _selecionarData,
                              ),
                              const SizedBox(height: 10),
                              const _TipBox(
                                text:
                                    'A expiração é obrigatória e só permite datas a partir de hoje (limite: 1 ano).',
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Sugestão: 7 dias para avisos rápidos e 30 dias para comunicados gerais.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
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
                      label: Text(
                        _salvando ? 'Salvando...' : 'Publicar aviso',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: _salvando ? null : _salvar,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatarData(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class _Header extends StatelessWidget {
  static const roxoApp = Color(0xFF5B2EFF);

  final String title;
  final String subtitle;

  const _Header({required this.title, required this.subtitle});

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
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: roxoApp.withOpacity(0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.campaign, color: Colors.deepPurple),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: Colors.grey.shade700,
                    height: 1.25,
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

class _ExpiracaoTile extends StatelessWidget {
  final String value;
  final VoidCallback? onTap;

  const _ExpiracaoTile({required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF6F7FB),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.black.withOpacity(0.08)),
          ),
          child: Row(
            children: [
              const Icon(Icons.date_range_outlined),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipBox extends StatelessWidget {
  static const roxoApp = Color(0xFF5B2EFF);
  final String text;

  const _TipBox({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: roxoApp.withOpacity(0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: roxoApp.withOpacity(0.12)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: roxoApp),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: Colors.grey.shade800,
                fontSize: 12.5,
                height: 1.25,
                fontWeight: FontWeight.w500,
              ),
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
    final cs = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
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
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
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
