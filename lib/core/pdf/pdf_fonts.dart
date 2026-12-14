import 'dart:typed_data';

import 'package:pdf/pdf.dart';

import '../design_system/tokens/app_fonts.dart';

/// PDF'e gömülen fontlar: ekranla aynı dosyalar (`assets/fonts/`).
///
/// Bir harf seçilen fontta yoksa, ekrandaki kural gibi aynı kalınlıktaki Inter'e düşer
/// (`TextLayoutEngine` → `fontFamilyFallback`).
class PdfFontSet {
  PdfFontSet._(this._files);

  /// [load] bir asset yolunu okur (uygulamada `rootBundle.load`, testte dosya).
  static Future<PdfFontSet> load(
    Future<ByteData> Function(String asset) load,
  ) async {
    final files = <String, ByteData>{
      for (final path in _assets.values.toSet()) path: await load(path),
    };
    return PdfFontSet._(files);
  }

  final Map<String, ByteData> _files;

  static const String _dir = 'assets/fonts';

  /// (aile, kalınlık, italik) → dosya. Anahtarlar [AppFonts.faces] ile aynıdır.
  static const Map<(String, int, bool), String> _assets = {
    (AppFonts.serif, 400, false): '$_dir/InstrumentSerif-Regular.ttf',
    (AppFonts.serif, 400, true): '$_dir/InstrumentSerif-Italic.ttf',
    (AppFonts.sans, 400, false): '$_dir/Inter-Regular.ttf',
    (AppFonts.sans, 500, false): '$_dir/Inter-Medium.ttf',
    (AppFonts.sans, 600, false): '$_dir/Inter-SemiBold.ttf',
    (AppFonts.hand, 400, false): '$_dir/Caveat-Regular.ttf',
    (AppFonts.caslonDisplay, 400, false):
        '$_dir/LibreCaslonDisplay-Regular.ttf',
    (AppFonts.caslonText, 400, false): '$_dir/LibreCaslonText-Regular.ttf',
    (AppFonts.caslonText, 400, true): '$_dir/LibreCaslonText-Italic.ttf',
    (AppFonts.hanken, 400, false): '$_dir/HankenGrotesk-Regular.ttf',
    (AppFonts.hanken, 500, false): '$_dir/HankenGrotesk-Medium.ttf',
    (AppFonts.hanken, 600, false): '$_dir/HankenGrotesk-SemiBold.ttf',
    (AppFonts.bodoni, 400, false): '$_dir/BodoniModa-Regular.ttf',
    (AppFonts.bodoni, 400, true): '$_dir/BodoniModa-Italic.ttf',
    (AppFonts.bodoni, 600, false): '$_dir/BodoniModa-SemiBold.ttf',
    (AppFonts.archivoWide, 800, false): '$_dir/ArchivoExpanded-ExtraBold.ttf',
    (AppFonts.archivoWide, 900, false): '$_dir/ArchivoExpanded-Black.ttf',
    (AppFonts.figtree, 400, false): '$_dir/Figtree-Regular.ttf',
    (AppFonts.figtree, 500, false): '$_dir/Figtree-Medium.ttf',
    (AppFonts.figtree, 600, false): '$_dir/Figtree-SemiBold.ttf',
  };

  /// Test için: dosyası olan bütün (aile, kalınlık, italik) üçlüleri.
  static Iterable<(String, int, bool)> get faces => _assets.keys;

  /// Stile karşılık gelen dosya. Tam eşleşme yoksa: italik yoksa düz, kalınlık yoksa
  /// ailedeki en yakın kalınlık; aile bilinmiyorsa Inter. Şablon doğrulaması
  /// ([AppFonts.faces]) şablonların hep tam eşleşmesini sağlar.
  static String assetFor(String family, int weight, bool italic) {
    final exact = _assets[(family, weight, italic)];
    if (exact != null) return exact;
    final own = _assets.keys.where((k) => k.$1 == family).toList();
    if (own.isEmpty) return assetFor(AppFonts.sans, weight, false);
    final sameStyle = own.where((k) => k.$3 == italic).toList();
    final pool = sameStyle.isEmpty ? own : sameStyle;
    pool.sort((a, b) => (a.$2 - weight).abs().compareTo((b.$2 - weight).abs()));
    return _assets[pool.first]!;
  }

  /// Bir PDF belgesi için font örnekleri (her dosya belgeye bir kez gömülür).
  PdfFontBinding bind(PdfDocument document) =>
      PdfFontBinding._(document, _files);
}

/// Tek bir belgeye bağlı fontlar.
class PdfFontBinding {
  PdfFontBinding._(this._document, this._files);

  final PdfDocument _document;
  final Map<String, ByteData> _files;
  final Map<String, PdfTtfFont> _fonts = {};

  PdfTtfFont _font(String asset) =>
      _fonts[asset] ??= PdfTtfFont(_document, _files[asset]!);

  /// [grapheme]'i çizecek font: stilin fontu, harf orada yoksa aynı kalınlıkta Inter.
  PdfTtfFont fontFor(String family, int weight, bool italic, String grapheme) {
    final primary = _font(PdfFontSet.assetFor(family, weight, italic));
    if (family == AppFonts.sans || covers(primary.font, grapheme)) {
      return primary;
    }
    return _font(PdfFontSet.assetFor(AppFonts.sans, weight, false));
  }

  /// Fontta [text]'in bütün karakterleri var mı (boşluklar hariç).
  static bool covers(TtfParser font, String text) => text.runes.every(
    (r) => r == 0x20 || font.charToGlyphIndexMap.containsKey(r),
  );
}
