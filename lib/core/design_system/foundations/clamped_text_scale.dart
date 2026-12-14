import 'package:flutter/widgets.dart';

import '../tokens/app_typography.dart';

/// Dynamic Type ölçeğini altındaki metinler için sınırlar.
class ClampedTextScale extends StatelessWidget {
  const ClampedTextScale({
    super.key,
    required this.maxScaleFactor,
    required this.child,
  });

  /// display ve h1 (en fazla 1.3x).
  const ClampedTextScale.display({super.key, required this.child})
    : maxScaleFactor = AppTypography.displayMaxScale;

  /// Dergi sayfası önizlemesi: sayfa basılı ölçüsünde çizilir, sistem metin ölçeği
  /// uygulanmaz (ekran = PDF).
  const ClampedTextScale.page({super.key, required this.child})
    : maxScaleFactor = 1;

  final double maxScaleFactor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      minScaleFactor: maxScaleFactor == 1 ? 1 : 0,
      maxScaleFactor: maxScaleFactor,
      child: child,
    );
  }
}
