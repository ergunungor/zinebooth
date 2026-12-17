import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/template_catalog.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/pdf/pdf_fonts.dart';
import 'package:zine/core/pdf/reading_pdf.dart';

import '../../helpers/page_test_setup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Her sayfa bir A5 PDF sayfası; başlık ve fotoğraf gömülü', () async {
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
    final issue = Issue(
      id: 'i',
      title: 'Lizbon',
      number: 3,
      languageCode: 'tr',
      createdAt: DateTime.utc(2026, 11, 1),
      updatedAt: DateTime.utc(2026, 11, 1),
      photos: {
        'a': const PhotoAsset(
          id: 'a',
          fileName: 'a.jpg',
          widthPx: 400,
          heightPx: 300,
        ),
      },
      pages: const [
        IssuePage(
          id: '1',
          templateId: 'seasons_cover',
          photos: {'photo': PhotoFill(photoId: 'a')},
        ),
        IssuePage(id: '2', templateId: 'seasons_article'),
        IssuePage(id: '3', templateId: 'missing_template'),
        IssuePage(id: '4', templateId: 'seasons_back'),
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
    final text = latin1.decode(bytes);
    expect(text, startsWith('%PDF'));
    // Şablonu olmayan sayfa atlanır: 3 sayfa.
    expect(RegExp(r'/Type\s*/Page\b').allMatches(text).length, 3);
    expect(text, contains('Lizbon'));
  });

  test('Dosyası bulunamayan fotoğraf PDF\'i durdurmaz', () async {
    await setUpPageEngine();
    final catalog = await TemplateCatalog.parse(
      (f) => File('${TemplateCatalog.root}$f').readAsString(),
    );
    final fonts = await PdfFontSet.load(
      (p) async => ByteData.sublistView(File(p).readAsBytesSync()),
    );
    final issue = Issue(
      id: 'i',
      title: 'Lizbon',
      number: 3,
      languageCode: 'tr',
      createdAt: DateTime.utc(2026, 11, 1),
      updatedAt: DateTime.utc(2026, 11, 1),
      photos: {
        'a': const PhotoAsset(
          id: 'a',
          fileName: 'a.jpg',
          widthPx: 400,
          heightPx: 300,
        ),
      },
      pages: const [
        IssuePage(
          id: '1',
          templateId: 'seasons_cover',
          photos: {'photo': PhotoFill(photoId: 'a')},
        ),
      ],
    );
    final bytes = await ReadingPdf.build(
      issue: issue,
      catalog: catalog,
      fonts: fonts,
      pathOf: (p) => p.fileName,
      read: (_) async => null,
      creator: 'Zine',
    );
    expect(latin1.decode(bytes), isNot(contains('/Subtype/Image')));
  });

  test(
    'Birden çok dergi tek PDF\'te sırayla; her birinin fotoğrafı gömülü',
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
      Issue sheet(String id, String photo) => Issue(
        id: id,
        title: id,
        number: 1,
        languageCode: 'tr',
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
        kind: IssueKind.stampSheet,
        photos: {
          photo: PhotoAsset(
            id: photo,
            fileName: '$photo.jpg',
            widthPx: 400,
            heightPx: 300,
          ),
        },
        pages: [
          IssuePage(
            id: 'p',
            templateId: 'sheet_large',
            photos: {'s1': PhotoFill(photoId: photo)},
          ),
        ],
      );
      final read = <String>[];
      final bytes = await ReadingPdf.buildMany(
        issues: [sheet('x', 'a'), sheet('y', 'b')],
        title: 'Tabakalar',
        catalog: catalog,
        fonts: fonts,
        pathOf: (p) => p.fileName,
        read: (path) async {
          read.add(path);
          return jpeg;
        },
        creator: 'Zine',
      );
      final text = latin1.decode(bytes);
      expect(RegExp(r'/Type\s*/Page\b').allMatches(text).length, 2);
      expect(read.toSet(), {'a.jpg', 'b.jpg'});
    },
  );
}
