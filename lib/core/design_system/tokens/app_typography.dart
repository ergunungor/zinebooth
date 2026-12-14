import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'app_fonts.dart';

/// Arayüz tipografisi. Renk içermez; renk bileşende verilir.
///
/// Dergi sayfalarının metin stilleri burada değil, şablon verisinde tanımlanır
/// (mm cinsinden, ekran ve PDF için ortak).
@immutable
class AppTypography {
  const AppTypography({
    required this.display,
    required this.h1,
    required this.h2,
    required this.title,
    required this.body,
    required this.bodySmall,
    required this.label,
    required this.button,
    required this.buttonSmall,
    required this.caption,
    required this.overline,
    required this.tabLabel,
    required this.hand,
  });

  /// display ve h1 için Dynamic Type üst sınırı.
  static const double displayMaxScale = 1.3;

  /// Inter dosyalarının en kalını. Bold Text bunu aşmaz (sahte kalınlaştırma olmasın).
  static const FontWeight _sansMaxWeight = FontWeight.w600;

  static final AppTypography regular = AppTypography(
    display: _serif(size: 48, lineHeight: 50, letterSpacing: -1),
    h1: _serif(size: 34, lineHeight: 38, letterSpacing: -0.5),
    h2: _sans(
      size: 22,
      lineHeight: 28,
      weight: FontWeight.w600,
      letterSpacing: -0.26,
    ),
    title: _sans(
      size: 17,
      lineHeight: 22,
      weight: FontWeight.w600,
      letterSpacing: -0.41,
    ),
    body: _sans(
      size: 17,
      lineHeight: 24,
      weight: FontWeight.w400,
      letterSpacing: -0.41,
    ),
    bodySmall: _sans(
      size: 15,
      lineHeight: 20,
      weight: FontWeight.w400,
      letterSpacing: -0.24,
    ),
    label: _sans(
      size: 15,
      lineHeight: 20,
      weight: FontWeight.w500,
      letterSpacing: -0.24,
    ),
    button: _sans(
      size: 17,
      lineHeight: 22,
      weight: FontWeight.w600,
      letterSpacing: -0.41,
    ),
    buttonSmall: _sans(
      size: 15,
      lineHeight: 20,
      weight: FontWeight.w600,
      letterSpacing: -0.24,
    ),
    caption: _sans(
      size: 13,
      lineHeight: 18,
      weight: FontWeight.w400,
      letterSpacing: -0.08,
    ),
    // Mockup'taki "EDGE", "PAPER" etiketleri. Büyük harfe çevirmek için AppTextCase.
    overline: _sans(
      size: 13,
      lineHeight: 16,
      weight: FontWeight.w600,
      letterSpacing: 1.3,
    ),
    // iOS sekme çubuğu etiketi.
    tabLabel: _sans(
      size: 11,
      lineHeight: 13,
      weight: FontWeight.w500,
      letterSpacing: 0.06,
    ),
    hand: const TextStyle(
      fontFamily: AppFonts.hand,
      fontSize: 26,
      height: 30 / 26,
      fontWeight: FontWeight.w400,
      leadingDistribution: TextLeadingDistribution.even,
    ),
  );

  /// Bold Text açıkken kullanılan, bir kez üretilen varyant.
  static final AppTypography boldText = regular.bold();

  /// Büyük dergi başlığı (Instrument Serif).
  final TextStyle display;

  /// Sayfa başlığı (Instrument Serif).
  final TextStyle h1;
  final TextStyle h2;

  /// Gezinme çubuğu başlığı, liste başlığı.
  final TextStyle title;
  final TextStyle body;
  final TextStyle bodySmall;
  final TextStyle label;
  final TextStyle button;
  final TextStyle buttonSmall;
  final TextStyle caption;

  /// Bölüm etiketi; büyük harfle gösterilir.
  final TextStyle overline;

  /// Sekme çubuğu etiketi.
  final TextStyle tabLabel;

  /// El yazısı not (Caveat).
  final TextStyle hand;

  /// Bold Text: Inter stillerinde ağırlık +100 (en fazla 600). Instrument Serif ve Caveat
  /// tek kalınlıkta olduğu için değişmez.
  AppTypography bold() {
    return AppTypography(
      display: display,
      h1: h1,
      h2: _bolder(h2),
      title: _bolder(title),
      body: _bolder(body),
      bodySmall: _bolder(bodySmall),
      label: _bolder(label),
      button: _bolder(button),
      buttonSmall: _bolder(buttonSmall),
      caption: _bolder(caption),
      overline: _bolder(overline),
      tabLabel: _bolder(tabLabel),
      hand: hand,
    );
  }

  static TextStyle _sans({
    required double size,
    required double lineHeight,
    required FontWeight weight,
    required double letterSpacing,
  }) {
    return TextStyle(
      fontFamily: AppFonts.sans,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      leadingDistribution: TextLeadingDistribution.even,
    );
  }

  static TextStyle _serif({
    required double size,
    required double lineHeight,
    required double letterSpacing,
  }) {
    return TextStyle(
      fontFamily: AppFonts.serif,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: FontWeight.w400,
      letterSpacing: letterSpacing,
      leadingDistribution: TextLeadingDistribution.even,
    );
  }

  static TextStyle _bolder(TextStyle style) {
    final value = math.min(style.fontWeight!.value + 100, _sansMaxWeight.value);
    return style.copyWith(fontWeight: FontWeight.values[value ~/ 100 - 1]);
  }
}

extension AppTextStyleX on TextStyle {
  /// Sayı, tarih: sabit genişlikli rakamlar.
  TextStyle get tabular =>
      copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
}
