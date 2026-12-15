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

/// Her photobooth stili (karar 34) PDF'e çizilir. `BOOTH_PDF_OUT` verilirse PDF oraya yazılır
/// (gözle kontrol için).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'On bir photobooth stili PDF\'e çizilir; seçim şerit başına uygulanır',
    () async {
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
      const styles = BoothStyle.values;
      IssuePage page(String id, int from) => IssuePage(
        id: id,
        templateId: 'booth_sheet',
        photos: {
          for (var s = 1; s <= 4; s++)
            for (var f = 1; f <= 4; f++)
              'b$s.$f': const PhotoFill(photoId: 'a'),
        },
        texts: {'b1.caption': 'Moda', 'b5.caption': 'Kumsal'},
        boothStyles: {
          for (var s = 1; s <= 4; s++)
            'b$s': styles[(from + s - 1) % styles.length].name,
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
        pages: [page('1', 0), page('2', 4), page('3', 8)],
      );
      final bytes = await ReadingPdf.build(
        issue: issue,
        catalog: catalog,
        fonts: fonts,
        pathOf: (p) => p.fileName,
        read: (_) async => jpeg,
        creator: 'Zine',
      );
      final out = Platform.environment['BOOTH_PDF_OUT'];
      if (out != null) File(out).writeAsBytesSync(bytes);
      final text = latin1.decode(bytes);
      expect(RegExp(r'/Type\s*/Page\b').allMatches(text).length, 3);
      // İşlenmiş fotoğraflar ayrı görsel olarak gömülür: orijinal + üç işlem.
      expect(RegExp(r'/Subtype\s*/Image\b').allMatches(text).length, 4);
    },
  );
}
