import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/template_catalog.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/page_engine/draw_list.dart';
import 'package:zine/core/pdf/booklet_pdf.dart';
import 'package:zine/core/pdf/pdf_fonts.dart';

import '../../helpers/page_test_setup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TemplateCatalog catalog;

  setUpAll(() async {
    await setUpPageEngine();
    catalog = await TemplateCatalog.parse(
      (f) => File('${TemplateCatalog.root}$f').readAsString(),
    );
  });

  Issue issue(String theme, List<String> templates) => Issue(
    id: 'i',
    title: 'Lizbon',
    number: 3,
    languageCode: 'tr',
    createdAt: DateTime.utc(2026, 11, 1),
    updatedAt: DateTime.utc(2026, 11, 1),
    themeId: theme,
    pages: [
      for (final (i, t) in templates.indexed)
        IssuePage(id: '$i', templateId: t),
    ],
  );

  bool says(DrawList page, String text) =>
      page.flattened.whereType<TextLineOp>().any((op) => op.text == text);

  test('6 sayfa: temanın iki notlar sayfası arka kapaktan önce', () {
    final pages = BookletPdf.pages(
      issue('seasons', [
        'seasons_cover',
        'seasons_contents',
        'seasons_full',
        'seasons_article',
        'seasons_grid4',
        'seasons_back',
      ]),
      catalog,
    );
    expect(pages, hasLength(8));
    expect(says(pages[5], 'Notlar') && says(pages[6], 'Notlar'), isTrue);
    expect(says(pages[7], 'Notlar'), isFalse);
    // Notlar sayfasının numarası kitapçıktaki yeri.
    expect(says(pages[5], '06'), isTrue);
  });

  test('Temasız albüm ortak notlar sayfasını kullanır', () {
    final pages = BookletPdf.pages(
      issue('classic', ['cover', 'back_simple']),
      catalog,
    );
    expect(pages, hasLength(4));
    expect(says(pages[1], 'Notlar'), isTrue);
  });

  test('PDF: 8 sayfa yatay A4 yaprakların 4 yüzü', () async {
    final fonts = await PdfFontSet.load(
      (p) async => ByteData.sublistView(File(p).readAsBytesSync()),
    );
    final bytes = await BookletPdf.build(
      issue: issue('airmail', [
        'airmail_cover',
        'airmail_ticket',
        'airmail_photo',
        'airmail_stamps_4',
        'airmail_stamps_2',
        'airmail_back',
      ]),
      catalog: catalog,
      fonts: fonts,
      pathOf: (p) => p.fileName,
      read: (_) async => null,
      creator: 'Zine',
    );
    final text = latin1.decode(bytes);
    expect(RegExp(r'/Type\s*/Page\b').allMatches(text).length, 4);
    if (Platform.environment['BOOKLET_PDF'] case final path?) {
      File(path).writeAsBytesSync(bytes);
    }
  });
}
