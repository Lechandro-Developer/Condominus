import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/assembleias/models/assembleias_model.dart';
import 'package:projeto_condomin/modules/assembleias/services/assembleias_service.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class FinalizarAtaAssembleiaPage extends StatefulWidget {
  final String assembleiaId;

  const FinalizarAtaAssembleiaPage({super.key, required this.assembleiaId});

  @override
  State<FinalizarAtaAssembleiaPage> createState() =>
      _FinalizarAtaAssembleiaPageState();
}

class _FinalizarAtaAssembleiaPageState
    extends State<FinalizarAtaAssembleiaPage> {
  final _tituloCtrl = TextEditingController();
  final _resumoCtrl = TextEditingController();
  final _buscaMoradorCtrl = TextEditingController();

  bool _carregado = false;
  bool _salvando = false;
  bool _carregandoMoradores = false;

  List<Map<String, dynamic>> _moradores = [];

  @override
  void initState() {
    super.initState();
    _carregarMoradores();
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _resumoCtrl.dispose();
    _buscaMoradorCtrl.dispose();
    super.dispose();
  }

  void _carregar(AssembleiaModel a) {
    if (_carregado) return;
    _carregado = true;
    _tituloCtrl.text = a.titulo;
    _resumoCtrl.text = a.resumoAta;
  }

  Future<void> _carregarMoradores([String busca = '']) async {
    setState(() => _carregandoMoradores = true);

    try {
      final lista = await AssembleiasService.buscarMoradoresDoCondominio(
        busca: busca,
      );

      if (!mounted) return;
      setState(() => _moradores = lista);
    } catch (_) {
      if (!mounted) return;
    } finally {
      if (mounted) setState(() => _carregandoMoradores = false);
    }
  }

  Future<void> _salvar() async {
    if (_tituloCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informe o título')));
      return;
    }

    if (_resumoCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Informe o que foi falado')));
      return;
    }

    setState(() => _salvando = true);

    try {
      await AssembleiasService.salvarAta(
        assembleiaId: widget.assembleiaId,
        titulo: _tituloCtrl.text.trim(),
        resumoAta: _resumoCtrl.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ata salva com sucesso')));

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao salvar ata: $e')));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _adicionarMorador(Map<String, dynamic> morador) async {
    try {
      await AssembleiasService.adicionarPresencaManual(
        assembleiaId: widget.assembleiaId,
        moradorId: (morador['id'] ?? '').toString(),
        nome: (morador['nome'] ?? '').toString(),
        bloco: (morador['bloco'] ?? '').toString(),
        apartamento: (morador['apartamento'] ?? '').toString(),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Presença adicionada com sucesso')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _removerPresenca(PresencaAssembleiaModel p) async {
    try {
      await AssembleiasService.removerPresenca(
        assembleiaId: widget.assembleiaId,
        userId: p.userId,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Presença removida')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao remover: $e')));
    }
  }

  bool _jaEstaPresente(AssembleiaModel a, String userId) {
    return a.presencas.any((p) => p.userId == userId);
  }

  String _origemConfirmacao(PresencaAssembleiaModel p) {
    if (p.confirmadoPor == 'sindico') {
      return 'Confirmado pelo síndico';
    }
    return 'Confirmado no app';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: const AppBarPadrao(
        titulo: 'Finalizar Ata',
        titleWidget: Text('Finalizar Ata'),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _salvando ? null : _salvar,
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
                _salvando ? 'Salvando...' : 'Salvar ata',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ),
      ),
      body: StreamBuilder<AssembleiaModel?>(
        stream: AssembleiasService.streamPorId(widget.assembleiaId),
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final a = snapshot.data!;
          _carregar(a);

          final inicio = a.iniciadaEm != null
              ? DateFormat('dd/MM/yyyy • HH:mm').format(a.iniciadaEm!)
              : '-';

          final fim = a.encerradaEm != null
              ? DateFormat('dd/MM/yyyy • HH:mm').format(a.encerradaEm!)
              : '-';

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Resumo da assembleia',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _InfoRow(label: 'Início', value: inicio),
                      const SizedBox(height: 8),
                      _InfoRow(label: 'Final', value: fim),
                      const SizedBox(height: 8),
                      _InfoRow(
                        label: 'Presentes',
                        value: '${a.presencas.length}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Card(
                  child: TextField(
                    controller: _tituloCtrl,
                    decoration: InputDecoration(
                      labelText: 'Título',
                      prefixIcon: const Icon(Icons.title_rounded),
                      filled: true,
                      fillColor: const Color(0xFFF6F7FB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _Card(
                  child: TextField(
                    controller: _resumoCtrl,
                    maxLines: 8,
                    decoration: InputDecoration(
                      labelText: 'Descrição do que foi falado',
                      alignLabelWithHint: true,
                      prefixIcon: const Icon(Icons.description_outlined),
                      filled: true,
                      fillColor: const Color(0xFFF6F7FB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Adicionar presença manual',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _buscaMoradorCtrl,
                        onChanged: _carregarMoradores,
                        decoration: InputDecoration(
                          hintText: 'Buscar por nome, bloco ou apartamento...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _buscaMoradorCtrl.text.trim().isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    _buscaMoradorCtrl.clear();
                                    _carregarMoradores('');
                                    setState(() {});
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                ),
                          filled: true,
                          fillColor: const Color(0xFFF6F7FB),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_carregandoMoradores)
                        const Center(child: CircularProgressIndicator())
                      else if (_moradores.isEmpty)
                        const Text(
                          'Nenhum morador encontrado.',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        )
                      else
                        ..._moradores.map((m) {
                          final jaPresente = _jaEstaPresente(
                            a,
                            (m['id'] ?? '').toString(),
                          );

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF6F7FB),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.person_search_rounded),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        (m['nome'] ?? '').toString(),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Bloco ${(m['bloco'] ?? '').toString().isEmpty ? '-' : m['bloco']} • Apto ${(m['apartamento'] ?? '').toString().isEmpty ? '-' : m['apartamento']}',
                                        style: TextStyle(
                                          color: Colors.black.withOpacity(0.60),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: jaPresente
                                      ? null
                                      : () => _adicionarMorador(m),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.deepPurple,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: Text(
                                    jaPresente ? 'Já presente' : 'Adicionar',
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pessoas presentes',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (a.presencas.isEmpty)
                        const Text(
                          'Nenhuma presença confirmada.',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        )
                      else
                        ...a.presencas.map(
                          (p) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF6F7FB),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.person_rounded),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${p.nome} • Bloco ${p.bloco.isEmpty ? '-' : p.bloco} • Apto ${p.apartamento.isEmpty ? '-' : p.apartamento}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _origemConfirmacao(p),
                                        style: TextStyle(
                                          color: p.confirmadoPor == 'sindico'
                                              ? Colors.orange.shade800
                                              : Colors.green.shade700,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => _removerPresenca(p),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.black.withOpacity(0.55),
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}
