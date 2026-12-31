import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:projeto_condomin/shared/widgets/app_bar_padrao.dart';

class ImageViewerPage extends StatelessWidget {
  final String url;
  final String titulo;

  const ImageViewerPage({super.key, required this.url, required this.titulo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarPadrao(titleWidget: Text(titulo)),
      body: PhotoView(
        imageProvider: NetworkImage(url),
        loadingBuilder: (context, event) =>
            const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
