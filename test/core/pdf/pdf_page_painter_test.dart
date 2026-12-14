import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:zine/core/data/template_catalog.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/page_engine/draw_list.dart';
import 'package:zine/core/page_engine/page_content.dart';
import 'package:zine/core/page_engine/page_layout.dart';
import 'package:zine/core/pdf/pdf_fonts.dart';
import 'package:zine/core/pdf/pdf_page_painter.dart';

import '../../helpers/page_test_setup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TemplateCatalog catalog;
  late PdfFontSet fonts;

  setUpAll(() async {
    await setUpPageEngine();
    catalog = await TemplateCatalog.parse(
      (f) => File('${TemplateCatalog.root}$f').readAsString(),
    );
    fonts = await PdfFontSet.load(
      (path) async => ByteData.sublistView(File(path).readAsBytesSync()),
    );
  });

  final asset = PhotoAsset(
    id: 'p1',
    fileName: 'p1.jpg',
    previewFileName: 'p1_s.jpg',
    widthPx: 4,
    heightPx: 3,
    takenAt: DateTime(2026, 11, 4, 21, 40),
    city: 'Alfama',
  );

  DrawList layout(IssuePage page) {
    final issue = Issue(
      id: 'i',
      title: 'Lizbon',
      number: 3,
      languageCode: 'tr',
      createdAt: DateTime.utc(2026, 11, 1),
      updatedAt: DateTime.utc(2026, 11, 1),
      photos: {'p1': asset},
      pages: [page],
    );
    final template = catalog[page.templateId]!;
    final content = PageContent.resolve(
      issue: issue,
      page: page,
      template: template,
      strings: PageStrings('tr'),
      pageNumber: 3,
    );
    return PageLayoutEngine(styles: catalog.styles).layout(template, content);
  }

  /// Sıkıştırmasız PDF metni ve sayfa.
  Future<(String, PdfPage)> render(
    DrawList list, {
    bool withImage = true,
  }) async {
    final doc = PdfDocument(compress: false);
    final images = <String, PdfImage>{
      if (withImage)
        'p1': PdfImage(doc, image: Uint8List(4 * 3 * 4), width: 4, height: 3),
    };
    final page = PdfPagePainter(
      fonts: fonts.bind(doc),
      images: images,
    ).addPage(doc, list);
    return (latin1.decode(await doc.save()), page);
  }

  int glyphs(DrawList list) => list.flattened
      .whereType<TextLineOp>()
      .where((l) => l.printable)
      .expand((l) => l.glyphs)
      .where((g) => g.text.trim().isNotEmpty)
      .length;

  int count(String haystack, String needle) =>
      needle.allMatches(haystack).length;

  const article = IssuePage(
    id: 'a',
    templateId: 'seasons_article',
    texts: {
      'title': 'Alfama’da kaybolmak',
      'quote': '“Şehir her köşede başka bir merdiven çıkarıyor.”',
      'body': 'İlk akşam otelden çıkıp haritaya bakmadan yürüdük.',
    },
  );

  test(
    'Sayfa A5, her basılan harf bir kez ve kendi konumunda çizilir',
    () async {
      final list = layout(
        article.copyWith(photos: {'photo': const PhotoFill(photoId: 'p1')}),
      );
      final (pdf, page) = await render(list);
      expect(page.pageFormat.width, closeTo(148 * PdfPageFormat.mm, 1e-6));
      expect(page.pageFormat.height, closeTo(210 * PdfPageFormat.mm, 1e-6));
      expect(count(pdf, ' BT '), glyphs(list));
      expect(pdf, contains('/Subtype/Image'));
    },
  );

  test('Basılmayan öğeler (ipucu metni, boş yuva) PDF\'e girmez', () async {
    // Başlık boş: yerinde basılmayan ipucu var; fotoğraf yuvası boş.
    final list = layout(
      const IssuePage(id: 'b', templateId: 'seasons_article'),
    );
    expect(list.flattened.any((o) => !o.printable), isTrue);
    final (pdf, _) = await render(list, withImage: false);
    expect(count(pdf, ' BT '), glyphs(list));
    expect(pdf, isNot(contains('/Subtype/Image')));
  });

  test('Caslon fontunda olmayan harf Inter ile gömülür', () async {
    final list = layout(article.copyWith(texts: {'title': 'Pena Sarayı →'}));
    final (pdf, _) = await render(list);
    expect(pdf, contains('LibreCaslonDisplay'));
    expect(pdf, contains('Inter'));
  });
}
