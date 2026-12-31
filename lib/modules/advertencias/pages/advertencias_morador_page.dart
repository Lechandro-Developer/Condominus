import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:projeto_condomin/modules/advertencias/pages/detalhes_advertencia_page.dart';
import 'package:projeto_condomin/modules/advertencias/pages/nova_advertencia_page.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';
import 'package:projeto_condomin/shared/widgets/sindico_only.dart';

class AdvertenciasMoradorPage extends StatelessWidget {
  final String userId;
  final String cond;

  const AdvertenciasMoradorPage({
    super.key,
    required this.userId,
    required this.cond,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
      builder: (context, moradorSnapshot) {
        if (moradorSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!moradorSnapshot.hasData || !moradorSnapshot.data!.exists) {
          return const Scaffold(
            body: Center(child: Text('Morador não encontrado')),
          );
        }

        final morador = moradorSnapshot.data!.data() as Map<String, dynamic>;
        final nomeMorador = morador['nome'] ?? 'Morador';

        return Scaffold(
          appBar: AppBarPadrao(
            titleWidget: Text('Advertências - $nomeMorador'),
          ),
          body: SafeArea(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('ocorrencias')
                  .where('cond', isEqualTo: cond)
                  .where('userId', isEqualTo: userId)
                  .orderBy('criadoEm', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('Nenhuma advertência encontrada'),
                  );
                }

                final advertencias = snapshot.data!.docs;

                return ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    MediaQuery.of(context).padding.bottom + 80,
                  ),
                  itemCount: advertencias.length,
                  itemBuilder: (context, index) {
                    final adv = advertencias[index];
                    final data = adv.data() as Map<String, dynamic>;

                    return _AdvertenciaCard(
                      advertenciaId: adv.id,
                      tipo: (data['tipoNome'] ?? 'Sem tipo').toString(),
                      criadoEm: data['criadoEm'],
                    );
                  },
                );
              },
            ),
          ),
          floatingActionButton: SindicoOnly(
            child: Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: FloatingActionButton(
                  heroTag: 'novaAdvertenciaMorador',
                  child: const Icon(Icons.add),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => NovaOcorrenciaPage(
                          moradorId: userId,
                          moradorNome: nomeMorador,
                          apartamento: morador['apartamento'],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AdvertenciaCard extends StatelessWidget {
  final String advertenciaId;
  final String tipo;
  final dynamic criadoEm;

  const _AdvertenciaCard({
    required this.advertenciaId,
    required this.tipo,
    required this.criadoEm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  DetalhesAdvertenciaPage(advertenciaId: advertenciaId),
            ),
          );
        },
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.red.withOpacity(0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(
            Icons.report_problem_rounded,
            color: Colors.red,
            size: 24,
          ),
        ),
        title: Text(
          tipo, 
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            criadoEm != null
                ? DateFormat(
                    'dd/MM/yyyy',
                  ).format((criadoEm as Timestamp).toDate())
                : 'Data não informada',
            style: TextStyle(
              color: Colors.black.withOpacity(0.55),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      ),
    );
  }
}
