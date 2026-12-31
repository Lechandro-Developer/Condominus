import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/modules/reservas/models/recurso_model.dart';
import 'package:projeto_condomin/modules/reservas/pages/recursos/criar_recurso_page.dart';
import 'package:projeto_condomin/modules/reservas/services/recurso_service.dart';
import 'package:projeto_condomin/modules/reservas/widgets/dialog_calendario_reservas.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class RecursosPage extends StatefulWidget {
  const RecursosPage({super.key});

  @override
  State<RecursosPage> createState() => _RecursosPageState();
}

enum _FiltroRecursos { todos, diaInteiro, periodos }

class _RecursosPageState extends State<RecursosPage> {
  final _recursoService = RecursoService();
  final TextEditingController _buscaController = TextEditingController();

  _FiltroRecursos _filtro = _FiltroRecursos.todos;
  String _busca = '';

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  String _labelFormato(RecursoModel r) {
    if (r.diaTodo) return 'Dia inteiro';
    final qtd = r.periodos.length;
    return '$qtd período${qtd == 1 ? '' : 's'}';
  }

  String _labelPeriodos(RecursoModel r) {
    if (r.diaTodo) return '00:00 até 23:59';

    final p = r.periodos
        .take(2)
        .map((e) => '${e['inicio']} até ${e['fim']}')
        .toList();

    final extra = r.periodos.length > 2 ? '  +${r.periodos.length - 2}' : '';
    return '${p.join('  •  ')}$extra';
  }

  String _fmtBRL(double v) => v.toStringAsFixed(2).replaceAll('.', ',');

  String _labelValores(RecursoModel r) {
    final util = r.valorDiaUtil;
    final fim = r.valorFimSemanaFeriado;
    final valorAntigo = r.valor;

    if (util == null && fim == null && valorAntigo == null) {
      return 'Sem custo';
    }

    if (util == null && fim == null && valorAntigo != null) {
      return 'R\$ ${_fmtBRL(valorAntigo)}';
    }

    final utilFinal = util ?? valorAntigo ?? 0;
    final fimFinal = fim ?? util ?? valorAntigo ?? 0;

    return 'Útil: R\$ ${_fmtBRL(utilFinal)} • FDS/Feriado: R\$ ${_fmtBRL(fimFinal)}';
  }

  String _labelContrato(RecursoModel r) {
    if (!r.exigirAceiteContrato) return 'Não obrigatório';
    final versao = (r.contratoReservaVersao ?? '').trim().isEmpty
        ? 'v1'
        : r.contratoReservaVersao!.trim();
    return 'Obrigatório • $versao';
  }

  String _labelCancelamento(RecursoModel r) {
    final base = 'Sem multa até ${r.horasMinimasCancelamentoSemMulta}h antes';
    if (r.aplicarMultaPorCancelamentoForaPrazo) {
      final multa = r.valorMultaCancelamento ?? 0;
      return '$base • Multa: R\$ ${_fmtBRL(multa)}';
    }
    return '$base • Sem multa configurada';
  }

  List<RecursoModel> _filtrarRecursos(List<RecursoModel> recursos) {
    return recursos.where((r) {
      final nome = r.nome.toLowerCase();
      final descricao = (r.descricao ?? '').toLowerCase();
      final busca = _busca.trim().toLowerCase();

      final matchBusca =
          busca.isEmpty || nome.contains(busca) || descricao.contains(busca);

      final matchFiltro =
          _filtro == _FiltroRecursos.todos ||
          (_filtro == _FiltroRecursos.diaInteiro && r.diaTodo) ||
          (_filtro == _FiltroRecursos.periodos && !r.diaTodo);

      return matchBusca && matchFiltro;
    }).toList();
  }

  Future<void> _abrirFeriados() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final cond = doc.data()?['cond']?.toString();
    if (cond == null || cond.isEmpty) return;

    final result = await DialogCalendarioReservas.abrir(
      context,
      carregarOcupadosDoMes: (mes) async {
        final inicio = DateTime(mes.year, mes.month, 1);
        final fim = DateTime(mes.year, mes.month + 1, 1);

        final snap = await FirebaseFirestore.instance
            .collection('feriados')
            .where('cond', isEqualTo: cond)
            .where('data', isGreaterThanOrEqualTo: Timestamp.fromDate(inicio))
            .where('data', isLessThan: Timestamp.fromDate(fim))
            .get();

        final map = <DateTime, Set<String>>{};

        for (final doc in snap.docs) {
          final data = (doc['data'] as Timestamp).toDate();
          final key = DateTime(data.year, data.month, data.day);

          map.putIfAbsent(key, () => <String>{});
          map[key]!.add('feriado');
        }

        return map;
      },
      diaTodo: false,
      iniciosPeriodos: const [],
      modoFeriados: true,
    );

    if (result is List<DateTime>) {
      final batch = FirebaseFirestore.instance.batch();
      final col = FirebaseFirestore.instance.collection('feriados');

      final antigos = await col.where('cond', isEqualTo: cond).get();

      for (final doc in antigos.docs) {
        batch.delete(doc.reference);
      }

      for (final data in result) {
        batch.set(col.doc(), {'cond': cond, 'data': Timestamp.fromDate(data)});
      }

      await batch.commit();

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Feriados atualizados')));
    }
  }

  void _editarRecurso(RecursoModel recurso) {
    final pageContext = context;

    final nomeController = TextEditingController(text: recurso.nome);
    final descricaoController = TextEditingController(
      text: recurso.descricao ?? '',
    );
    final valorDiaUtilController = TextEditingController(
      text: recurso.valorDiaUtil == null ? '' : _fmtBRL(recurso.valorDiaUtil!),
    );
    final valorFimSemanaFeriadoController = TextEditingController(
      text: recurso.valorFimSemanaFeriado == null
          ? ''
          : _fmtBRL(recurso.valorFimSemanaFeriado!),
    );

    final exigirContratoNotifier = ValueNotifier<bool>(
      recurso.exigirAceiteContrato,
    );
    final contratoController = TextEditingController(
      text: recurso.contratoReservaTexto ?? '',
    );
    final versaoContratoController = TextEditingController(
      text: (recurso.contratoReservaVersao ?? '').trim().isEmpty
          ? 'v1'
          : recurso.contratoReservaVersao!,
    );

    final horasCancelamentoController = TextEditingController(
      text: recurso.horasMinimasCancelamentoSemMulta.toString(),
    );

    final aplicarMultaNotifier = ValueNotifier<bool>(
      recurso.aplicarMultaPorCancelamentoForaPrazo,
    );
    final valorMultaController = TextEditingController(
      text: recurso.valorMultaCancelamento == null
          ? ''
          : _fmtBRL(recurso.valorMultaCancelamento!),
    );

    final adicionais = recurso.adicionais
        .map(
          (a) => _AdicionalFormItem(
            id: a.id,
            nomeController: TextEditingController(text: a.nome),
            valorController: TextEditingController(text: _fmtBRL(a.valor)),
          ),
        )
        .toList();

    double? parseValor(String input) {
      final raw = input
          .trim()
          .replaceAll('R\$', '')
          .replaceAll(' ', '')
          .replaceAll('.', '')
          .replaceAll(',', '.');

      if (raw.isEmpty) return null;

      final v = double.tryParse(raw);
      if (v == null || v < 0) return double.nan;
      return v;
    }

    int? parseInteiroPositivo(String input) {
      final raw = input.trim();
      if (raw.isEmpty) return null;
      final v = int.tryParse(raw);
      if (v == null || v < 0) return null;
      return v;
    }

    showModalBottomSheet(
      context: pageContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setStateSheet) {
            void adicionarAdicional() {
              setStateSheet(() {
                adicionais.add(
                  _AdicionalFormItem(
                    id: DateTime.now().microsecondsSinceEpoch.toString(),
                    nomeController: TextEditingController(),
                    valorController: TextEditingController(),
                  ),
                );
              });
            }

            void removerAdicional(int index) {
              adicionais[index].nomeController.dispose();
              adicionais[index].valorController.dispose();
              setStateSheet(() {
                adicionais.removeAt(index);
              });
            }

            return SafeArea(
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 12,
                  bottom: 16 + MediaQuery.of(sheetContext).viewInsets.bottom,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.14),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 52,
                          height: 5,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: Colors.deepPurple.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.edit_rounded,
                              color: Colors.deepPurple,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Editar recurso',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        maxLength: 30,
                        controller: nomeController,
                        decoration: InputDecoration(
                          labelText: 'Nome',
                          filled: true,
                          fillColor: const Color(0xFFF6F7FB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Colors.black.withOpacity(0.06),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        maxLength: 40,
                        controller: descricaoController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'Descrição',
                          filled: true,
                          fillColor: const Color(0xFFF6F7FB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Colors.black.withOpacity(0.06),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: valorDiaUtilController,
                        maxLength: 12,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Valor segunda a sexta',
                          hintText: 'Ex: 100,00',
                          filled: true,
                          fillColor: const Color(0xFFF6F7FB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Colors.black.withOpacity(0.06),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: valorFimSemanaFeriadoController,
                        maxLength: 12,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Valor sábado/domingo/feriado',
                          hintText: 'Ex: 150,00',
                          filled: true,
                          fillColor: const Color(0xFFF6F7FB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Colors.black.withOpacity(0.06),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),
                      const Text(
                        'Contrato da reserva',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ValueListenableBuilder<bool>(
                        valueListenable: exigirContratoNotifier,
                        builder: (_, exigirContrato, __) {
                          return Column(
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Exigir aceite de contrato',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                subtitle: const Text(
                                  'O morador só poderá reservar após aceitar os termos.',
                                ),
                                value: exigirContrato,
                                onChanged: (value) {
                                  exigirContratoNotifier.value = value;
                                },
                              ),
                              if (exigirContrato) ...[
                                const SizedBox(height: 8),
                                TextField(
                                  controller: versaoContratoController,
                                  decoration: InputDecoration(
                                    labelText: 'Versão do contrato',
                                    hintText: 'Ex: v1',
                                    filled: true,
                                    fillColor: const Color(0xFFF6F7FB),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide(
                                        color: Colors.black.withOpacity(0.06),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: contratoController,
                                  maxLines: 6,
                                  decoration: InputDecoration(
                                    labelText: 'Texto do contrato',
                                    hintText:
                                        'Digite aqui os termos que o morador precisa aceitar.',
                                    filled: true,
                                    fillColor: const Color(0xFFF6F7FB),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide(
                                        color: Colors.black.withOpacity(0.06),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 18),
                      const Text(
                        'Política de cancelamento',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: horasCancelamentoController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Horas mínimas para cancelar sem multa',
                          hintText: 'Ex: 24',
                          filled: true,
                          fillColor: const Color(0xFFF6F7FB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: Colors.black.withOpacity(0.06),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ValueListenableBuilder<bool>(
                        valueListenable: aplicarMultaNotifier,
                        builder: (_, aplicarMulta, __) {
                          return Column(
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Aplicar multa fora do prazo',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                subtitle: const Text(
                                  'Ao cancelar fora do prazo, o sistema marcará multa.',
                                ),
                                value: aplicarMulta,
                                onChanged: (value) {
                                  aplicarMultaNotifier.value = value;
                                },
                              ),
                              if (aplicarMulta) ...[
                                const SizedBox(height: 8),
                                TextField(
                                  controller: valorMultaController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: InputDecoration(
                                    labelText: 'Valor da multa',
                                    hintText: 'Ex: 50,00',
                                    filled: true,
                                    fillColor: const Color(0xFFF6F7FB),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide(
                                        color: Colors.black.withOpacity(0.06),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      ),

                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Opcionais extras',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: adicionarAdicional,
                            icon: const Icon(Icons.add),
                            label: const Text('Adicionar'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (adicionais.isEmpty)
                        Text(
                          'Nenhum adicional cadastrado.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Colors.black.withOpacity(0.55),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ...List.generate(adicionais.length, (index) {
                        final item = adicionais[index];
                        return Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 6,
                                child: TextField(
                                  controller: item.nomeController,
                                  decoration: InputDecoration(
                                    labelText: 'Nome do adicional',
                                    filled: true,
                                    fillColor: const Color(0xFFF6F7FB),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 4,
                                child: TextField(
                                  controller: item.valorController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: InputDecoration(
                                    labelText: 'Valor',
                                    filled: true,
                                    fillColor: const Color(0xFFF6F7FB),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () => removerAdicional(index),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                side: BorderSide(
                                  color: Colors.black.withOpacity(0.10),
                                ),
                              ),
                              child: const Text(
                                'Cancelar',
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () async {
                                final novoNome = nomeController.text.trim();
                                final novaDescricao = descricaoController.text
                                    .trim();
                                final exigirContrato =
                                    exigirContratoNotifier.value;
                                final aplicarMulta = aplicarMultaNotifier.value;

                                if (novoNome.isEmpty) return;

                                final valorDiaUtil = parseValor(
                                  valorDiaUtilController.text,
                                );
                                if (valorDiaUtil != null &&
                                    valorDiaUtil.isNaN) {
                                  ScaffoldMessenger.of(
                                    pageContext,
                                  ).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Valor de segunda a sexta inválido.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                final valorFimSemanaFeriado = parseValor(
                                  valorFimSemanaFeriadoController.text,
                                );
                                if (valorFimSemanaFeriado != null &&
                                    valorFimSemanaFeriado.isNaN) {
                                  ScaffoldMessenger.of(
                                    pageContext,
                                  ).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Valor de sábado/domingo/feriado inválido.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                final horasSemMulta = parseInteiroPositivo(
                                  horasCancelamentoController.text,
                                );
                                if (horasSemMulta == null) {
                                  ScaffoldMessenger.of(
                                    pageContext,
                                  ).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Horas para cancelamento sem multa inválidas.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                final valorMulta = parseValor(
                                  valorMultaController.text,
                                );
                                if (aplicarMulta &&
                                    valorMulta != null &&
                                    valorMulta.isNaN) {
                                  ScaffoldMessenger.of(
                                    pageContext,
                                  ).showSnackBar(
                                    const SnackBar(
                                      content: Text('Valor da multa inválido.'),
                                    ),
                                  );
                                  return;
                                }

                                final textoContrato = contratoController.text
                                    .trim();
                                final versaoContrato = versaoContratoController
                                    .text
                                    .trim();

                                if (exigirContrato && textoContrato.isEmpty) {
                                  ScaffoldMessenger.of(
                                    pageContext,
                                  ).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Digite o texto do contrato da reserva.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                final adicionaisAtualizados =
                                    <AdicionalRecursoModel>[];

                                for (final item in adicionais) {
                                  final nomeExtra = item.nomeController.text
                                      .trim();
                                  final valorExtra = parseValor(
                                    item.valorController.text,
                                  );

                                  if (nomeExtra.isEmpty &&
                                      item.valorController.text
                                          .trim()
                                          .isEmpty) {
                                    continue;
                                  }

                                  if (nomeExtra.isEmpty) {
                                    ScaffoldMessenger.of(
                                      pageContext,
                                    ).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Todo adicional precisa ter nome.',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  if (valorExtra == null || valorExtra.isNaN) {
                                    ScaffoldMessenger.of(
                                      pageContext,
                                    ).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Valor inválido no adicional "$nomeExtra".',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  adicionaisAtualizados.add(
                                    AdicionalRecursoModel(
                                      id: item.id,
                                      nome: nomeExtra,
                                      valor: valorExtra,
                                    ),
                                  );
                                }

                                try {
                                  await _recursoService.atualizarRecurso(
                                    id: recurso.id,
                                    nome: novoNome,
                                    descricao: novaDescricao,
                                    diaTodo: recurso.diaTodo,
                                    periodos: recurso.periodos,
                                    valor: recurso.valor,
                                    valorDiaUtil: valorDiaUtil,
                                    valorFimSemanaFeriado:
                                        valorFimSemanaFeriado,
                                    adicionais: adicionaisAtualizados,
                                    exigirAceiteContrato: exigirContrato,
                                    contratoReservaTexto: exigirContrato
                                        ? textoContrato
                                        : '',
                                    contratoReservaVersao: exigirContrato
                                        ? (versaoContrato.isEmpty
                                              ? 'v1'
                                              : versaoContrato)
                                        : '',
                                    horasMinimasCancelamentoSemMulta:
                                        horasSemMulta,
                                    aplicarMultaPorCancelamentoForaPrazo:
                                        aplicarMulta,
                                    valorMultaCancelamento: aplicarMulta
                                        ? (valorMulta ?? 0)
                                        : null,
                                  );

                                  if (!mounted) return;

                                  Navigator.pop(sheetContext);

                                  ScaffoldMessenger.of(
                                    pageContext,
                                  ).showSnackBar(
                                    const SnackBar(
                                      content: Text('Recurso atualizado ✅'),
                                    ),
                                  );
                                } catch (e) {
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(
                                    pageContext,
                                  ).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Erro ao atualizar recurso: $e',
                                      ),
                                    ),
                                  );
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF6A5AE0),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                elevation: 0,
                              ),
                              child: const Text(
                                'Salvar',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      nomeController.dispose();
      descricaoController.dispose();
      valorDiaUtilController.dispose();
      valorFimSemanaFeriadoController.dispose();
      contratoController.dispose();
      versaoContratoController.dispose();
      horasCancelamentoController.dispose();
      valorMultaController.dispose();
      exigirContratoNotifier.dispose();
      aplicarMultaNotifier.dispose();
      for (final item in adicionais) {
        item.nomeController.dispose();
        item.valorController.dispose();
      }
    });
  }

  void _excluirRecurso(RecursoModel recurso) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Excluir recurso'),
        content: Text('Deseja realmente excluir "${recurso.nome}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              try {
                await _recursoService.excluirRecurso(recurso.id);
                if (!mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Recurso excluído 🗑️')),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Erro ao excluir recurso: $e')),
                );
              }
            },
            child: const Text('Excluir', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buscaEFiltros() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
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
        children: [
          TextField(
            controller: _buscaController,
            decoration: InputDecoration(
              hintText: 'Buscar recurso...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: const Color(0xFFF6F7FB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (v) {
              setState(() {
                _busca = v;
              });
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _filtroChip(
                  label: 'Todos',
                  ativo: _filtro == _FiltroRecursos.todos,
                  onTap: () {
                    setState(() {
                      _filtro = _FiltroRecursos.todos;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _filtroChip(
                  label: 'Dia inteiro',
                  ativo: _filtro == _FiltroRecursos.diaInteiro,
                  onTap: () {
                    setState(() {
                      _filtro = _FiltroRecursos.diaInteiro;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _filtroChip(
                  label: 'Períodos',
                  ativo: _filtro == _FiltroRecursos.periodos,
                  onTap: () {
                    setState(() {
                      _filtro = _FiltroRecursos.periodos;
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _filtroChip({
    required String label,
    required bool ativo,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: ativo ? const Color(0xFF6A5AE0) : const Color(0xFFF6F7FB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: ativo
                ? const Color(0xFF6A5AE0)
                : Colors.black.withOpacity(0.06),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: ativo ? Colors.white : Colors.black87,
            fontWeight: FontWeight.w800,
            fontSize: 12.5,
          ),
        ),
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
              'Carregando recursos...',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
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
                color: Colors.deepPurple.withOpacity(0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.meeting_room_rounded,
                size: 34,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Nenhum recurso cadastrado',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'Use o botão "Criar recurso" para cadastrar um novo.',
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

  Widget _emptyFilteredState() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8),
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
                color: Colors.deepPurple.withOpacity(0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.filter_alt_off_rounded,
                size: 34,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Nenhum recurso encontrado',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'Tente mudar a busca ou os filtros.',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: AppAnimations.fadeSlide(
        index: 0,
        beginOffset: const Offset(0, 0.20),
        child: FloatingActionButton.extended(
          backgroundColor: const Color(0xFF6A5AE0),
          elevation: 2,
          tooltip: 'Criar recurso',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CriarRecursoPage()),
            );
          },
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text(
            'Adicionar recurso',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ),
      ),
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBarPadrao(
        titulo: 'Recursos',
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) {
              if (value == 'feriados') {
                _abrirFeriados();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(
                value: 'feriados',
                child: Row(
                  children: [
                    Icon(
                      Icons.event_busy_rounded,
                      color: Colors.deepPurple,
                      size: 20,
                    ),
                    SizedBox(width: 10),
                    Text('Gerenciar feriados'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<List<RecursoModel>>(
          stream: _recursoService.listarRecursos(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return AppAnimations.switcher(
                key: const ValueKey('loading_recursos'),
                child: _loadingState(),
              );
            }

            final recursos = snapshot.data ?? [];
            final filtrados = _filtrarRecursos(recursos);

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                children: [
                  _buscaEFiltros(),
                  const SizedBox(height: 14),
                  Expanded(
                    child: recursos.isEmpty
                        ? _emptyState()
                        : filtrados.isEmpty
                        ? _emptyFilteredState()
                        : ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: filtrados.length,
                            itemBuilder: (context, idx) {
                              final item = filtrados[idx];
                              return AppAnimations.fadeSlide(
                                index: idx,
                                beginOffset: const Offset(0, 0.06),
                                child: _RecursoCardBonito(
                                  recurso: item,
                                  formatoLabel: _labelFormato(item),
                                  periodosLabel: _labelPeriodos(item),
                                  valoresLabel: _labelValores(item),
                                  contratoLabel: _labelContrato(item),
                                  cancelamentoLabel: _labelCancelamento(item),
                                  onEditar: () => _editarRecurso(item),
                                  onExcluir: () => _excluirRecurso(item),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RecursoCardBonito extends StatefulWidget {
  final RecursoModel recurso;
  final String formatoLabel;
  final String periodosLabel;
  final String valoresLabel;
  final String contratoLabel;
  final String cancelamentoLabel;
  final VoidCallback onEditar;
  final VoidCallback onExcluir;

  const _RecursoCardBonito({
    required this.recurso,
    required this.formatoLabel,
    required this.periodosLabel,
    required this.valoresLabel,
    required this.contratoLabel,
    required this.cancelamentoLabel,
    required this.onEditar,
    required this.onExcluir,
  });

  @override
  State<_RecursoCardBonito> createState() => _RecursoCardBonitoState();
}

class _RecursoCardBonitoState extends State<_RecursoCardBonito> {
  bool expandido = false;

  Widget _miniBadge({required IconData icon, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.black.withOpacity(0.60)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoBox({
    required IconData icon,
    required String title,
    required String text,
    Color? textColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.deepPurple),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.black.withOpacity(0.55),
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.2,
                    color: textColor ?? Colors.black,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.recurso;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => setState(() => expandido = !expandido),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.deepPurple.withOpacity(0.14),
                          Colors.purple.withOpacity(0.08),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.meeting_room_rounded,
                      color: Colors.deepPurple,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.nome,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        if ((r.descricao ?? '').trim().isNotEmpty)
                          Text(
                            r.descricao!.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.black.withOpacity(0.56),
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                            ),
                          )
                        else
                          Text(
                            'Sem descrição cadastrada',
                            style: TextStyle(
                              color: Colors.black.withOpacity(0.42),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _miniBadge(
                              icon: Icons.event_available_rounded,
                              text: widget.formatoLabel,
                            ),
                            _miniBadge(
                              icon: Icons.attach_money_rounded,
                              text: widget.valoresLabel,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    children: [
                      PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'edit') widget.onEditar();
                          if (v == 'delete') widget.onExcluir();
                        },
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit_rounded, size: 18),
                                SizedBox(width: 8),
                                Text('Editar'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline_rounded, size: 18),
                                SizedBox(width: 8),
                                Text('Excluir'),
                              ],
                            ),
                          ),
                        ],
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6F7FB),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.black.withOpacity(0.06),
                            ),
                          ),
                          child: const Icon(Icons.more_horiz_rounded),
                        ),
                      ),
                      const SizedBox(height: 6),
                      AnimatedRotation(
                        turns: expandido ? 0.5 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.black.withOpacity(0.45),
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _infoBox(
                    icon: Icons.schedule_rounded,
                    title: 'Horários',
                    text: widget.periodosLabel,
                  ),
                  const SizedBox(height: 10),
                  _infoBox(
                    icon: Icons.attach_money_rounded,
                    title: 'Valores',
                    text: widget.valoresLabel,
                  ),
                  const SizedBox(height: 10),
                  _infoBox(
                    icon: Icons.description_rounded,
                    title: 'Contrato',
                    text: widget.contratoLabel,
                    textColor: r.exigirAceiteContrato
                        ? Colors.deepPurple
                        : null,
                  ),
                  if (r.exigirAceiteContrato &&
                      (r.contratoReservaTexto ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F7FB),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.black.withOpacity(0.06),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Texto do contrato',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            r.contratoReservaTexto!.trim(),
                            style: TextStyle(
                              color: Colors.black.withOpacity(0.72),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  _infoBox(
                    icon: Icons.rule_folder_rounded,
                    title: 'Cancelamento',
                    text: widget.cancelamentoLabel,
                    textColor: r.aplicarMultaPorCancelamentoForaPrazo
                        ? Colors.red
                        : null,
                  ),
                  if (r.adicionais.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF6F7FB),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.black.withOpacity(0.06),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Adicionais',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...r.adicionais.map(
                            (a) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '• ${a.nome} (+ R\$ ${a.valor.toStringAsFixed(2).replaceAll('.', ',')})',
                                style: TextStyle(
                                  color: Colors.black.withOpacity(0.72),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            crossFadeState: expandido
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 180),
          ),
        ],
      ),
    );
  }
}

class _AdicionalFormItem {
  final String id;
  final TextEditingController nomeController;
  final TextEditingController valorController;

  _AdicionalFormItem({
    required this.id,
    required this.nomeController,
    required this.valorController,
  });
}
