import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class AppAnimations {
  // 🔹 Durações padrão
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration normal = Duration(milliseconds: 350);
  static const Duration slow = Duration(milliseconds: 500);

  // 🔹 Curvas padrão
  static const Curve easeIn = Curves.easeIn;
  static const Curve easeOut = Curves.easeOut;
  static const Curve easeInOut = Curves.easeInOut;

  /// ✅ Flag global: se true, reduz/desliga animações automaticamente
  static bool lowEndMode = false;

  /// ✅ Flag para evitar registrar callback mais de uma vez
  static bool _initialized = false;

  /// ✅ Contadores para heurística de jank
  static int _badFrames = 0;
  static int _totalFrames = 0;

  /// ✅ Ajuste: quantos itens animar no máximo
  static int maxAnimatedItems = 12;

  /// 🔥 Chame isso 1 vez no main():
  /// AppAnimations.init();
  static void init() {
    if (_initialized) return;
    _initialized = true;

    SchedulerBinding.instance.addTimingsCallback((List<FrameTiming> timings) {
      // Se já entrou em low-end mode, não precisa continuar processando
      if (lowEndMode) return;

      for (final t in timings) {
        _totalFrames++;

        final total = t.totalSpan.inMilliseconds;
        // 16ms ~ 60fps, 33ms ~ 30fps. Vamos considerar ruim >= 24ms
        if (total >= 24) _badFrames++;
      }

      // Só decide depois de uma amostra mínima
      if (_totalFrames >= 120) {
        final ratio = _badFrames / _totalFrames;

        // Heurística:
        // se >= 20% dos frames estão ruins, desliga animações
        if (ratio >= 0.20) {
          lowEndMode = true;

          // reduz ainda mais custo em listas
          maxAnimatedItems = 0;
        } else {
          // mantém, mas pode reduzir um pouco se estiver no limite
          // (opcional) ratio >= 0.10 -> reduz animação de lista
          if (ratio >= 0.10) {
            maxAnimatedItems = 6;
          }
        }
      }
    });
  }

  static bool _reduceMotionFromSystem(BuildContext context) {
    // Se o usuário ativou “Remover animações” no SO
    final mq = MediaQuery.maybeOf(context);
    if (mq == null) return false;
    return mq.disableAnimations;
  }

  static bool _shouldAnimate(BuildContext context) {
    if (lowEndMode) return false;
    if (_reduceMotionFromSystem(context)) return false;
    return true;
  }

  /// 🔹 Fade + Slide (cards, telas, blocos)
  static Widget fadeSlide({
    required Widget child,
    int index = 0,
    Offset beginOffset = const Offset(0, 0.15),
    Duration duration = normal,
  }) {
    return Builder(
      builder: (context) {
        if (!_shouldAnimate(context)) return child;

        final extraDelayMs = (index * 35).clamp(0, 220);
        final total = duration + Duration(milliseconds: extraDelayMs);

        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: total,
          curve: easeOut,
          child: child, // ✅ evita rebuild do child a cada frame
          builder: (context, value, builtChild) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(
                  beginOffset.dx * (1 - value),
                  beginOffset.dy * (1 - value),
                ),
                child: builtChild,
              ),
            );
          },
        );
      },
    );
  }

  /// 🔹 AnimatedSwitcher padrão (troca de filtros, estados)
  static Widget switcher({
    required Widget child,
    Key? key,
    Duration duration = normal,
  }) {
    return Builder(
      builder: (context) {
        if (!_shouldAnimate(context)) return child;

        return AnimatedSwitcher(
          duration: duration,
          switchInCurve: easeOut,
          switchOutCurve: easeIn,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.015, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: key == null ? child : KeyedSubtree(key: key, child: child),
        );
      },
    );
  }

  /// 🔹 Lista animada (ListView)
  static Widget animatedList({
    required int itemCount,
    required IndexedWidgetBuilder itemBuilder,
    EdgeInsets padding = EdgeInsets.zero,
    Offset beginOffset = const Offset(0, 0.06),
    ScrollController? controller,
  }) {
    return ListView.builder(
      controller: controller,
      padding: padding,
      itemCount: itemCount,
      itemBuilder: (context, index) {
        final item = itemBuilder(context, index);

        if (!_shouldAnimate(context)) return item;

        final limit = maxAnimatedItems;
        if (limit <= 0 || index >= limit) return item;

        return fadeSlide(index: index, beginOffset: beginOffset, child: item);
      },
    );
  }
}
