import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/template_catalog.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/domain/template/template.dart';
import 'package:zine/core/pdf/pdf_fonts.dart';
import 'package:zine/core/pdf/reading_pdf.dart';

import '../../helpers/page_test_setup.dart';

/// Her pul tipi (karar 32) PDF'e çizilir. `STAMP_PDF_OUT` verilirse PDF oraya yazılır
/// (gözle kontrol için).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Sekiz pul tipi PDF\'e çizilir; seçim pul başına uygulanır', () async {
    await setUpPageEngine();
    final catalog = await TemplateCatalog.parse(
      (f) => File('${TemplateCatalog.root}$f').readAsString(),
    );
    final fonts = await PdfFontSet.load(
      (p) async => ByteData.sublistView(File(p).readAsBytesSync()),
    );
    final jpeg = Uint8List.fromList(
      File('test/fixtures/exif_lisbon.jpg').readAsBytesSync(),
    );
    const styles = StampStyle.values;
    IssuePage page(String id, String template, int count, int from) =>
        IssuePage(
          id: id,
          templateId: template,
          photos: {
            for (var i = 1; i <= count; i++)
              's$i': const PhotoFill(photoId: 'a'),
          },
          texts: {
            for (var i = 1; i <= count; i++) 's$i.caption': 'Moda',
            's1.from': 'Ankara',
          },
          stampStyles: {
            for (var i = 1; i <= count; i++)
              's$i': styles[(from + i - 1) % styles.length].name,
          },
        );
    final issue = Issue(
      id: 'i',
      title: 'Lizbon',
      number: 3,
      languageCode: 'tr',
      createdAt: DateTime.utc(2026, 11, 1),
      updatedAt: DateTime.utc(2026, 11, 1),
      photos: {
        'a': PhotoAsset(
          id: 'a',
          fileName: 'a.jpg',
          widthPx: 400,
          heightPx: 300,
          takenAt: DateTime(2026, 2, 14),
          city: 'İzmir',
        ),
      },
      pages: [
        if (Platform.environment['STAMP_SHEET'] != null)
          page('0', 'sheet_medium', 10, 0),
        page('1', 'stamps_4', 4, 0),
        page('2', 'stamps_4', 4, 4),
        page('3', 'stamps_6', 6, 2),
        page('4', 'stamps_2', 2, 5),
      ],
    );
    final bytes = await ReadingPdf.build(
      issue: issue,
      catalog: catalog,
      fonts: fonts,
      pathOf: (p) => p.fileName,
      read: (_) async => jpeg,
      creator: 'Zine',
    );
    final out = Platform.environment['STAMP_PDF_OUT'];
    if (out != null) File(out).writeAsBytesSync(bytes);
    final text = latin1.decode(bytes);
    expect(
      RegExp(r'/Type\s*/Page\b').allMatches(text).length,
      Platform.environment['STAMP_SHEET'] != null ? 5 : 4,
    );
  });
}
