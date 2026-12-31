import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class DetalhesAdvertenciaPage extends StatelessWidget {
  final String advertenciaId;

  const DetalhesAdvertenciaPage({super.key, required this.advertenciaId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppBarPadrao(
        titulo: 'Detalhes da Advertência',
        titleWidget: Text('Detalhes Advertência'),
      ),
      body: SafeArea(
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('ocorrencias')
              .doc(advertenciaId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.data!.exists) {
              return const Center(child: Text('Ocorrência não encontrada'));
            }

            final data = snapshot.data!.data() as Map<String, dynamic>;
            final tipoNome = (data['tipoNome'] ?? data['tipo'] ?? 'Outros')
                .toString();
            final valor = (data['valor'] as num?)?.toDouble();
            final bloco = (data['bloco'] ?? '').toString().trim();
            final apartamento = (data['apartamento'] ?? '-').toString();

            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _infoCard(
                    title: 'Morador',
                    value: data['moradorNome'] ?? 'Não informado',
                  ),

                  if (bloco.isNotEmpty) _infoCard(title: 'Bloco', value: bloco),

                  _infoCard(title: 'Apartamento', value: apartamento),

                  _infoCard(
                    title: 'Tipo',
                    value: valor == null ? tipoNome : tipoNome,
                  ),

                  _infoCard(
                    title: 'Valor',
                    value: valor == null
                        ? 'Sem valor'
                        : 'R\$ ${valor.toStringAsFixed(2)}',
                  ),

                  const SizedBox(height: 16),

                  const Text(
                    'Descrição',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      data['descricao'] ?? 'Sem descrição',
                      style: const TextStyle(fontSize: 15),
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

  Widget _infoCard({required String title, required String value}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black12)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
