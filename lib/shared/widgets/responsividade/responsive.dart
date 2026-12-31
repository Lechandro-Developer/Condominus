import 'package:flutter/material.dart';

/// Helper central de responsividade (mobile/tablet/desktop/wide).
/// Use: final r = R.of(context);
class R {
  final BuildContext context;
  final MediaQueryData mq;

  final double w;
  final double h;
  final double shortest;
  final Orientation orientation;

  /// Escala de texto (acessibilidade).
  final double textScale;

  R._(this.context, this.mq)
    : w = mq.size.width,
      h = mq.size.height,
      shortest = mq.size.shortestSide,
      orientation = mq.orientation,
      textScale = mq.textScaler.scale(1);

  static R of(BuildContext context) => R._(context, MediaQuery.of(context));

  // ===== Breakpoints (focados em mobile + tablet) =====
  // Usar shortestSide é mais confiável (evita phone em landscape virar "tablet").
  bool get isSmallPhone => shortest < 360;
  bool get isMobile => shortest < 600;
  bool get isTablet => shortest >= 600 && shortest < 900;

  /// "Desktop" aqui significa tela bem larga (tablets grandes / web / monitores).
  bool get isDesktop => shortest >= 900;

  /// Ultra-wide (normalmente web/desktop, ou iPad muito largo em split/off).
  bool get isWide => w >= 1400;

  bool get isLandscape => orientation == Orientation.landscape;

  // ===== Conteúdo central (evita esticar em telas muito grandes) =====
  double get maxContentWidth {
    if (isWide) return 1240;
    // tablets grandes / iPad Pro landscape
    if (isDesktop) return 1100;
    return double.infinity;
  }

  /// Só aplica centralização quando a tela é realmente larga.
  bool get shouldCenterContent => w >= 980;

  double get minSidePaddingWide => 20;

  /// Centraliza e limita a largura em telas largas (ótimo pra tablets grandes).
  Widget center(Widget child) {
    if (!shouldCenterContent) return child;

    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: minSidePaddingWide),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth),
          child: child,
        ),
      ),
    );
  }

  // ===== Padding padrão (page) =====
  double get pageHPad {
    if (isSmallPhone) return 14;
    if (isMobile) return 16;
    if (isTablet) return 20;
    return 24;
  }

  double get pageVPad {
    if (isSmallPhone) return 14;
    if (isMobile) return 16;
    return 20;
  }

  EdgeInsets get pagePadding =>
      EdgeInsets.symmetric(horizontal: pageHPad, vertical: pageVPad);

  // ===== Gaps =====
  double get gapXs => isSmallPhone ? 5 : (isMobile ? 6 : 8);
  double get gapSm => isSmallPhone ? 7 : (isMobile ? 8 : 10);
  double get gapMd => isSmallPhone ? 10 : (isMobile ? 12 : 14);
  double get gapLg => isSmallPhone ? 14 : (isMobile ? 16 : 18);
  double get gapXl => isSmallPhone ? 18 : (isMobile ? 20 : 24);

  // ===== Grid / colunas (bom pra tablets) =====
  int get gridCols {
    if (isDesktop) return 4;
    if (isTablet) return isLandscape ? 4 : 3;
    return isLandscape ? 3 : 2;
  }

  double get gridChildAspectRatio {
    if (isSmallPhone) return 0.98;
    if (isMobile) return isLandscape ? 1.22 : 1.06;
    if (isTablet) return isLandscape ? 1.30 : 1.16;
    return 1.25;
  }

  // ===== Tipografia (escala segura) =====
  double _clamp(double v, double min, double max) =>
      v < min ? min : (v > max ? max : v);

  /// Mantém acessibilidade, mas evita explodir layouts.
  double get textScaleSafe => _clamp(textScale, 0.90, 1.35);

  double get titleBase {
    if (isSmallPhone) return 17.5;
    if (isMobile) return 18.5;
    if (isTablet) return 20.0;
    return 22.0;
  }

  double get bodyBase {
    if (isSmallPhone) return 13.0;
    if (isMobile) return 13.8;
    if (isTablet) return 14.6;
    return 15.2;
  }

  double get smallBase => isSmallPhone ? 11.5 : (isMobile ? 12.0 : 13.0);

  double get title => _clamp(titleBase, 16, 24) * textScaleSafe;
  double get body => _clamp(bodyBase, 13, 16) * textScaleSafe;
  double get small => _clamp(smallBase, 11, 14) * textScaleSafe;

  // ===== Helpers =====
  T value<T>({required T mobile, T? tablet, T? desktop, T? wide}) {
    if (isWide && wide != null) return wide;
    if (isDesktop && desktop != null) return desktop;
    if (isTablet && tablet != null) return tablet;
    return mobile;
  }
}
