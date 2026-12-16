import 'package:flutter/widgets.dart';

import '../../tokens/app_motion.dart';
import '../../tokens/app_spacing.dart';

/// Bir ekranın kademeli girişlerini tek bir ana bağlar: yalnızca ekran açıldıktan
/// hemen sonra çizilen öğeler kademeli gelir. Kaydırınca sonradan görünen ya da
/// yeniden oluşturulan öğeler animasyonsuz çizilir (liste her kaydırmada "yağmaz").
class AppStaggerGroup extends StatefulWidget {
  const AppStaggerGroup({super.key, required this.child});

  final Widget child;

  @override
  State<AppStaggerGroup> createState() => _AppStaggerGroupState();
}

class _AppStaggerGroupState extends State<AppStaggerGroup> {
  final Stopwatch _clock = Stopwatch()..start();

  @override
  Widget build(BuildContext context) =>
      _StaggerScope(clock: _clock, child: widget.child);
}

class _StaggerScope extends InheritedWidget {
  const _StaggerScope({required this.clock, required super.child});

  final Stopwatch clock;

  /// Bu süreden sonra oluşturulan öğeler animasyonsuz çizilir.
  static const Duration window = Duration(milliseconds: 400);

  bool get open => clock.elapsed < window;

  @override
  bool updateShouldNotify(_StaggerScope oldWidget) => false;
}

/// Liste öğesi girişi: hafif yukarı kayarak belirir; [index] kadar gecikir.
///
/// İlk [maxStaggered] öğeden sonrası aynı gecikmeyle gelir (uzun listede bekletmez).
/// Reduce Motion'da ve [AppStaggerGroup] penceresi kapandıktan sonra animasyonsuz.
class AppStaggerIn extends StatefulWidget {
  const AppStaggerIn({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  static const int maxStaggered = 6;

  @override
  State<AppStaggerIn> createState() => _AppStaggerInState();
}

class _AppStaggerInState extends State<AppStaggerIn>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final motion = AppMotion.of(context);
    final scope = context.getInheritedWidgetOfExactType<_StaggerScope>();
    if (motion.reduceMotion || !(scope?.open ?? true)) return;
    final controller = AnimationController(
      vsync: this,
      duration: motion.springStandardDuration,
    );
    _controller = controller;
    final step = widget.index.clamp(0, AppStaggerIn.maxStaggered);
    Future<void>.delayed(motion.stagger * step, () {
      if (mounted) controller.forward();
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return widget.child;
    final motion = AppMotion.of(context);
    // Hazır geçişler: her karede yalnızca katmanın opaklığı ve konumu değişir,
    // öğe yeniden kurulmaz ya da boyanmaz.
    return FadeTransition(
      opacity: CurvedAnimation(parent: controller, curve: AppMotion.enter),
      child: _RiseTransition(
        rise: CurvedAnimation(
          parent: controller,
          curve: motion.springStandardCurve,
        ),
        child: widget.child,
      ),
    );
  }
}

/// [rise] 0'dan 1'e giderken öğeyi [AppSpacing.sm] aşağıdan yerine taşır.
class _RiseTransition extends AnimatedWidget {
  const _RiseTransition({required Animation<double> rise, required this.child})
    : super(listenable: rise);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rise = listenable as Animation<double>;
    return Transform.translate(
      offset: Offset(0, AppSpacing.sm * (1 - rise.value)),
      child: child,
    );
  }
}
