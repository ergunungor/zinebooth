import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:zine/core/design_system/tokens/app_fonts.dart';
import 'package:zine/core/pdf/pdf_fonts.dart';

void main() {
  late PdfFontSet fonts;

  setUpAll(() async {
    fonts = await PdfFontSet.load(
      (path) async => ByteData.sublistView(File(path).readAsBytesSync()),
    );
  });

  test('Stil → dosya: kalınlık, italik ve tek kalınlıklı aileler', () {
    expect(
      PdfFontSet.assetFor(AppFonts.serif, 400, true),
      endsWith('InstrumentSerif-Italic.ttf'),
    );
    expect(
      PdfFontSet.assetFor(AppFonts.serif, 600, false),
      endsWith('InstrumentSerif-Regular.ttf'),
    );
    expect(
      PdfFontSet.assetFor(AppFonts.sans, 600, true),
      endsWith('Inter-SemiBold.ttf'),
    );
    expect(
      PdfFontSet.assetFor(AppFonts.hand, 500, false),
      endsWith('Caveat-Regular.ttf'),
    );
  });

  test('Her ailenin dosyaları AppFonts.faces ile birebir aynı', () {
    final fromPdf = <String, Set<(int, bool)>>{};
    for (final (family, weight, italic) in PdfFontSet.faces) {
      (fromPdf[family] ??= {}).add((weight, italic));
    }
    expect(fromPdf, AppFonts.faces);
    expect(AppFonts.byName.values.toSet(), AppFonts.faces.keys.toSet());
  });

  test('Eksik kalınlık en yakına, eksik italik düze iner', () {
    expect(
      PdfFontSet.assetFor(AppFonts.archivoWide, 400, false),
      endsWith('ArchivoExpanded-ExtraBold.ttf'),
    );
    expect(
      PdfFontSet.assetFor(AppFonts.bodoni, 600, true),
      endsWith('BodoniModa-Italic.ttf'),
    );
    expect(
      PdfFontSet.assetFor(AppFonts.figtree, 500, true),
      endsWith('Figtree-Medium.ttf'),
    );
    expect(
      PdfFontSet.assetFor('Bilinmeyen', 500, false),
      endsWith('Inter-Medium.ttf'),
    );
  });

  test('Bütün dosyalarda Türkçe harfler var', () {
    final binding = fonts.bind(PdfDocument());
    for (final (family, weight, italic) in PdfFontSet.faces) {
      final f = binding.fontFor(family, weight, italic, 'a');
      expect(
        PdfFontBinding.covers(f.font, 'çğıİöşüÇĞÖŞÜâîû'),
        isTrue,
        reason: '$family $weight ${italic ? 'italik' : ''}',
      );
    }
  });

  test('Türkçe harfler kendi fontunda; "→" serifte yok, Inter\'e düşer', () {
    final binding = fonts.bind(PdfDocument());
    for (final family in [AppFonts.serif, AppFonts.hand, AppFonts.sans]) {
      final f = binding.fontFor(family, 400, false, 'ğ');
      expect(
        PdfFontBinding.covers(f.font, 'çğıİöşüÇĞÖŞÜ'),
        isTrue,
        reason: family,
      );
    }
    final serif = binding.fontFor(AppFonts.serif, 400, false, 'a');
    final arrow = binding.fontFor(AppFonts.serif, 400, false, '→');
    expect(identical(serif, arrow), isFalse);
    expect(PdfFontBinding.covers(arrow.font, '→'), isTrue);
    // Aynı dosya belgeye bir kez gömülür.
    expect(
      identical(serif, binding.fontFor(AppFonts.serif, 400, false, 'b')),
      isTrue,
    );
  });
}
