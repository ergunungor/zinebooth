import 'dart:math' as math;

/// Baskı ölçüleri (TEMPLATES_AND_PRINT.md §2). Tüm ölçüler milimetre.
abstract final class PrintSpec {
  static const double mmPerInch = 25.4;

  /// A5, dikey.
  static const double pageWidthMm = 148;
  static const double pageHeightMm = 210;

  /// Kitapçık kâğıdı: yatay A4, bir yüzüne yan yana iki A5 sayfa.
  static const double sheetWidthMm = 297;
  static const double sheetHeightMm = 210;

  /// Her kenardan güvenli alan payı.
  static const double safeMarginMm = 10;

  /// Pul tabakası (karar 33): dikey A4 çıkartma kağıdı ve yazıcının basamadığı kenar.
  static const double a4WidthMm = 210;
  static const double a4HeightMm = 297;
  static const double sheetMarginMm = 8;

  /// Taşma payı; yalnızca matbaa için okuma PDF'inde.
  static const double bleedMm = 3;

  /// Fotoğraflar için hedef çözünürlük.
  static const double targetDpi = 300;

  /// Bunun altında "baskıda bulanık çıkabilir" uyarısı. **Varsayım** (PRODUCT.md).
  static const double lowResolutionDpi = 200;

  static double get safeWidthMm => pageWidthMm - 2 * safeMarginMm;
  static double get safeHeightMm => pageHeightMm - 2 * safeMarginMm;

  /// [widthPx] × [heightPx] bir fotoğraf, [slotWidthMm] × [slotHeightMm] bir yuvayı
  /// kaplayacak şekilde (cover) ve [zoom] kadar yakınlaştırılarak yerleştirildiğinde
  /// baskıdaki etkin çözünürlüğü.
  ///
  /// Cover yerleşimde yuvayı ilk dolduran kenar sınırlayıcıdır: o kenardaki piksel sayısı
  /// yuvanın o kenarına yayılır.
  static double effectiveDpi({
    required int widthPx,
    required int heightPx,
    required double slotWidthMm,
    required double slotHeightMm,
    double zoom = 1,
  }) {
    assert(widthPx > 0 && heightPx > 0);
    assert(slotWidthMm > 0 && slotHeightMm > 0 && zoom >= 1);
    final dpi = math.min(
      widthPx * mmPerInch / slotWidthMm,
      heightPx * mmPerInch / slotHeightMm,
    );
    return dpi / zoom;
  }
}
