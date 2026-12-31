import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/models/users_model.dart';
import 'package:projeto_condomin/modules/visitantes/models/visitante_model.dart';
import 'package:projeto_condomin/modules/visitantes/pages/criar/criar_visitante_page.dart';
import 'package:projeto_condomin/modules/visitantes/pages/detalhes_visitante_page.dart';
import 'package:projeto_condomin/modules/visitantes/services/visitante_service.dart';
import 'package:projeto_condomin/shared/widgets/app_animations.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class VisitantesMoradorPage extends StatefulWidget {
  final UsersModel morador;
  const VisitantesMoradorPage({super.key, required this.morador});

  @override
  State<VisitantesMoradorPage> createState() => _VisitantesMoradorPageState();
}

class _VisitantesMoradorPageState extends State<VisitantesMoradorPage> {
  String filtroTipo = 'Todos';
  String filtroStatus = 'Ativos';

  final _service = VisitantesService();

  final _df = DateFormat('dd/MM');
  final _dfHora = DateFormat('HH:mm');

  final _buscaCtrl = TextEditingController();
  String _termoBusca = '';

  @override
  void initState() {
    super.initState();
    _buscaCtrl.addListener(() {
      setState(() => _termoBusca = _buscaCtrl.text);
    });
  }

  @override
  void dispose() {
    _buscaCtrl.dispose();
    super.dispose();
  }

  String? _tipoFirestore() {
    switch (filtroTipo) {
      case 'Visitantes':
        return 'visitante';
      case 'Prestadores':
        return 'prestador';
      default:
        return null;
    }
  }

  String? _statusFirestore() {
    switch (filtroStatus) {
      case 'Ativos':
        return 'ativo';
      case 'Usados':
        return 'usado';
      case 'Cancelados':
        return 'cancelado';
      default:
        return null;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'ativo':
        return Colors.blue;
      case 'usado':
        return Colors.green;
      case 'cancelado':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'ativo':
        return 'Ativo';
      case 'usado':
        return 'Usado';
      case 'cancelado':
        return 'Cancelado';
      default:
        return status;
    }
  }

  bool _isExpirado(VisitanteModel v, DateTime agoraLocal) {
    if (v.status.trim().toLowerCase() != 'ativo') return false;
    return v.validoAte.toLocal().isBefore(agoraLocal);
  }

  String _norm(String s) {
    final v = s.trim().toLowerCase();
    const map = {
      'á': 'a',
      'à': 'a',
      'â': 'a',
      'ã': 'a',
      'é': 'e',
      'è': 'e',
      'ê': 'e',
      'í': 'i',
      'ì': 'i',
      'î': 'i',
      'ó': 'o',
      'ò': 'o',
      'ô': 'o',
      'õ': 'o',
      'ú': 'u',
      'ù': 'u',
      'û': 'u',
      'ç': 'c',
    };
    final sb = StringBuffer();
    for (final ch in v.split('')) {
      sb.write(map[ch] ?? ch);
    }
    return sb.toString();
  }

  bool _matchBusca(VisitanteModel v, String termo) {
    final t = _norm(termo);
    if (t.isEmpty) return true;

    final nome = _norm(v.nome);
    final cpf = _norm(v.cpf ?? '');
    final placa = _norm(v.placa);
    final codigo = _norm(v.codigo);
    final bloco = _norm(v.bloco ?? '');
    final apartamento = _norm(v.apartamento ?? '');

    return nome.contains(t) ||
        cpf.contains(t) ||
        placa.contains(t) ||
        codigo.contains(t) ||
        bloco.contains(t) ||
        apartamento.contains(t);
  }

  Future<void> _confirmarCancelar(VisitanteModel v) async {
    if (v.status.trim().toLowerCase() != 'ativo') return;
    if (v.moradorId.trim() != widget.morador.id.trim()) return;

    final agora = DateTime.now().toLocal();
    if (_isExpirado(v, agora)) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Cancelar visitante'),
          ],
        ),
        content: Text(
          'Tem certeza que deseja cancelar o convite de "${v.nome}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancelar convite'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await _service.cancelarVisitante(
        cond: widget.morador.cond,
        visitanteId: v.id,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Convite cancelado.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Erro ao cancelar: $e')));
    }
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

  Widget _tipoDropdown() {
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
          value: filtroTipo,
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
            DropdownMenuItem(value: 'Visitantes', child: Text('Visitantes')),
            DropdownMenuItem(value: 'Prestadores', child: Text('Prestadores')),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() => filtroTipo = value);
            }
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Todos'),
              _buildDropdownSelected(label: 'Visitantes'),
              _buildDropdownSelected(label: 'Prestadores'),
            ];
          },
        ),
      ),
    );
  }

  Widget _statusDropdown() {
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
          value: filtroStatus,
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
            DropdownMenuItem(value: 'Ativos', child: Text('Ativos')),
            DropdownMenuItem(value: 'Usados', child: Text('Usados')),
            DropdownMenuItem(value: 'Expirados', child: Text('Expirados')),
            DropdownMenuItem(value: 'Cancelados', child: Text('Cancelados')),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() => filtroStatus = value);
            }
          },
          selectedItemBuilder: (context) {
            return [
              _buildDropdownSelected(label: 'Ativos'),
              _buildDropdownSelected(label: 'Usados'),
              _buildDropdownSelected(label: 'Expirados'),
              _buildDropdownSelected(label: 'Cancelados'),
            ];
          },
        ),
      ),
    );
  }

  Widget _header({required int total}) {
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
                  Icons.badge_outlined,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Visitantes',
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
              InkWell(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CriarVisitantePage(
                        cond: widget.morador.cond,
                        usuarioLogado: widget.morador,
                      ),
                    ),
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
            controller: _buscaCtrl,
            decoration: InputDecoration(
              hintText: 'Buscar por nome, CPF, placa, código, bloco, ap...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _buscaCtrl.text.trim().isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _buscaCtrl.clear();
                        setState(() => _termoBusca = '');
                      },
                    ),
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
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildFiltroComTitulo(
                  titulo: 'Status',
                  child: _statusDropdown(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildFiltroComTitulo(
                  titulo: 'Tipo',
                  child: _tipoDropdown(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final morador = widget.morador;

    final tipo = _tipoFirestore();
    final status = (filtroStatus == 'Expirados') ? 'ativo' : _statusFirestore();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: const AppBarPadrao(titulo: 'Visitantes'),
      body: SafeArea(
        child: StreamBuilder<List<VisitanteModel>>(
          stream: _service.listarDoMorador(
            cond: morador.cond,
            moradorId: morador.id,
            status: status,
            tipo: tipo,
          ),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return AppAnimations.switcher(
                key: const ValueKey('loading_visitantes_morador'),
                child: const Center(child: CircularProgressIndicator()),
              );
            }

            final listaOriginal = snapshot.data ?? [];
            final agora = DateTime.now().toLocal();

            final listaBusca = listaOriginal
                .where((v) => _matchBusca(v, _termoBusca))
                .toList();

            final lista = (() {
              if (filtroStatus == 'Expirados') {
                return listaBusca.where((v) => _isExpirado(v, agora)).toList();
              }

              if (filtroStatus == 'Ativos') {
                return listaBusca
                    .where(
                      (v) =>
                          v.status.trim().toLowerCase() == 'ativo' &&
                          !_isExpirado(v, agora),
                    )
                    .toList();
              }

              return listaBusca;
            })();

            DateTime soDia(DateTime d) => DateTime(d.year, d.month, d.day);
            final hoje = soDia(agora);

            int rankDia(DateTime d) {
              final dia = soDia(d);
              if (dia == hoje) return 0;
              if (dia.isAfter(hoje)) return 1;
              return 2;
            }

            lista.sort((a, b) {
              final ra = rankDia(a.validoDe);
              final rb = rankDia(b.validoDe);
              if (ra != rb) return ra.compareTo(rb);
              if (ra == 2) return b.validoDe.compareTo(a.validoDe);
              return a.validoDe.compareTo(b.validoDe);
            });

            final items = <dynamic>[];
            String? ultimoDiaKey;

            String diaKey(DateTime d) =>
                '${d.year.toString().padLeft(4, '0')}-'
                '${d.month.toString().padLeft(2, '0')}-'
                '${d.day.toString().padLeft(2, '0')}';

            String tituloDia(DateTime d) {
              final dia = soDia(d);
              if (dia == hoje) return 'Hoje';
              if (dia == hoje.add(const Duration(days: 1))) {
                return 'Amanhã';
              }
              return DateFormat('dd/MM/yyyy').format(d);
            }

            for (final v in lista) {
              final key = diaKey(v.validoDe);
              if (key != ultimoDiaKey) {
                items.add(tituloDia(v.validoDe));
                ultimoDiaKey = key;
              }
              items.add(v);
            }

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                children: [
                  _header(total: lista.length),
                  Expanded(
                    child: lista.isEmpty
                        ? _estadoVazio(msg: 'Nenhum convite encontrado.')
                        : ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: items.length,
                            itemBuilder: (_, i) {
                              final item = items[i];

                              if (item is String) {
                                return Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    2,
                                    10,
                                    2,
                                    8,
                                  ),
                                  child: Text(
                                    item,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                );
                              }

                              final v = item as VisitanteModel;
                              final card = _cardVisitante(v, agoraLocal: agora);

                              if (i < 10) {
                                return AppAnimations.fadeSlide(
                                  index: i,
                                  child: card,
                                );
                              }
                              return card;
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

  Widget _cardVisitante(VisitanteModel v, {required DateTime agoraLocal}) {
    final expirado = _isExpirado(v, agoraLocal);

    final pillText = expirado ? 'Expirado' : _statusLabel(v.status);
    final pillColor = expirado ? Colors.orange : _statusColor(v.status);

    final validade =
        '${_df.format(v.validoDe)} • até • ${_df.format(v.validoAte)}';
    final validadeHora =
        '${_dfHora.format(v.validoDe)} • até • ${_dfHora.format(v.validoAte)}';

    final tipo = v.tipo.trim().toLowerCase() == 'prestador'
        ? 'Prestador'
        : 'Visitante';

    final bloco = (v.bloco ?? '').trim();
    final apartamento = (v.apartamento ?? '').trim();

    final local = [
      if (bloco.isNotEmpty) 'Bloco $bloco',
      if (apartamento.isNotEmpty) 'Ap $apartamento',
    ].join(' • ');

    final podeCancelar =
        v.status.trim().toLowerCase() == 'ativo' &&
        !expirado &&
        v.moradorId.trim() == widget.morador.id.trim();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetalhesVisitantePage(
                visitante: v,
                usuarioLogado: widget.morador,
              ),
            ),
          );
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.badge_outlined, color: Color(0xFF6A5AE0)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      v.nome,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (podeCancelar) ...[
                    _btnCancelar(onPressed: () => _confirmarCancelar(v)),
                    const SizedBox(width: 8),
                  ],
                  _pill(text: pillText, color: pillColor),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '$tipo • Código: ${v.codigo}',
                style: TextStyle(
                  color: Colors.grey[800],
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (local.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  local,
                  style: TextStyle(
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                'Data: $validade',
                style: TextStyle(
                  color: Colors.deepPurple[700],
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              if (v.tipo.trim().toLowerCase() == 'prestador') ...[
                Text(
                  'Horário: $validadeHora',
                  style: TextStyle(
                    color: Colors.deepPurple[700],
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill({required String text, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _btnCancelar({required VoidCallback onPressed}) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.10),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.red.withOpacity(0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.close_rounded, size: 18, color: Colors.red[700]),
            const SizedBox(width: 6),
            Text(
              'Cancelar',
              style: TextStyle(
                color: Colors.red[700],
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _estadoVazio({required String msg}) {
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
                Icons.inbox_rounded,
                size: 34,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              msg,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[700],
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
