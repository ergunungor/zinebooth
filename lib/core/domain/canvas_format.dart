import 'geometry.dart';
import 'print_spec.dart';

/// Çıktı türü.
enum CanvasOutput {
  /// Baskı: PDF, birim = mm.
  pdf,

  /// Sosyal: PNG, birim = [CanvasFormat.pxPerUnit] piksel.
  png,
}

/// Şablonun çizildiği tuval (DECISIONS.md, karar 13).
///
/// Tüm şablon ölçüleri bu biçimin biriminde verilir. Baskıda birim milimetredir. Sosyal
/// biçimlerde 1 birim = 10 piksel (genişlik 108 birim = 1080 px), böylece punto cinsinden
/// metin boyutları iki dünyada da benzer oranda kalır.
enum CanvasFormat {
  a5(
    width: PrintSpec.pageWidthMm,
    height: PrintSpec.pageHeightMm,
    safe: EdgeInsets2.all(PrintSpec.safeMarginMm),
    output: CanvasOutput.pdf,
    bleed: PrintSpec.bleedMm,
  ),

  /// Pul tabakası: dikey A4 çıkartma kağıdı, taşma payı yok (karar 33).
  a4(
    width: PrintSpec.a4WidthMm,
    height: PrintSpec.a4HeightMm,
    safe: EdgeInsets2.all(PrintSpec.sheetMarginMm),
    output: CanvasOutput.pdf,
  ),

  /// Story, Reels, TikTok (9:16). **Varsayım:** güvenli alan, sosyal şablonlardan önce
  /// güncel kaynaklardan doğrulanacak (TEMPLATES_AND_PRINT.md, "Sosyal biçimler").
  story(
    width: 108,
    height: 192,
    safe: EdgeInsets2(top: 25, right: 6, bottom: 34, left: 6),
    output: CanvasOutput.png,
  ),

  /// Gönderi (4:5). **Varsayım:** güvenli alan doğrulanacak.
  post(
    width: 108,
    height: 135,
    safe: EdgeInsets2.all(6),
    output: CanvasOutput.png,
  ),

  /// Kare (1:1). **Varsayım:** güvenli alan doğrulanacak.
  square(
    width: 108,
    height: 108,
    safe: EdgeInsets2.all(6),
    output: CanvasOutput.png,
  );

  const CanvasFormat({
    required this.width,
    required this.height,
    required this.safe,
    required this.output,
    this.bleed = 0,
  });

  /// Tuval birimi.
  final double width;
  final double height;
  final EdgeInsets2 safe;
  final CanvasOutput output;

  /// Kenara kadar uzanan fotoğraf ve zeminlerin sayfa dışına taşma payı (karar 25).
  /// Ekranda ve ev baskısında sayfa kenarında kesilir; matbaa PDF'inde basılır.
  final double bleed;

  /// PNG çıktısında birim başına piksel.
  static const double pxPerUnit = 10;

  Rect2 get bounds => Rect2(0, 0, width, height);

  Rect2 get safeArea =>
      Rect2(safe.left, safe.top, width - safe.right, height - safe.bottom);

  /// Taşma payıyla birlikte sayfa.
  Rect2 get bleedArea => Rect2(-bleed, -bleed, width + bleed, height + bleed);

  /// PNG çıktısının piksel ölçüsü (baskı biçiminde anlamsız).
  (int, int) get pixelSize =>
      ((width * pxPerUnit).round(), (height * pxPerUnit).round());
}
