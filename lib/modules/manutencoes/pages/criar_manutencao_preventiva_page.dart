import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class CriarManutencaoPreventivaPage extends StatefulWidget {
  const CriarManutencaoPreventivaPage({super.key});

  @override
  State<CriarManutencaoPreventivaPage> createState() =>
      _CriarManutencaoPreventivaPageState();
}

class _CriarManutencaoPreventivaPageState
    extends State<CriarManutencaoPreventivaPage> {
  final _formKey = GlobalKey<FormState>();

  final _tituloCtrl = TextEditingController();
  final _descricaoCtrl = TextEditingController();
  final _localCtrl = TextEditingController();
  final _responsavelCtrl = TextEditingController();
  final _obsCtrl = TextEditingController();

  String _prioridade = 'Média';
  String _status = 'Em andamento';

  int _recorrenciaValor = 1;
  String _recorrenciaUnidade = 'meses';
  bool _lembreteAtivo = true;

  DateTime _dataBase = DateTime.now();
  DateTime? _dataExecucao;

  bool _salvando = false;
  String? _cond;
  String? _userId;
  bool _carregandoUsuario = true;

  @override
  void initState() {
    super.initState();
    _carregarUsuario();
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descricaoCtrl.dispose();
    _localCtrl.dispose();
    _responsavelCtrl.dispose();
    _obsCtrl.dispose();
    super.dispose();
  }

  Future<void> _carregarUsuario() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (!mounted) return;
        setState(() => _carregandoUsuario = false);
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data() ?? {};

      if (!mounted) return;
      setState(() {
        _userId = user.uid;
        _cond = (data['cond'] ?? '').toString().trim();
        _carregandoUsuario = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _carregandoUsuario = false);
    }
  }

  DateTime _calcularProximoLembreteCorreto({
    required DateTime dataBase,
    required int valor,
    required String unidade,
  }) {
    DateTime agora = DateTime.now();

    DateTime proximo = dataBase;

    while (!proximo.isAfter(agora)) {
      proximo = _calcularProximoLembrete(
        base: proximo,
        valor: valor,
        unidade: unidade,
      );
    }

    return proximo;
  }

  DateTime _calcularProximoLembrete({
    required DateTime base,
    required int valor,
    required String unidade,
  }) {
    switch (unidade) {
      case 'dias':
        return base.add(Duration(days: valor));
      case 'semanas':
        return base.add(Duration(days: valor * 7));
      case 'meses':
        return DateTime(base.year, base.month + valor, base.day);
      case 'trimestres':
        return DateTime(base.year, base.month + (valor * 3), base.day);
      case 'anos':
        return DateTime(base.year + valor, base.month, base.day);
      default:
        return base;
    }
  }

  Future<void> _selecionarDataBase() async {
    if (!_lembreteAtivo) return;

    final agora = DateTime.now();
    final data = await showDatePicker(
      context: context,
      initialDate: _dataBase,
      firstDate: DateTime(agora.year - 2),
      lastDate: DateTime(agora.year + 10),
    );

    if (data != null) {
      setState(() {
        _dataBase = DateTime(
          data.year,
          data.month,
          data.day,
          _dataBase.hour,
          _dataBase.minute,
        );
      });
    }
  }

  String _formatarData(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yyyy = d.year.toString();
    return '$dd/$mm/$yyyy';
  }

  InputDecoration _inputDeco(
    String label, {
    String? hint,
    Widget? prefixIcon,
    bool enabled = true,
  }) {
    final fill = enabled ? const Color(0xFFF6F7FB) : const Color(0xFFEDEEF3);

    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon,
      filled: true,
      fillColor: fill,
      enabled: enabled,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.08)),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.black.withOpacity(0.06)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.deepPurple, width: 1.4),
      ),
    );
  }

  Future<void> _salvar() async {
    if (_salvando) return;

    final ok = _formKey.currentState?.validate() ?? false;
    if (!ok) return;

    if (_cond == null || _cond!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Condomínio do usuário não encontrado.')),
      );
      return;
    }

    if (_userId == null || _userId!.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Usuário não autenticado.')));
      return;
    }

    setState(() => _salvando = true);

    try {
      final agora = DateTime.now();
      final proximoLembrete = _calcularProximoLembreteCorreto(
        dataBase: _dataBase,
        valor: _recorrenciaValor,
        unidade: _recorrenciaUnidade,
      );

      await FirebaseFirestore.instance.collection('manutencao').add({
        'titulo': _tituloCtrl.text.trim(),
        'descricao': _descricaoCtrl.text.trim(),
        'local': _localCtrl.text.trim(),
        'prioridade': _prioridade,
        'status': _status,
        'responsavel': _responsavelCtrl.text.trim(),
        'observacoes': _obsCtrl.text.trim(),
        'cond': _cond,
        'tipo': 'preventiva',
        'criadoPor': _userId,
        'criadoEm': FieldValue.serverTimestamp(),
        'atualizadoEm': FieldValue.serverTimestamp(),
        'fotoAntes': <String>[],
        'fotoDepois': <String>[],
        'lembreteAtivo': _status == 'Concluída' ? false : _lembreteAtivo,
        'recorrenciaValor': _recorrenciaValor,
        'recorrenciaUnidade': _recorrenciaUnidade,
        'dataBasePreventiva': _status == 'Concluída'
            ? null
            : Timestamp.fromDate(_dataBase),
        'proximoLembreteEm': _status == 'Concluída'
            ? null
            : Timestamp.fromDate(proximoLembrete),
        'ultimaExecucaoEm': _status == 'Concluída' && _dataExecucao != null
            ? Timestamp.fromDate(
                DateTime(
                  _dataExecucao!.year,
                  _dataExecucao!.month,
                  _dataExecucao!.day,
                ),
              )
            : null,
        'execucoesPreventivas': <Map<String, dynamic>>[],
        'categoria': 'preventiva',
        'origem': 'manual',
        'anoMesCriacao':
            '${agora.year}-${agora.month.toString().padLeft(2, '0')}',
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Manutenção preventiva criada com sucesso'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao criar manutenção: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_carregandoUsuario) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final proximoLembrete = _calcularProximoLembreteCorreto(
      dataBase: _dataBase,
      valor: _recorrenciaValor,
      unidade: _recorrenciaUnidade,
    );

    final recorrenciaOpacity = _lembreteAtivo ? 1.0 : 0.45;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F6FA),
        appBar: const AppBarPadrao(titleWidget: Text('Preventiva')),
        body: SafeArea(
          child: Stack(
            children: [
              Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
                  children: [
                    AppAnimations.fadeSlide(
                      index: 0,
                      beginOffset: const Offset(0, 0.08),
                      child: const _Header(
                        title: 'Criar manutenção preventiva',
                        subtitle:
                            'Agende lembretes recorrentes para manutenção.',
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppAnimations.fadeSlide(
                      index: 1,
                      beginOffset: const Offset(0, 0.08),
                      child: _SectionCard(
                        title: 'Informações principais',
                        icon: Icons.build_outlined,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _tituloCtrl,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDeco(
                                'Título *',
                                hint: 'Ex: Limpeza da caixa d’água',
                                prefixIcon: const Icon(Icons.title_rounded),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Campo obrigatório'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _descricaoCtrl,
                              maxLines: 4,
                              decoration: _inputDeco(
                                'Descrição *',
                                hint: 'Descreva a manutenção preventiva...',
                                prefixIcon: const Icon(
                                  Icons.description_outlined,
                                ),
                              ).copyWith(alignLabelWithHint: true),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Campo obrigatório'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _localCtrl,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDeco(
                                'Local *',
                                hint: 'Ex: Reservatório, Casa de máquinas',
                                prefixIcon: const Icon(Icons.place_outlined),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Campo obrigatório'
                                  : null,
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
                        title: 'Detalhes',
                        icon: Icons.tune_rounded,
                        child: Column(
                          children: [
                            DropdownButtonFormField<String>(
                              initialValue: _prioridade,
                              decoration: _inputDeco(
                                'Prioridade',
                                prefixIcon: const Icon(
                                  Icons.priority_high_rounded,
                                ),
                              ),
                              items: const ['Baixa', 'Média', 'Alta']
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _prioridade = v);
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _status,
                              decoration: _inputDeco(
                                'Status',
                                prefixIcon: const Icon(Icons.autorenew_rounded),
                              ),
                              items: const ['Em andamento', 'Concluída']
                                  .map(
                                    (e) => DropdownMenuItem(
                                      value: e,
                                      child: Text(e),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _status = v);
                                }
                              },
                            ),
                            if (_status == 'Concluída') ...[
                              const SizedBox(height: 12),
                              InkWell(
                                onTap: () async {
                                  final data = await showDatePicker(
                                    context: context,
                                    initialDate:
                                        _dataExecucao ?? DateTime.now(),
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime.now(),
                                  );

                                  if (data != null) {
                                    setState(() {
                                      _dataExecucao = DateTime(
                                        data.year,
                                        data.month,
                                        data.day,
                                        12,
                                      );
                                    });
                                  }
                                },
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF6F7FB),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.black.withOpacity(0.08),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.calendar_today),
                                      const SizedBox(width: 10),
                                      Text(
                                        _dataExecucao == null
                                            ? 'Selecionar data de execução'
                                            : 'Executado em: ${_formatarData(_dataExecucao!)}',
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 10),

                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'ℹ️ Preventiva concluída será tratada apenas como registro (sem recorrência)',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _responsavelCtrl,
                              textInputAction: TextInputAction.next,
                              decoration: _inputDeco(
                                'Responsável *',
                                hint: 'Ex: Empresa terceirizada',
                                prefixIcon: const Icon(
                                  Icons.person_outline_rounded,
                                ),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Campo obrigatório'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _obsCtrl,
                              maxLines: 3,
                              decoration: _inputDeco(
                                'Observações',
                                hint: 'Opcional',
                                prefixIcon: const Icon(Icons.notes_rounded),
                              ).copyWith(alignLabelWithHint: true),
                            ),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Observações são opcionais.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_status != 'Concluída')
                      AppAnimations.fadeSlide(
                        index: 3,
                        beginOffset: const Offset(0, 0.08),
                        child: _SectionCard(
                          title: 'Recorrência',
                          icon: Icons.schedule_rounded,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SwitchListTile(
                                value: _lembreteAtivo,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Ativar lembrete recorrente'),
                                subtitle: const Text(
                                  'A manutenção voltará a aparecer no prazo definido',
                                ),
                                onChanged: (v) {
                                  setState(() => _lembreteAtivo = v);
                                },
                              ),
                              const SizedBox(height: 10),
                              AnimatedOpacity(
                                duration: const Duration(milliseconds: 180),
                                opacity: recorrenciaOpacity,
                                child: IgnorePointer(
                                  ignoring: !_lembreteAtivo,
                                  child: Column(
                                    children: [
                                      InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: _selecionarDataBase,
                                        child: Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 14,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _lembreteAtivo
                                                ? const Color(0xFFF6F7FB)
                                                : const Color(0xFFEDEEF3),
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            border: Border.all(
                                              color: Colors.black.withOpacity(
                                                0.08,
                                              ),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.calendar_today_outlined,
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Text(
                                                  'Data base: ${_formatarData(_dataBase)}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Column(
                                        children: [
                                          TextFormField(
                                            initialValue: _recorrenciaValor
                                                .toString(),
                                            keyboardType: TextInputType.number,
                                            enabled: _lembreteAtivo,
                                            decoration: _inputDeco(
                                              'Repetir a cada',
                                              prefixIcon: const Icon(
                                                Icons.repeat_rounded,
                                              ),
                                              enabled: _lembreteAtivo,
                                            ),
                                            validator: (v) {
                                              if (!_lembreteAtivo) return null;
                                              final n = int.tryParse(
                                                (v ?? '').trim(),
                                              );
                                              if (n == null || n <= 0) {
                                                return 'Valor inválido';
                                              }
                                              return null;
                                            },
                                            onChanged: (v) {
                                              final n = int.tryParse(v.trim());
                                              if (n != null && n > 0) {
                                                setState(
                                                  () => _recorrenciaValor = n,
                                                );
                                              }
                                            },
                                          ),
                                          const SizedBox(height: 12),
                                          DropdownButtonFormField<String>(
                                            initialValue: _recorrenciaUnidade,
                                            isExpanded: true,
                                            decoration: _inputDeco(
                                              'Unidade',
                                              prefixIcon: const Icon(
                                                Icons.timelapse_rounded,
                                              ),
                                              enabled: _lembreteAtivo,
                                            ),
                                            items: const [
                                              DropdownMenuItem(
                                                value: 'dias',
                                                child: Text('Dias'),
                                              ),
                                              DropdownMenuItem(
                                                value: 'semanas',
                                                child: Text('Semanas'),
                                              ),
                                              DropdownMenuItem(
                                                value: 'meses',
                                                child: Text('Meses'),
                                              ),
                                              DropdownMenuItem(
                                                value: 'trimestres',
                                                child: Text('Trimestres'),
                                              ),
                                              DropdownMenuItem(
                                                value: 'anos',
                                                child: Text('Anos'),
                                              ),
                                            ],
                                            onChanged: _lembreteAtivo
                                                ? (v) {
                                                    if (v != null) {
                                                      setState(
                                                        () =>
                                                            _recorrenciaUnidade =
                                                                v,
                                                      );
                                                    }
                                                  }
                                                : null,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                          color: Colors.deepPurple.withOpacity(
                                            _lembreteAtivo ? 0.06 : 0.04,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: Colors.deepPurple
                                                .withOpacity(
                                                  _lembreteAtivo ? 0.10 : 0.06,
                                                ),
                                          ),
                                        ),
                                        child: Text(
                                          'Próximo lembrete: ${_formatarData(proximoLembrete)}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: _lembreteAtivo
                                                ? Colors.deepPurple
                                                : Colors.grey.shade600,
                                          ),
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
                  ],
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
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_rounded),
                      label: Text(
                        _salvando
                            ? 'Salvando...'
                            : 'Criar manutenção preventiva',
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
}

class _Header extends StatelessWidget {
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
              color: Colors.deepPurple.withOpacity(0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.schedule_rounded, color: Colors.deepPurple),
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
