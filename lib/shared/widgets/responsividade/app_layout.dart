import 'package:flutter/material.dart';

import 'responsive.dart';

class AppLayout extends StatelessWidget {
  final Widget child;
  final bool safeArea;
  final EdgeInsets? padding;

  /// Se true, já envolve com SingleChildScrollView (evita overflow).
  final bool scroll;

  /// Permite customizar physics se quiser.
  final ScrollPhysics? physics;

  const AppLayout({
    super.key,
    required this.child,
    this.safeArea = true,
    this.padding,
    this.scroll = false,
    this.physics,
  });

  ScrollPhysics _defaultPhysics(BuildContext context) {
    final platform = Theme.of(context).platform;
    final isIOS =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
    return isIOS
        ? const BouncingScrollPhysics()
        : const ClampingScrollPhysics();
  }

  @override
  Widget build(BuildContext context) {
    final r = R.of(context);

    Widget content = Padding(padding: padding ?? r.pagePadding, child: child);

    // Centraliza e limita width em telas grandes (tablets muito largos / web).
    content = r.center(content);

    if (scroll) {
      content = SingleChildScrollView(
        physics: physics ?? _defaultPhysics(context),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: content,
      );
    }

    if (safeArea) content = SafeArea(child: content);

    return content;
  }
}
