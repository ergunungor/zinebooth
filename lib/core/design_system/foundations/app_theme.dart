import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_fonts.dart';
import '../tokens/app_typography.dart';

/// Uygulamanın tek teması (açık). Karanlık mod şimdilik yok (DECISIONS.md).
///
/// Bold Text ve Increase Contrast bu katmanda uygulanmaz (tema `MediaQuery` olmadan kurulur);
/// ekranlar bunları `context.text` ve `context.colors` üzerinden alır.
abstract final class AppTheme {
  static final ThemeData light = _build(AppColors.light);

  static ThemeData _build(AppColors c) {
    final text = AppTypography.regular;
    final textTheme = TextTheme(
      bodyLarge: text.body,
      bodyMedium: text.body,
      bodySmall: text.bodySmall,
      labelLarge: text.label,
      titleMedium: text.title,
    ).apply(bodyColor: c.textPrimary, displayColor: c.textPrimary);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: AppFonts.sans,
      colorScheme: ColorScheme(
        brightness: Brightness.light,
        primary: c.brand,
        onPrimary: c.onBrand,
        secondary: c.accent,
        onSecondary: c.onBrand,
        error: c.error,
        onError: c.onError,
        surface: c.surface,
        onSurface: c.textPrimary,
        outline: c.borderControl,
        outlineVariant: c.border,
        surfaceTint: Colors.transparent,
      ),
      scaffoldBackgroundColor: c.canvas,
      canvasColor: c.canvas,
      dividerColor: c.border,
      textTheme: textTheme,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const CupertinoPageTransitionsBuilder(),
        },
      ),
      cupertinoOverrideTheme: NoDefaultCupertinoThemeData(
        brightness: Brightness.light,
        primaryColor: c.brand,
        primaryContrastingColor: c.onBrand,
        scaffoldBackgroundColor: c.canvas,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.brand,
        selectionColor: c.brand.withAlpha(0x40),
        selectionHandleColor: c.brand,
      ),
      extensions: [c],
    );
  }
}
