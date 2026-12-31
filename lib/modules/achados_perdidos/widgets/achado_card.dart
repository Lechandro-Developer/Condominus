import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/achado_model.dart';
import 'status_badge.dart';

class AchadoCard extends StatelessWidget {
  final AchadoModel item;
  final VoidCallback onTap;

  const AchadoCard({super.key, required this.item, required this.onTap});

  bool get _isNovo {
    final now = DateTime.now();
    return now.difference(item.criadoEm).inDays <= 3 &&
        item.status == 'encontrado';
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd/MM/yyyy');
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              blurRadius: 18,
              offset: const Offset(0, 8),
              color: Colors.black.withOpacity(0.06),
            ),
          ],
          border: Border.all(color: Colors.black.withOpacity(0.06)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // imagem
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 140,
                  width: double.infinity,
                  color: Colors.deepPurple.withOpacity(0.05),
                  alignment: Alignment.center,
                  child: item.imagemUrl == null
                      ? Icon(
                          Icons.inventory_2_rounded,
                          size: 42,
                          color: Colors.deepPurple.withOpacity(0.35),
                        )
                      : CachedNetworkImage(
                          imageUrl: item.imagemUrl!,
                          fit: BoxFit.cover,

                          // ⚡ muito mais leve
                          memCacheWidth: 500,
                          maxWidthDiskCache: 800,

                          // ⚡ sem fade pesado
                          fadeInDuration: const Duration(milliseconds: 80),

                          // ⚡ placeholder leve (sem spinner)
                          placeholder: (context, url) =>
                              Container(color: Colors.grey.shade200),

                          // ⚡ erro leve
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.place_rounded,
                        size: 16,
                        color: Colors.black.withOpacity(0.55),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.local,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.black.withOpacity(0.65),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: Colors.black.withOpacity(0.55),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        df.format(item.criadoEm),
                        style: TextStyle(
                          color: Colors.black.withOpacity(0.65),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  StatusBadge(status: item.status, isNovo: _isNovo),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
