import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/advertencias/services/advertencias_tipo_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class GerenciarTiposAdvertenciaPage extends StatefulWidget {
  const GerenciarTiposAdvertenciaPage({super.key});

  @override
  State<GerenciarTiposAdvertenciaPage> createState() =>
      _GerenciarTiposAdvertenciaPageState();
}

class _GerenciarTiposAdvertenciaPageState
    extends State<GerenciarTiposAdvertenciaPage> {
  final TextEditingController _buscaCtrl = TextEditingController();
  final ValueNotifier<String> _buscaNotifier = ValueNotifier('');

  @override
  void dispose() {
    _buscaCtrl.dispose();
    _buscaNotifier.dispose();
    super.dispose();
  }

  Future<String?> _buscarCond() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    return doc.data()?['cond'];
  }

  Future<void> _dialogCriarOuEditar({
    String? tipoId,
    String nomeInicial = '',
    double? valorInicial,
  }) async {
    final nomeCtrl = TextEditingController(text: nomeInicial);
    final valorCtrl = TextEditingController(
      text: valorInicial == null
          ? ''
          : NumberFormat.currency(
              locale: 'pt_BR',
              symbol: '',
              decimalDigits: 2,
            ).format(valorInicial).trim(),
    );

    await showDialog(
      context: context,
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tipoId == null ? 'Criar recurso' : 'Editar recurso',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Colors.deepPurple,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: nomeCtrl,
                    decoration: InputDecoration(
                      labelText: 'Nome *',
                      filled: true,
                      fillColor: const Color(0xFFF6F7FB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: valorCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Valor (opcional)',
                      hintText: 'Ex.: 50,00',
                      prefixText: 'R\$ ',
                      filled: true,
                      fillColor: const Color(0xFFF6F7FB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: Colors.black.withOpacity(0.15),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () => Navigator.pop(context),
                            child: const Text(
                              'Cancelar',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: () async {
                              final nome = nomeCtrl.text.trim();

                              final textoValor = valorCtrl.text
                                  .replaceAll('R\$', '')
                                  .replaceAll('.', '')
                                  .replaceAll(',', '.')
                                  .trim();

                              final double? valor = textoValor.isEmpty
                                  ? null
                                  : double.tryParse(textoValor);

                              if (nome.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Informe o nome do tipo.'),
                                  ),
                                );
                                return;
                              }

                              if (textoValor.isNotEmpty && valor == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Informe um valor válido.'),
                                  ),
                                );
                                return;
                              }

                              try {
                                if (tipoId == null) {
                                  await OcorrenciasTiposService.criarTipo(
                                    nome: nome,
                                    valor: valor,
                                  );
                                } else {
                                  await OcorrenciasTiposService.atualizarTipo(
                                    tipoId: tipoId,
                                    nome: nome,
                                    valor: valor,
                                    ativo: true,
                                  );
                                }

                                if (mounted) Navigator.pop(context);
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Erro: $e')),
                                );
                              }
                            },
                            child: const Text(
                              'Salvar',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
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
  }

  Future<void> _importarTiposDeReclamacoes() async {
    try {
      await OcorrenciasTiposService.importarTiposDeReclamacoes();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tipos de reclamações importados com sucesso.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
      );
    }
  }

  Future<void> _confirmarExclusao(String tipoId) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Excluir recurso'),
          content: const Text('Tem certeza que deseja excluir este recurso?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmar == true) {
      await OcorrenciasTiposService.deletarTipo(tipoId);
    }
  }

  List<QueryDocumentSnapshot> _filtrarDocs(
    List<QueryDocumentSnapshot> docs,
    String busca,
  ) {
    final termo = busca.trim().toLowerCase();
    if (termo.isEmpty) return docs;

    return docs.where((d) {
      final data = d.data() as Map<String, dynamic>;
      final nome = (data['nome'] ?? '').toString().toLowerCase();
      return nome.contains(termo);
    }).toList();
  }

  Widget _buildHeader(int total, int totalFiltrado) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.deepPurple.withOpacity(0.12),
            Colors.deepPurple.withOpacity(0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.deepPurple.withOpacity(0.10)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.deepPurple.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.gavel_rounded,
                  color: Colors.deepPurple,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Recursos de advertência',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      totalFiltrado == total
                          ? '$total recursos cadastrados'
                          : '$totalFiltrado de $total recursos',
                      style: const TextStyle(
                        fontSize: 12.8,
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.deepPurple.withOpacity(0.10),
                  ),
                ),
                child: Text(
                  '$total',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.deepPurple,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _buscaCtrl,
            onChanged: (v) => _buscaNotifier.value = v,
            decoration: InputDecoration(
              hintText: 'Buscar recurso...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _buscaCtrl.text.trim().isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _buscaCtrl.clear();
                        _buscaNotifier.value = '';
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.deepPurple,
                    side: BorderSide(
                      color: Colors.deepPurple.withOpacity(0.12),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text(
                    'Novo',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  onPressed: () => _dialogCriarOuEditar(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    backgroundColor: Colors.deepPurple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.sync_alt_rounded, size: 18),
                  label: const Text(
                    'Importar',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  onPressed: _importarTiposDeReclamacoes,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String id,
    required String nome,
    required double? valor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.deepPurple.withOpacity(0.10),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.rule_folder_rounded,
            color: Colors.deepPurple,
          ),
        ),
        title: Text(
          nome,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            valor == null
                ? 'Sem valor definido'
                : NumberFormat.simpleCurrency(locale: 'pt_BR').format(valor),
            style: TextStyle(
              color: Colors.black.withOpacity(0.68),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (v) async {
            if (v == 'edit') {
              await _dialogCriarOuEditar(
                tipoId: id,
                nomeInicial: nome,
                valorInicial: valor,
              );
            } else if (v == 'delete') {
              await _confirmarExclusao(id);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Editar')),
            PopupMenuItem(value: 'delete', child: Text('Excluir')),
          ],
        ),
      ),
    );
  }

  Widget _emptyBusca() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: const Center(
        child: Text(
          'Nenhum recurso encontrado.',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _buscarCond(),
      builder: (context, condSnap) {
        if (condSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final cond = condSnap.data;
        if (cond == null) {
          return const Scaffold(
            body: Center(child: Text('Condomínio não encontrado')),
          );
        }

        return Scaffold(
          appBar: const AppBarPadrao(titleWidget: Text('Advertências')),
          body: SafeArea(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('ocorrencias_tipos')
                  .where('cond', isEqualTo: cond)
                  .orderBy('nome')
                  .snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snap.data!.docs;

                return ValueListenableBuilder<String>(
                  valueListenable: _buscaNotifier,
                  builder: (context, busca, _) {
                    final docsFiltrados = _filtrarDocs(docs, busca);

                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _buildHeader(docs.length, docsFiltrados.length),
                        if (docs.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.black.withOpacity(0.06),
                              ),
                            ),
                            child: const Center(
                              child: Text(
                                'Nenhum recurso criado ainda.',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          )
                        else if (docsFiltrados.isEmpty)
                          _emptyBusca()
                        else
                          ...docsFiltrados.map((d) {
                            final data = d.data() as Map<String, dynamic>;
                            final nome = (data['nome'] ?? '').toString();
                            final double? valor = (data['valor'] as num?)
                                ?.toDouble();

                            return _buildCard(
                              id: d.id,
                              nome: nome,
                              valor: valor,
                            );
                          }),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}
