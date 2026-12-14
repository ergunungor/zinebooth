import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_elevation.dart';
import '../tokens/app_motion.dart';
import '../tokens/app_typography.dart';

/// Design system token'larına `BuildContext` üzerinden erişim.
extension AppBuildContext on BuildContext {
  /// Tema renkleri; Increase Contrast açıksa yüksek kontrastlı varyant.
  AppColors get colors => MediaQuery.highContrastOf(this)
      ? AppColors.lightHighContrast
      : Theme.of(this).extension<AppColors>()!;

  /// Tipografi; Bold Text açıksa Inter ağırlıkları +100.
  AppTypography get text => MediaQuery.boldTextOf(this)
      ? AppTypography.boldText
      : AppTypography.regular;

  /// Hareket token'ları; Reduce Motion açıksa süreler 0.
  AppMotion get motion => AppMotion.of(this);

  /// Gölge seviyeleri (yalnızca açık tema).
  AppElevation get elevation => AppElevation.light;
}
