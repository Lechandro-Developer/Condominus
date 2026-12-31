import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/avisos/pages/detalhes_aviso_page.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

import '../models/aviso_model.dart';
import '../services/aviso_service.dart';
import 'criar_avisos_page.dart';

class AvisosPage extends StatefulWidget {
  const AvisosPage({super.key});

  @override
  State<AvisosPage> createState() => _AvisosPageState();
}

class _AvisosPageState extends State<AvisosPage> {
  final formatter = DateFormat('dd/MM/yyyy');

  final TextEditingController _buscaController = TextEditingController();
  final ValueNotifier<String> _buscaNotifier = ValueNotifier('');
  final ValueNotifier<String> _statusNotifier = ValueNotifier('Ativos');

  String? role;

  @override
  void initState() {
    super.initState();
    _carregarRole();
  }

  @override
  void dispose() {
    _buscaController.dispose();
    _buscaNotifier.dispose();
    _statusNotifier.dispose();
    super.dispose();
  }

  Future<void> _carregarRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    if (mounted) {
      setState(() => role = doc['role']);
    }
  }

  bool _isAtivo(AvisoModel aviso) {
    if (aviso.expiracao == null) return true;

    final fim = DateTime(
      aviso.expiracao!.year,
      aviso.expiracao!.month,
      aviso.expiracao!.day,
      23,
      59,
      59,
    );

    return DateTime.now().isBefore(fim);
  }

  List<AvisoModel> _filtrarAvisos({
    required List<AvisoModel> lista,
    required String busca,
    required String statusSelecionado,
  }) {
    return lista.where((aviso) {
      final termo = busca.trim().toLowerCase();

      final titulo = aviso.titulo.toLowerCase();
      final descricao = aviso.descricao.toLowerCase();
      final autor = aviso.autorNome.toLowerCase();
      final ativo = _isAtivo(aviso);

      final matchBusca =
          termo.isEmpty ||
          titulo.contains(termo) ||
          descricao.contains(termo) ||
          autor.contains(termo);

      final matchStatus =
          statusSelecionado == 'Todos' ||
          (statusSelecionado == 'Ativos' && ativo) ||
          (statusSelecionado == 'Expirados' && !ativo);

      return matchBusca && matchStatus;
    }).toList();
  }

  Widget _buildFiltroComTitulo({
    required String titulo,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        child,
      ],
    );
  }

  Widget _buildDropdownSelected({required String label}) {
    return Center(
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _statusDropdown(String statusSelecionado) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: statusSelecionado,
          dropdownColor: const Color(0xFF8E58C7),
          borderRadius: BorderRadius.circular(16),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white,
            size: 20,
          ),
          isExpanded: true,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
          items: const [
            DropdownMenuItem(value: 'Todos', child: Text('Todos')),
            DropdownMenuItem(value: 'Ativos', child: Text('Ativos')),
            DropdownMenuItem(value: 'Expirados', child: Text('Expirados')),
          ],
          onChanged: (value) {
            if (value != null) {
              _statusNotifier.value = value;
            }
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Todos'),
              _buildDropdownSelected(label: 'Ativos'),
              _buildDropdownSelected(label: 'Expirados'),
            ];
          },
        ),
      ),
    );
  }

  Widget _header({required int total, required String statusSelecionado}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF6A5AE0), Color(0xFFA452BA)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6A5AE0).withOpacity(0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.campaign_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Avisos',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  Text(
                    '$total',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              if (role == 'sindico')
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CriarAvisoPage()),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.deepPurple,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _buscaController,
            decoration: InputDecoration(
              hintText: 'Buscar aviso, descrição ou autor...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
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
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (v) => _buscaNotifier.value = v.toLowerCase(),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildFiltroComTitulo(
                  titulo: 'Status',
                  child: _statusDropdown(statusSelecionado),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _estadoVazio() {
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
                Icons.campaign_outlined,
                size: 34,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Nenhum aviso encontrado',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              'Ajuste os filtros ou toque no botão + para criar um aviso.',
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
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBarPadrao(titleWidget: const Text('Avisos')),
      body: SafeArea(
        child: StreamBuilder<List<AvisoModel>>(
          stream: AvisoService.buscarAvisos(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final avisos = snapshot.data ?? [];

            return ValueListenableBuilder<String>(
              valueListenable: _buscaNotifier,
              builder: (_, busca, __) {
                return ValueListenableBuilder<String>(
                  valueListenable: _statusNotifier,
                  builder: (_, statusSelecionado, __) {
                    final filtrados = _filtrarAvisos(
                      lista: avisos,
                      busca: busca,
                      statusSelecionado: statusSelecionado,
                    );

                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      child: Column(
                        children: [
                          _header(
                            total: filtrados.length,
                            statusSelecionado: statusSelecionado,
                          ),
                          Expanded(
                            child: filtrados.isEmpty
                                ? _estadoVazio()
                                : AppAnimations.animatedList(
                                    padding: EdgeInsets.zero,
                                    itemCount: filtrados.length,
                                    beginOffset: const Offset(0, 0.06),
                                    itemBuilder: (_, i) {
                                      final aviso = filtrados[i];
                                      return _AvisoCard(
                                        aviso: aviso,
                                        podeExcluir: role == 'sindico',
                                        formatter: formatter,
                                        index: i,
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

enum _AvisoAcao { editar, excluir }

class _AvisoCard extends StatelessWidget {
  final AvisoModel aviso;
  final bool podeExcluir;
  final DateFormat formatter;
  final int index;

  const _AvisoCard({
    required this.aviso,
    required this.podeExcluir,
    required this.formatter,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now();

    final fimExpiracao = aviso.expiracao != null
        ? DateTime(
            aviso.expiracao!.year,
            aviso.expiracao!.month,
            aviso.expiracao!.day,
            23,
            59,
            59,
          )
        : null;

    final ativo = fimExpiracao == null || agora.isBefore(fimExpiracao);

    return AppAnimations.fadeSlide(
      index: index,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DetalhesAvisoPage(avisoId: aviso.id),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.campaign, color: Colors.deepPurple),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          aviso.titulo,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: ativo
                              ? Colors.green.withOpacity(0.15)
                              : Colors.red.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          ativo ? 'Ativo' : 'Expirado',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: ativo ? Colors.green : Colors.red,
                          ),
                        ),
                      ),
                      if (podeExcluir)
                        PopupMenuButton<_AvisoAcao>(
                          icon: const Icon(Icons.more_vert),
                          onSelected: (acao) async {
                            if (acao == _AvisoAcao.editar) {
                              if (!ativo) return;
                              _abrirBottomSheetEditar(context, aviso);
                              return;
                            }

                            if (acao == _AvisoAcao.excluir) {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (_) => AlertDialog(
                                  title: const Text('Excluir aviso?'),
                                  content: const Text(
                                    'Tem certeza que deseja excluir este aviso?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      child: const Text('Cancelar'),
                                    ),
                                    ElevatedButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('Excluir'),
                                    ),
                                  ],
                                ),
                              );

                              if (ok == true) {
                                await AvisoService.excluirAviso(aviso.id);
                              }
                            }
                          },
                          itemBuilder: (context) {
                            final itens = <PopupMenuEntry<_AvisoAcao>>[];

                            if (ativo) {
                              itens.add(
                                const PopupMenuItem(
                                  value: _AvisoAcao.editar,
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit_outlined),
                                      SizedBox(width: 8),
                                      Text('Editar'),
                                    ],
                                  ),
                                ),
                              );
                            }

                            itens.add(
                              const PopupMenuItem(
                                value: _AvisoAcao.excluir,
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                    SizedBox(width: 8),
                                    Text('Excluir'),
                                  ],
                                ),
                              ),
                            );

                            return itens;
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    aviso.descricao,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.grey[800]),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.person, size: 15, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          aviso.autorNome,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                      Icon(Icons.event, size: 15, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text(
                        aviso.expiracao != null
                            ? formatter.format(aviso.expiracao!)
                            : 'Sem expiração',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void _abrirBottomSheetEditar(BuildContext context, AvisoModel aviso) {
  final tituloCtrl = TextEditingController(text: aviso.titulo);
  final descCtrl = TextEditingController(text: aviso.descricao);

  final agora0 = DateTime.now();
  final hoje0 = DateTime(agora0.year, agora0.month, agora0.day);
  DateTime expiracao = (aviso.expiracao ?? hoje0.add(const Duration(days: 7)));

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) {
      final mq = MediaQuery.of(ctx);

      final keyboard = mq.viewInsets.bottom;
      final bottomSafe = mq.viewPadding.bottom;
      final bottomPad = math.max(keyboard, bottomSafe);

      return StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomPad),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Editar aviso',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: tituloCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Título',
                      prefixIcon: Icon(Icons.title),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 1,
                    decoration: const InputDecoration(
                      labelText: 'Descrição',
                      prefixIcon: Icon(Icons.description_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.event),
                      label: Text(
                        'Expira em ${DateFormat('dd/MM/yyyy').format(expiracao)}',
                      ),
                      onPressed: () async {
                        final agora = DateTime.now();
                        final first = DateTime(
                          agora.year,
                          agora.month,
                          agora.day,
                        );
                        final last = DateTime(
                          agora.year + 1,
                          agora.month,
                          agora.day,
                        );

                        final initial = expiracao.isAfter(first)
                            ? expiracao
                            : first;

                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: initial,
                          firstDate: first,
                          lastDate: last,
                        );

                        if (picked != null) {
                          setState(() => expiracao = picked);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.save),
                      label: const Text('Salvar alterações'),
                      onPressed: () async {
                        final titulo = tituloCtrl.text.trim();
                        final desc = descCtrl.text.trim();

                        if (titulo.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Informe um título.')),
                          );
                          return;
                        }

                        final exp = expiracao;

                        try {
                          await AvisoService.atualizarAviso(
                            avisoId: aviso.id,
                            titulo: titulo,
                            descricao: desc,
                            expiracao: exp,
                          );

                          if (ctx.mounted) Navigator.pop(ctx);

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Aviso atualizado!')),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Erro ao salvar: $e')),
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
