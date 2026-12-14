import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:zine/core/domain/canvas_format.dart';
import 'package:zine/core/domain/geometry.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/page_engine/draw_list.dart';
import 'package:zine/core/pdf/pdf_photos.dart';

void main() {
  PhotoAsset photo(String id, int w, int h) =>
      PhotoAsset(id: id, fileName: '$id.jpg', widthPx: w, heightPx: h);

  DrawList page(List<DrawOp> ops) =>
      DrawList(format: CanvasFormat.a5, background: 0xFFFFFFFF, ops: ops);

  ImageOp image(String id, Rect2 dest) =>
      ImageOp(photoId: id, clip: dest, dest: dest);

  test(
    'Kısa kenar: basılı boyut × 300 dpi; en büyük kullanım; büyütme yok',
    () {
      // 4032×3024 (4:3) fotoğraf 100×75 mm'ye basılıyor: 75 mm → 886 px.
      final photos = {'a': photo('a', 4032, 3024), 'b': photo('b', 800, 600)};
      final sides = PdfPhotos.shortSides([
        page([image('a', const Rect2(0, 0, 100, 75))]),
        page([
          // Döndürülmüş grubun içinde, daha büyük basılmış.
          GroupOp(
            centerX: 50,
            centerY: 50,
            rotation: 4,
            children: [image('a', const Rect2(0, 0, 160, 120))],
          ),
          // Küçük fotoğraf büyük basılıyor: orijinalde kalır.
          image('b', const Rect2(0, 0, 148, 111)),
        ]),
      ], photos);
      expect(sides['a'], (120 / 25.4 * 300).ceil());
      expect(sides['b'], 600);
    },
  );

  test(
    'Gömme: büyük fotoğraf küçültülür, küçük olan orijinaliyle girer',
    () async {
      final jpeg = Uint8List.fromList(
        File('test/fixtures/exif_rotated.jpg').readAsBytesSync(),
      );
      final calls = <(String, int)>[];
      final doc = PdfDocument();
      final images = await PdfPhotos.embed(
        doc,
        shortSides: {'a': 900, 'b': 600, 'missing': 10},
        photos: {'a': photo('a', 4032, 3024), 'b': photo('b', 800, 600)},
        pathOf: (p) => p.fileName,
        read: (_) async => jpeg,
        shrink: (path, side) async {
          calls.add((path, side));
          return jpeg;
        },
      );
      expect(calls, [('a.jpg', 900)]);
      expect(images.keys, unorderedEquals(['a', 'b']));
    },
  );

  test('Küçültme başarısızsa orijinal gömülür', () async {
    final jpeg = Uint8List.fromList(
      File('test/fixtures/exif_lisbon.jpg').readAsBytesSync(),
    );
    final images = await PdfPhotos.embed(
      PdfDocument(),
      shortSides: {'a': 900},
      photos: {'a': photo('a', 4032, 3024)},
      pathOf: (p) => p.fileName,
      read: (_) async => jpeg,
      shrink: (_, _) async => null,
    );
    expect(images, contains('a'));
  });

  test(
    'Orijinal gömülürken EXIF yönü uygulanır (ekrandaki ölçüyle aynı)',
    () async {
      // 64×48 piksel, EXIF yönü 6: ekranda 48×64 (issue_store_test).
      final bytes = File('test/fixtures/exif_rotated.jpg').readAsBytesSync();
      const w = 48, h = 64;
      final images = await PdfPhotos.embed(
        PdfDocument(),
        shortSides: {'a': w},
        photos: {'a': photo('a', w, h)},
        pathOf: (p) => p.fileName,
        read: (_) async => bytes,
        shrink: (_, _) async => fail('küçültülmemeli'),
      );
      final image = images['a']!;
      expect(image.orientation, isNot(PdfImageOrientation.topLeft));
      expect((image.width, image.height), (w, h));
    },
  );
}
