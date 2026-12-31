import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/reclamacoes/models/tipo_reclamacao_model.dart';
import 'package:projeto_condomin/services/users_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';

import '../../../../shared/widgets/app_bar_padrao.dart';
import '../../services/reclamacoes_service.dart';

class CriarReclamacaoPage extends StatefulWidget {
  const CriarReclamacaoPage({super.key});

  @override
  State<CriarReclamacaoPage> createState() => _CriarReclamacaoPageState();
}

class _CriarReclamacaoPageState extends State<CriarReclamacaoPage> {
  final service = ReclamacoesService();

  final descricaoCtrl = TextEditingController();
  final outroTipoCtrl = TextEditingController();
  final horarioCtrl = TextEditingController();
  final localCtrl = TextEditingController();

  String? tipoIdSelecionado;
  TipoReclamacaoModel? tipoSelecionado;
  String recorrenciaSelecionada = 'Aconteceu uma vez';

  bool _enviando = false;

  final List<String> recorrencias = const [
    'Aconteceu uma vez',
    'Ocorre às vezes',
    'Ocorre com frequência',
    'Acontece diariamente',
  ];

  bool get _isOutro => tipoSelecionado?.titulo.trim().toLowerCase() == 'outros';

  @override
  void dispose() {
    descricaoCtrl.dispose();
    outroTipoCtrl.dispose();
    horarioCtrl.dispose();
    localCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviar(user) async {
    if (_enviando) return;

    if (tipoSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione um tipo de reclamação.')),
      );
      return;
    }

    if (_isOutro && outroTipoCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Digite qual é o tipo da reclamação em "Outros".'),
        ),
      );
      return;
    }

    if (localCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe o local da reclamação.')),
      );
      return;
    }

    if (horarioCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe o horário da reclamação.')),
      );
      return;
    }

    if (descricaoCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha a descrição da reclamação.')),
      );
      return;
    }

    setState(() => _enviando = true);

    try {
      await service.criarReclamacao(
        morador: user,
        tipo: tipoSelecionado!,
        tipoLivre: _isOutro ? outroTipoCtrl.text.trim() : null,
        local: localCtrl.text.trim(),
        horario: horarioCtrl.text.trim(),
        recorrencia: recorrenciaSelecionada,
        descricao: descricaoCtrl.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reclamação enviada com sucesso.')),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
      );

      setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBarPadrao(titulo: 'Nova Reclamação'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FutureBuilder(
            future: UserService.buscarUsuarioAtual(),
            builder: (context, snapshotUser) {
              if (!snapshotUser.hasData) {
                return AppAnimations.switcher(
                  key: const ValueKey('loading_user'),
                  child: const Center(child: CircularProgressIndicator()),
                );
              }

              final user = snapshotUser.data!;

              return AppAnimations.fadeSlide(
                index: 0,
                child: SingleChildScrollView(
                  child: Container(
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
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppAnimations.fadeSlide(
                          index: 1,
                          beginOffset: const Offset(0, 0.12),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: Colors.deepPurple.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.report_problem_rounded,
                                  color: Colors.deepPurple,
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Abrir reclamação',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Escolha o tipo e informe os detalhes.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Colors.black54,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        AppAnimations.fadeSlide(
                          index: 2,
                          beginOffset: const Offset(0, 0.12),
                          child: StreamBuilder<List<TipoReclamacaoModel>>(
                            stream: service.listarTiposPorCond(user.cond),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                return const Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 10),
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }

                              final tipos = snapshot.data!;

                              if (tipoIdSelecionado != null &&
                                  !tipos.any(
                                    (t) => t.id == tipoIdSelecionado,
                                  )) {
                                tipoIdSelecionado = null;
                                tipoSelecionado = null;
                              }

                              if (tipos.isEmpty) {
                                return _emptyTipos();
                              }

                              return DropdownButtonFormField<String>(
                                initialValue: tipoIdSelecionado,
                                hint: const Text('Tipo de reclamação'),
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                      color: Colors.black.withOpacity(0.10),
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: Colors.deepPurpleAccent,
                                    ),
                                  ),
                                ),
                                items: tipos.map((tipo) {
                                  return DropdownMenuItem<String>(
                                    value: tipo.id,
                                    child: Text(tipo.titulo),
                                  );
                                }).toList(),
                                onChanged: (id) {
                                  setState(() {
                                    tipoIdSelecionado = id;
                                    tipoSelecionado = tipos.firstWhere(
                                      (t) => t.id == id,
                                    );

                                    if (!_isOutro) {
                                      outroTipoCtrl.clear();
                                    }
                                  });
                                },
                              );
                            },
                          ),
                        ),

                        if (_isOutro) ...[
                          const SizedBox(height: 14),
                          AppAnimations.fadeSlide(
                            index: 3,
                            beginOffset: const Offset(0, 0.12),
                            child: TextField(
                              maxLength: 30,
                              controller: outroTipoCtrl,
                              decoration: InputDecoration(
                                labelText: 'Qual é o tipo da reclamação?',
                                hintText:
                                    'Ex.: fumaça, uso indevido, infiltração...',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: BorderSide(
                                    color: Colors.black.withOpacity(0.10),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Colors.deepPurpleAccent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 14),

                        AppAnimations.fadeSlide(
                          index: 4,
                          beginOffset: const Offset(0, 0.12),
                          child: TextField(
                            maxLength: 20,
                            controller: localCtrl,
                            decoration: InputDecoration(
                              labelText: 'Local',
                              hintText:
                                  'Ex.: salão de festas, garagem, bloco B...',
                              prefixIcon: const Icon(Icons.place_rounded),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: Colors.black.withOpacity(0.10),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: Colors.deepPurpleAccent,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 5),

                        AppAnimations.fadeSlide(
                          index: 5,
                          beginOffset: const Offset(0, 0.12),
                          child: TextField(
                            maxLength: 20,
                            controller: horarioCtrl,
                            decoration: InputDecoration(
                              labelText: 'Horário',
                              hintText:
                                  'Ex.: 22:30, madrugada, manhã, tarde...',
                              prefixIcon: const Icon(Icons.access_time_rounded),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: Colors.black.withOpacity(0.10),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: Colors.deepPurpleAccent,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        AppAnimations.fadeSlide(
                          index: 6,
                          beginOffset: const Offset(0, 0.12),
                          child: DropdownButtonFormField<String>(
                            initialValue: recorrenciaSelecionada,
                            decoration: InputDecoration(
                              labelText: 'Recorrência',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: Colors.black.withOpacity(0.10),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: Colors.deepPurpleAccent,
                                ),
                              ),
                            ),
                            items: recorrencias.map((item) {
                              return DropdownMenuItem<String>(
                                value: item,
                                child: Text(item),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() => recorrenciaSelecionada = value);
                            },
                          ),
                        ),

                        const SizedBox(height: 14),

                        AppAnimations.fadeSlide(
                          index: 7,
                          beginOffset: const Offset(0, 0.12),
                          child: TextField(
                            maxLength: 300,
                            controller: descricaoCtrl,
                            maxLines: 5,
                            decoration: InputDecoration(
                              labelText: 'Descrição',
                              hintText: _isOutro
                                  ? 'Descreva qual é a reclamação e explique o que aconteceu.'
                                  : 'Explique o que aconteceu, quando começou e qualquer detalhe importante.',
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: Colors.black.withOpacity(0.10),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: Colors.deepPurpleAccent,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        AppAnimations.fadeSlide(
                          index: 8,
                          beginOffset: const Offset(0, 0.12),
                          child: SizedBox(
                            height: 52,
                            child: ElevatedButton.icon(
                              onPressed: _enviando ? null : () => _enviar(user),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepPurple,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: _enviando
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.send_rounded),
                              label: Text(
                                _enviando ? 'Enviando...' : 'Enviar reclamação',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _emptyTipos() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.orange.withOpacity(0.20)),
      ),
      child: const Text(
        'Nenhum tipo de reclamação disponível no momento.',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}
