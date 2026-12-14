import 'package:flutter/foundation.dart';

import '../json_reader.dart';

/// Metnin büyük/küçük harf dönüşümü. Büyük harf dile duyarlıdır (AppTextCase).
enum TextCaseMode { none, upper }

/// Dergi sayfasındaki bir metin stili (DECISIONS.md, karar 12).
///
/// Boyutlar punto (1 pt = 25.4 / 72 mm). Font ve renk adla verilir; adlar `AppFonts.byName`
/// ve `AppPalette.byName` içinde tanımlıdır (doğrulayıcı kontrol eder).
@immutable
class PageTextStyle {
  const PageTextStyle({
    required this.font,
    required this.sizePt,
    required this.color,
    this.weight = 400,
    this.italic = false,
    this.lineHeight = 1.2,
    this.tracking = 0,
    this.textCase = TextCaseMode.none,
  });

  factory PageTextStyle.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    final style = PageTextStyle(
      font: r.string('font'),
      sizePt: r.number('sizePt'),
      color: r.string('color'),
      weight: r.has('weight') ? r.integer('weight') : 400,
      italic: r.optBool('italic', false),
      lineHeight: r.optNumber('lineHeight', 1.2),
      tracking: r.optNumber('tracking', 0),
      textCase: r.optEnum('case', TextCaseMode.values, TextCaseMode.none),
    );
    if (style.sizePt <= 0 || style.lineHeight <= 0) {
      throw JsonFormatException(path, 'sizePt ve lineHeight pozitif olmalı');
    }
    if (style.weight < 100 || style.weight > 900 || style.weight % 100 != 0) {
      throw JsonFormatException(
        '$path.weight',
        '100 ile 900 arasında, 100\'ün katı olmalı',
      );
    }
    return style;
  }

  static const double mmPerPt = 25.4 / 72;

  /// `serif`, `sans`, `hand`.
  final String font;
  final double sizePt;

  /// Palet rengi adı.
  final String color;
  final int weight;
  final bool italic;

  /// Satır yüksekliği, font boyutunun katı.
  final double lineHeight;

  /// Harf aralığı, font boyutunun katı (em). -0.01 = %1 sıkı.
  final double tracking;
  final TextCaseMode textCase;

  PageTextStyle withColor(String color) => PageTextStyle(
    font: font,
    sizePt: sizePt,
    color: color,
    weight: weight,
    italic: italic,
    lineHeight: lineHeight,
    tracking: tracking,
    textCase: textCase,
  );

  /// Tuval biriminde font boyutu (baskıda mm).
  double get sizeUnits => sizePt * mmPerPt;
}

/// `page_styles.json`: ad → stil.
@immutable
class PageStyleSheet {
  const PageStyleSheet(this.styles);

  factory PageStyleSheet.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    return PageStyleSheet(r.map('styles', PageTextStyle.fromJson));
  }

  final Map<String, PageTextStyle> styles;

  PageTextStyle? operator [](String name) => styles[name];
}
