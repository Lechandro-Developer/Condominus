import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/assembleias/services/assembleias_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/time_picker_5min.dart';

class NovaAssembleiaPage extends StatefulWidget {
  const NovaAssembleiaPage({super.key});

  @override
  State<NovaAssembleiaPage> createState() => _NovaAssembleiaPageState();
}

class _NovaAssembleiaPageState extends State<NovaAssembleiaPage> {
  static const roxo = Colors.deepPurple;

  final _formKey = GlobalKey<FormState>();

  String _tipo = 'ordinaria';
  final _tituloController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _localController = TextEditingController();

  DateTime? _dataHoraSelecionada;
  bool _salvando = false;

  @override
  void dispose() {
    _tituloController.dispose();
    _descricaoController.dispose();
    _localController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    final valido = _formKey.currentState?.validate() ?? false;

    if (!valido || _dataHoraSelecionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Preencha os campos e selecione data/hora.'),
        ),
      );
      return;
    }

    setState(() => _salvando = true);

    try {
      await AssembleiasService.criarAssembleia(
        titulo: _tituloController.text.trim(),
        tipo: _tipo,
        descricao: _descricaoController.text.trim(),
        local: _localController.text.trim(),
        dataHora: _dataHoraSelecionada!,
      );

      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  InputDecoration _dec({required String label, String? hint, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      filled: true,
      fillColor: const Color(0xFFF6F7FB),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.06)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: roxo, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: const AppBarPadrao(
        titulo: 'Nova Assembleia',
        titleWidget: Text('Nova Assembleia'),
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
              onPressed: _salvando ? null : _salvar,
              style: ElevatedButton.styleFrom(
                backgroundColor: roxo,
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
                  : const Icon(Icons.save_rounded),
              label: Text(
                _salvando ? 'Salvando...' : 'Salvar assembleia',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                AppAnimations.fadeSlide(
                  index: 0,
                  child: _HeaderInfo(data: _dataHoraSelecionada),
                ),
                const SizedBox(height: 12),
                AppAnimations.fadeSlide(
                  index: 1,
                  child: _SectionCard(
                    title: 'Detalhes',
                    icon: Icons.event_note_rounded,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _tituloController,
                          enabled: !_salvando,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Informe o título'
                              : null,
                          decoration: _dec(
                            label: 'Título',
                            hint: 'Ex: Assembleia de Março',
                            icon: Icons.title_rounded,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _tipo,
                          decoration: _dec(
                            label: 'Tipo',
                            icon: Icons.category_rounded,
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'ordinaria',
                              child: Text('Ordinária'),
                            ),
                            DropdownMenuItem(
                              value: 'extraordinaria',
                              child: Text('Extraordinária'),
                            ),
                          ],
                          onChanged: _salvando
                              ? null
                              : (v) => setState(() => _tipo = v ?? 'ordinaria'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _localController,
                          enabled: !_salvando,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Informe o local'
                              : null,
                          decoration: _dec(
                            label: 'Local',
                            hint: 'Ex: Salão de festas',
                            icon: Icons.place_outlined,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _descricaoController,
                          enabled: !_salvando,
                          maxLines: 5,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Informe a descrição'
                              : null,
                          decoration: _dec(
                            label: 'Descrição',
                            hint: 'Ex: pauta da assembleia...',
                            icon: Icons.description_outlined,
                          ).copyWith(alignLabelWithHint: true),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AppAnimations.fadeSlide(
                  index: 2,
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6F7FB),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.black.withOpacity(0.06),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _MiniPill(
                                icon: Icons.schedule_rounded,
                                label: 'Hora',
                                value: _dataHoraSelecionada == null
                                    ? 'Não definida'
                                    : DateFormat(
                                        'HH:mm',
                                      ).format(_dataHoraSelecionada!),
                                active: _dataHoraSelecionada != null,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _ActionCard(
                        title: 'Selecionar data e hora',
                        subtitle: _dataHoraSelecionada == null
                            ? 'Não definida'
                            : DateFormat(
                                'dd/MM/yyyy – HH:mm',
                              ).format(_dataHoraSelecionada!),
                        icon: Icons.event_rounded,
                        onTap: _salvando
                            ? null
                            : () async {
                                final data = await showDatePicker(
                                  context: context,
                                  initialDate:
                                      _dataHoraSelecionada ??
                                      DateTime.now().add(
                                        const Duration(hours: 2),
                                      ),
                                  firstDate: DateTime.now().add(
                                    const Duration(hours: 2),
                                  ),
                                  lastDate: DateTime.now().add(
                                    const Duration(days: 365),
                                  ),
                                );
                                if (data == null) return;

                                final hora = await showTimePicker5Min(
                                  context,
                                  _dataHoraSelecionada != null
                                      ? TimeOfDay.fromDateTime(
                                          _dataHoraSelecionada!,
                                        )
                                      : const TimeOfDay(hour: 19, minute: 0),
                                );
                                if (hora == null) return;

                                setState(() {
                                  _dataHoraSelecionada = DateTime(
                                    data.year,
                                    data.month,
                                    data.day,
                                    hora.hour,
                                    hora.minute,
                                  );
                                });
                              },
                      ),
                    ],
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

class _MiniPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool active;

  const _MiniPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    const roxo = Colors.deepPurple;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: active ? roxo.withOpacity(0.08) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active
              ? roxo.withOpacity(0.18)
              : Colors.black.withOpacity(0.06),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: active ? roxo : Colors.black.withOpacity(0.55),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$label: $value',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12.5,
                color: Colors.black.withOpacity(active ? 0.85 : 0.65),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;

  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const roxo = Colors.deepPurple;
    final disabled = onTap == null;

    return Opacity(
      opacity: disabled ? 0.55 : 1,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.black.withOpacity(0.06)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: roxo.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: roxo.withOpacity(0.18)),
                  ),
                  child: Icon(icon, color: roxo),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.black.withOpacity(0.55),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.black.withOpacity(0.35),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderInfo extends StatelessWidget {
  final DateTime? data;

  const _HeaderInfo({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.deepPurple.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.deepPurple.withOpacity(0.14)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.deepPurple.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.groups_rounded, color: Colors.deepPurple),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Criar assembleia',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  data != null
                      ? DateFormat('dd/MM/yyyy – HH:mm').format(data!)
                      : 'Selecione data e hora para continuar',
                  style: TextStyle(
                    color: Colors.black.withOpacity(0.60),
                    fontWeight: FontWeight.w700,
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
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: Colors.deepPurple),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                  ),
                ),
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
