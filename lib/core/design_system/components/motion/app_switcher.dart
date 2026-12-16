import 'package:flutter/widgets.dart';

import '../../tokens/app_motion.dart';

/// İçerik değişiminde yaylanan çapraz geçiş: yeni içerik hafif büyüyerek belirir.
///
/// Çocuğun anahtarı değişince çalışır (ör. `ValueKey(style)`). Reduce Motion'da anında.
class AppSwitcher extends StatelessWidget {
  const AppSwitcher({super.key, required this.child, this.scale = true});

  final Widget child;

  /// Kapalıyken yalnızca çapraz geçiş (bütün bir sayfa gibi büyük içerik için).
  final bool scale;

  /// Giren içeriğin başlangıç ölçeği.
  static const double _fromScale = 0.96;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    if (motion.reduceMotion) return child;
    return AnimatedSwitcher(
      duration: motion.springStandardDuration,
      reverseDuration: motion.exitOf(motion.standard),
      switchInCurve: Curves.linear,
      switchOutCurve: AppMotion.exit,
      layoutBuilder: (current, previous) =>
          Stack(alignment: Alignment.center, children: [...previous, ?current]),
      transitionBuilder: (child, animation) {
        final spring = CurvedAnimation(
          parent: animation,
          curve: motion.springStandardCurve,
        );
        final fade = CurvedAnimation(parent: animation, curve: AppMotion.enter);
        if (!scale) return FadeTransition(opacity: fade, child: child);
        return FadeTransition(
          opacity: fade,
          child: ScaleTransition(
            scale: Tween<double>(begin: _fromScale, end: 1).animate(spring),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}
