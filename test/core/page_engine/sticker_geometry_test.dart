import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/template_catalog.dart';
import 'package:zine/core/domain/canvas_format.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/domain/template/template.dart';
import 'package:zine/core/page_engine/draw_list.dart';
import 'package:zine/core/page_engine/issue_layout.dart';
import 'package:zine/core/page_engine/page_content.dart';
import 'package:zine/core/page_engine/sticker_geometry.dart';

/// Karar 38: sayfaya serbestçe eklenen pul ve şeritler.
void main() {
  late TemplateCatalog catalog;

  setUpAll(() async {
    catalog = await TemplateCatalog.parse(
      (f) => File('${TemplateCatalog.root}$f').readAsString(),
    );
  });

  Issue issueWith(List<IssuePage> pages) => Issue(
    id: 'i',
    title: 'Lizbon',
    number: 1,
    languageCode: 'tr',
    createdAt: DateTime.utc(2026, 9, 20),
    updatedAt: DateTime.utc(2026, 9, 20),
    pages: pages,
  );

  test('Eklenen öğe JSON ile gidip gelir; eski sayfa öğesiz okunur', () {
    const page = IssuePage(
      id: 'p',
      templateId: 'stamps_2',
      stickers: [
        PageSticker(
          id: 'st1',
          kind: StickerKind.booth,
          x: 40,
          y: 90,
          size: StickerSize.large,
          rotation: -12.5,
        ),
      ],
    );
    expect(IssuePage.fromJson(page.toJson(), 'p'), page);
    final old = IssuePage.fromJson({'id': 'p', 'template': 'stamps_2'}, 'p');
    // İlk sürümün hazır eğimi dereceye çevrilir.
    final legacy = PageSticker.fromJson({
      'id': 'st1',
      'kind': 'stamp',
      'x': 10,
      'y': 10,
      'tilt': 'right',
    }, 's');
    expect(legacy.rotation, 3);
    expect(old.stickers, isEmpty);
    expect(page.toJson().containsKey('stickers'), isTrue);
    expect(old.toJson().containsKey('stickers'), isFalse);
  });

  test('Öğe, döndürülmüş hâliyle sayfanın içinde kalır', () {
    const format = CanvasFormat.a5;
    final page = format.bounds;
    for (final kind in StickerKind.values) {
      for (final size in StickerSize.values) {
        for (final rotation in [-90.0, -37.0, 0.0, 15.0, 180.0]) {
          for (final (x, y) in [
            (-50.0, -50.0),
            (500.0, 500.0),
            (74.0, 105.0),
          ]) {
            final s = PageSticker(
              id: 'st1',
              kind: kind,
              x: x,
              y: y,
              size: size,
              rotation: rotation,
            );
            final b = StickerGeometry.boxOf(s, format).rotatedBounds;
            // Sayfadan geniş olan (ör. yatırılmış büyük şerit) o eksende ortalanır.
            if (b.width <= format.width) {
              expect(b.left, greaterThanOrEqualTo(page.left - 1e-9));
              expect(b.right, lessThanOrEqualTo(page.right + 1e-9));
            } else {
              expect((b.left + b.right) / 2, closeTo(format.width / 2, 1e-9));
            }
            if (b.height <= format.height) {
              expect(b.top, greaterThanOrEqualTo(page.top - 1e-9));
              expect(b.bottom, lessThanOrEqualTo(page.bottom + 1e-9));
            } else {
              expect((b.top + b.bottom) / 2, closeTo(format.height / 2, 1e-9));
            }
          }
        }
      }
    }
  });

  test('Eğik pul, merkezi etrafında döndürülmüş grup olarak çizilir', () {
    const sticker = PageSticker(
      id: 'st1',
      kind: StickerKind.stamp,
      x: 74,
      y: 105,
      rotation: 27,
    );
    final issue = issueWith(const [
      IssuePage(id: 'p', templateId: 'stamps_2', stickers: [sticker]),
    ]);
    final plain = layoutIssuePage(
      issueWith(const [IssuePage(id: 'p', templateId: 'stamps_2')]),
      0,
      catalog,
    )!;
    final list = layoutIssuePage(issue, 0, catalog)!;
    expect(list.ops.length, greaterThan(plain.ops.length));
    final group = list.ops.last as GroupOp;
    final box = StickerGeometry.boxOf(sticker, catalog['stamps_2']!.format);
    expect(group.rotation, 27);
    expect(group.centerX, closeTo(box.centerX, 1e-9));
    expect(group.centerY, closeTo(box.centerY, 1e-9));
  });

  test('Eklenen pullar sonraki sayfaların pul numarasını kaydırır', () {
    final stamps = catalog['stamps_2']!.elements
        .whereType<StampElement>()
        .length;
    final issue = issueWith(const [
      IssuePage(
        id: 'a',
        templateId: 'stamps_2',
        stickers: [
          PageSticker(id: 'st1', kind: StickerKind.stamp, x: 74, y: 105),
          PageSticker(id: 'st2', kind: StickerKind.booth, x: 74, y: 105),
        ],
      ),
      IssuePage(id: 'b', templateId: 'stamps_2'),
    ]);
    expect(firstStampNumber(issue, 1, (id) => catalog[id]), stamps + 2);
  });

  test('Döndürme düz konuma yapışır, açı (−180, 180] aralığında kalır', () {
    expect(StickerGeometry.snapRotation(2.5), 0);
    expect(StickerGeometry.snapRotation(-2.9), 0);
    expect(StickerGeometry.snapRotation(359), 0);
    expect(StickerGeometry.snapRotation(5), 5);
    expect(StickerGeometry.snapRotation(270), -90);
  });

  test('Güvenli alan dışına taşma uyarısı', () {
    const format = CanvasFormat.a5;
    const center = PageSticker(
      id: 'st1',
      kind: StickerKind.stamp,
      x: 74,
      y: 105,
    );
    expect(StickerGeometry.outsideSafeArea(center, format), isFalse);
    expect(
      StickerGeometry.outsideSafeArea(center.copyWith(x: 0, y: 0), format),
      isTrue,
    );
  });
}
