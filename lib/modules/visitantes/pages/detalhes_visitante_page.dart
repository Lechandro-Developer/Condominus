import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/models/users_model.dart';
import 'package:projeto_condomin/modules/visitantes/models/visitante_model.dart';
import 'package:projeto_condomin/modules/visitantes/pages/validador/validador_visitante_page.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:qr_flutter/qr_flutter.dart';

class DetalhesVisitantePage extends StatelessWidget {
  final VisitanteModel visitante;
  final UsersModel usuarioLogado;

  const DetalhesVisitantePage({
    super.key,
    required this.visitante,
    required this.usuarioLogado,
  });

  String _roleLabel(String? role) {
    final r = (role ?? '').trim().toLowerCase();
    switch (r) {
      case 'sindico':
        return 'Síndico';
      case 'porteiro':
        return 'Porteiro';
      case 'morador':
        return 'Morador';
      default:
        return 'Morador';
    }
  }

  Future<String?> _buscarBlocoMorador() async {
    final blocoDoConvite = (visitante.bloco ?? '').trim();
    if (blocoDoConvite.isNotEmpty) return blocoDoConvite;

    final moradorId = visitante.moradorId.trim();
    if (moradorId.isEmpty) return null;

    final snap = await FirebaseFirestore.instance
        .collection('users')
        .doc(moradorId)
        .get();

    if (!snap.exists) return null;

    final data = snap.data() ?? {};
    final bloco = (data['bloco'] ?? '').toString().trim();
    return bloco.isEmpty ? null : bloco;
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd/MM/yyyy');
    final dhf = DateFormat('dd/MM/yyyy HH:mm');

    final valido =
        '${df.format(visitante.validoDe)} até ${df.format(visitante.validoAte)}';

    final hf = DateFormat('HH:mm');
    final horario =
        '${hf.format(visitante.validoDe)} às ${hf.format(visitante.validoAte)}';

    final tipoLower = visitante.tipo.trim().toLowerCase();
    final isPrestador = tipoLower == 'prestador';

    final statusLower = visitante.status.trim().toLowerCase();
    final podeQr = statusLower == 'ativo';

    final roleCriador = (visitante.criadoPorRole ?? '').trim().isNotEmpty
        ? visitante.criadoPorRole!.trim().toLowerCase()
        : 'morador';

    final nomeCriador = (visitante.criadoPorNome ?? '').trim().isNotEmpty
        ? visitante.criadoPorNome!.trim()
        : visitante.moradorNome.trim();

    final criadoPorText = (roleCriador == 'morador')
        ? nomeCriador
        : _roleLabel(roleCriador);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBarPadrao(
        titleWidget: const Text("Detalhes do Visitante"),
        actions: [
          if (usuarioLogado.role.trim().toLowerCase() == "sindico" ||
              usuarioLogado.role.trim().toLowerCase() == "porteiro")
            IconButton(
              tooltip: 'Validar código',
              icon: const Icon(Icons.qr_code_scanner_rounded),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ValidadorVisitantePage(
                      usuarioLogado: usuarioLogado,
                      cond: usuarioLogado.cond,
                      codigoInicial: visitante.codigo,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<String?>(
          future: _buscarBlocoMorador(),
          builder: (context, snapshot) {
            final blocoExibicao = (snapshot.data ?? '').trim();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              children: [
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visitante.nome,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Status: ${visitante.status}',
                        style: TextStyle(
                          color: Colors.grey[800],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _line('Tipo', visitante.tipo),
                      if ((visitante.cpf ?? '').trim().isNotEmpty)
                        _line('CPF', (visitante.cpf ?? '').trim()),
                      _line('Validade', valido),
                      if (isPrestador) _line('Horário de Acesso', horario),
                      _line('Código', visitante.codigo),
                      _line('Criado por', criadoPorText),
                      if (visitante.entradaEm != null)
                        _line('Entrou em', dhf.format(visitante.entradaEm!)),
                      if (blocoExibicao.isNotEmpty)
                        _line('Bloco', blocoExibicao),
                      if ((visitante.apartamento ?? '').trim().isNotEmpty)
                        _line('Apartamento', visitante.apartamento!.trim()),
                      if (visitante.placa.trim().isNotEmpty)
                        _line('Placa', visitante.placa.trim()),
                      if (visitante.observacao.trim().isNotEmpty)
                        _line('Observação', visitante.observacao.trim()),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _card(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'QR Code',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 10),
                      if (!podeQr)
                        Text(
                          'QR indisponível: convite não está ativo.',
                          style: TextStyle(color: Colors.grey[700]),
                        )
                      else
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.black.withOpacity(0.06),
                              ),
                            ),
                            child: QrImageView(
                              data: visitante.codigo,
                              size: 220,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
      ),
      child: child,
    );
  }

  Widget _line(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              k,
              style: TextStyle(
                color: Colors.grey[700],
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
