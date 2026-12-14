import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/template_catalog.dart';
import 'package:zine/core/design_system/tokens/app_palette.dart';
import 'package:zine/core/domain/canvas_format.dart';
import 'package:zine/core/domain/geometry.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/domain/localized_text.dart';
import 'package:zine/core/domain/template/page_style.dart';
import 'package:zine/core/domain/template/template.dart';
import 'package:zine/core/page_engine/draw_list.dart';
import 'package:zine/core/page_engine/page_content.dart';
import 'package:zine/core/page_engine/page_layout.dart';

import '../../helpers/page_test_setup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late TemplateCatalog catalog;
  late PageLayoutEngine engine;

  setUpAll(() async {
    await setUpPageEngine();
    catalog = await TemplateCatalog.parse(
      (f) => File('${TemplateCatalog.root}$f').readAsString(),
    );
    engine = PageLayoutEngine(styles: catalog.styles);
  });

  PhotoAsset photo(String id, int w, int h, {String? city}) => PhotoAsset(
    id: id,
    fileName: '$id.jpg',
    previewFileName: '${id}_s.jpg',
    widthPx: w,
    heightPx: h,
    takenAt: DateTime(2026, 9, 14),
    city: city,
  );

  /// Her şablonun bütün yuvaları dolu, uzun metinli bir dergi.
  Issue fullIssue(Template t) {
    final photos = {
      'tall': photo('tall', 3000, 4000, city: 'Kahramanmaraş'),
      'wide': photo('wide', 4000, 3000, city: 'İstanbul'),
    };
    final ids = photos.keys.toList();
    final fills = <String, PhotoFill>{};
    final texts = <String, String>{};
    for (final (i, e) in t.elements.indexed) {
      if (e is PhotoSlotElement || e is StampElement) {
        fills[e.id] = PhotoFill(photoId: ids[i % 2]);
      }
      if (e is StampElement) {
        texts[e.captionKey] = 'Çok uzun bir pul başlığı denemesi';
      }
      if (e is TextFieldElement) {
        texts[e.id] =
            'Ağır ağır çıkacaksın bu merdivenlerden; eteklerinde '
            'güneş rengi bir yığın yaprak.';
      }
    }
    return Issue(
      id: 'i',
      title: 'Lizbon',
      number: 3,
      languageCode: 'tr',
      createdAt: DateTime.utc(2026, 9, 20),
      updatedAt: DateTime.utc(2026, 9, 20),
      photos: photos,
      pages: [
        IssuePage(id: 'p', templateId: t.id, photos: fills, texts: texts),
      ],
    );
  }

  DrawList layoutOf(Template t, Issue issue) => engine.layout(
    t,
    PageContent.resolve(
      issue: issue,
      page: issue.pages.single,
      template: t,
      strings: PageStrings(issue.languageCode),
    ),
  );

  /// Komutun kapladığı alan; metinde yatay genişlik ve taban çizgisi.
  Rect2 bounds(DrawOp op) => switch (op) {
    RectOp() => op.rect,
    GradientOp() => op.rect,
    PathOp() => () {
      final b = op.path.controlBounds;
      final s = op.strokeWidth / 2;
      return Rect2(b.left - s, b.top - s, b.right + s, b.bottom + s);
    }(),
    ImageOp() => op.clip,
    TextLineOp() => Rect2(op.x, op.baseline, op.x + op.width, op.baseline),
    GroupOp() => throw StateError('grup'),
  };

  test('Her şablon, dolu ve uzun içerikle bile güvenli alanda kalır', () {
    for (final t in catalog.all) {
      final list = layoutOf(t, fullIssue(t));
      final safeArea = t.format.safeArea;
      // Metin her zaman güvenli alanda; fotoğraf ve zeminler taşma payına kadar.
      Rect2 areaFor(DrawOp op) =>
          op is TextLineOp ? safeArea : t.format.bleedArea;
      for (final op in list.ops) {
        if (op is GroupOp) {
          // Grup içi döndürülmemiş koordinatta: öğenin kutusunda kalmalı. Kutunun dönmüş
          // hâlinin güvenli alanda olduğunu şablon doğrulayıcısı denetler.
          final element = t.elements.firstWhere(
            (e) => e.box.centerX == op.centerX && e.box.centerY == op.centerY,
          );
          for (final child in op.children) {
            expect(
              element.box.rect.contains(bounds(child), tolerance: 0.01),
              isTrue,
              reason: '${t.id}/${element.id}: ${bounds(child)}',
            );
          }
        } else {
          expect(
            areaFor(op).contains(bounds(op), tolerance: 0.01),
            isTrue,
            reason: '${t.id}: ${op.runtimeType} ${bounds(op)}',
          );
        }
      }
    }
  });

  test('Uzun şehir adı damgada en az 4,5 pt ve halkanın içinde', () {
    final t = catalog['stamps_6']!;
    final list = layoutOf(t, fullIssue(t));
    final postmarkTexts = list.flattened
        .whereType<TextLineOp>()
        .where((op) => op.style.family == 'Inter' && op.style.weight == 600)
        .where((op) => !op.text.startsWith('No.'))
        .toList();
    expect(postmarkTexts, isNotEmpty);
    const minSize = PageLayoutEngine.postmarkMinPt * PageTextStyle.mmPerPt;
    for (final op in postmarkTexts) {
      expect(op.style.size, greaterThanOrEqualTo(minSize - 1e-9));
    }
    final cities = postmarkTexts.where((op) => op.text.startsWith('KAHRAMAN'));
    expect(cities, isNotEmpty);
    for (final op in cities) {
      // 6'lı sayfadaki küçük damgaya tam ad sığmaz: en küçük boyutta kesilir.
      expect(op.text, endsWith('…'));
      expect(op.style.size, closeTo(minSize, 1e-9));
    }
  });

  test('Boş yuva ve ipucu metni basılmaz', () {
    final t = catalog['full_photo']!;
    final issue = Issue(
      id: 'i',
      title: 'Lizbon',
      number: 1,
      languageCode: 'tr',
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      pages: const [IssuePage(id: 'p', templateId: 'full_photo')],
    );
    final list = layoutOf(t, issue);
    expect(list.flattened, isNotEmpty);
    expect(list.flattened.every((op) => !op.printable), isTrue);
    expect(list.flattened.whereType<ImageOp>(), isEmpty);
  });

  group('Kırpma', () {
    const slot = Rect2(10, 10, 110, 60); // 100 × 50

    test('Ortalanmış: yuvayı tam kaplar, oran korunur', () {
      final r = PageLayoutEngine.coverRect(slot, 4000, 3000, Crop.centered);
      expect(r.width, closeTo(100, 1e-9));
      expect(r.height, closeTo(75, 1e-9));
      expect(r.top, closeTo(10 - 12.5, 1e-9));
      expect(r.contains(slot), isTrue);
    });

    test('Merkez kenara çekilince boşluk bırakmaz', () {
      final top = PageLayoutEngine.coverRect(
        slot,
        4000,
        3000,
        const Crop(centerY: 0),
      );
      expect(top.top, closeTo(slot.top, 1e-9));
      final bottom = PageLayoutEngine.coverRect(
        slot,
        4000,
        3000,
        const Crop(centerY: 1),
      );
      expect(bottom.bottom, closeTo(slot.bottom, 1e-9));
    });

    test('Yakınlaştırma ölçeği büyütür, yuva yine dolu', () {
      final r = PageLayoutEngine.coverRect(
        slot,
        3000,
        4000,
        const Crop(centerX: 0.9, centerY: 0.1, zoom: 2),
      );
      expect(r.width, closeTo(200, 1e-9));
      expect(r.contains(slot), isTrue);
    });

    test('Görsel yuvanın oranıyla aynıysa yuvarlama hata vermez', () {
      for (var i = 0; i < 50; i++) {
        final w = 30 + i * 0.37;
        final s = Rect2(10.13, 7.7, 10.13 + w, 7.7 + w * 4 / 3);
        final r = PageLayoutEngine.coverRect(s, 3000, 4000, Crop.centered);
        expect(r.contains(s, tolerance: 1e-6), isTrue);
        expect(math.max(r.width - s.width, 0), lessThan(1e-6));
      }
    });
  });

  group('Yapı taşları (karar 23)', () {
    Template inline(
      List<TemplateElement> elements, {
      Map<String, bool>? toggles,
    }) => Template(
      id: 't',
      name: const LocalizedText({'en': 't'}),
      kind: TemplateKind.inner,
      format: CanvasFormat.a5,
      family: 't',
      background: 'paper',
      elements: elements,
      toggles: toggles ?? const {},
    );

    DrawList draw(Template t, {Map<String, bool> toggles = const {}}) {
      final issue = Issue(
        id: 'i',
        title: 'A',
        number: 1,
        languageCode: 'tr',
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
        pages: [IssuePage(id: 'p', templateId: 't', toggles: toggles)],
      );
      return layoutOf(t, issue);
    }

    test('Şeritler kutuya kırpılır ve renkler sırayla döner', () {
      const b = Box(x: 20, y: 30, w: 60, h: 4);
      final list = draw(
        inline([
          const StripesElement(
            id: 's',
            box: b,
            colors: ['postalRed', 'card'],
            stripeMm: 2,
          ),
        ]),
      );
      final ops = list.ops.cast<PathOp>();
      expect(ops.length, greaterThan(20));
      for (final op in ops) {
        final r = op.path.controlBounds;
        expect(r.left, greaterThanOrEqualTo(b.x - 1e-6));
        expect(r.right, lessThanOrEqualTo(b.x + b.w + 1e-6));
        expect(r.top, greaterThanOrEqualTo(b.y - 1e-6));
        expect(r.bottom, lessThanOrEqualTo(b.y + b.h + 1e-6));
      }
      final colors = ops.map((o) => o.fill).toSet();
      expect(colors, hasLength(2));
      for (var i = 1; i < ops.length; i++) {
        expect(ops[i].fill, isNot(ops[i - 1].fill), reason: 'komşu şeritler');
      }
    });

    test('Dikdörtgene kırpma: dışarıdaki köşeler kenara iner', () {
      final out = PageLayoutEngine.clipToRect([
        (-5, 5),
        (15, 5),
        (15, 8),
        (-5, 8),
      ], const Rect2(0, 0, 10, 10));
      expect(out.map((p) => p.$1).reduce(math.min), 0);
      expect(out.map((p) => p.$1).reduce(math.max), 10);
      expect(
        PageLayoutEngine.clipToRect([
          (20, 20),
          (30, 20),
          (30, 30),
        ], const Rect2(0, 0, 10, 10)),
        isEmpty,
      );
    });

    test(
      'Kutu: dolgu ve çentikli çerçeve kutuda kalır; kesik çerçeve parçalı',
      () {
        const b = Box(x: 14, y: 14, w: 120, h: 40);
        final ticket = draw(
          inline([
            const BoxElement(
              id: 'b',
              box: b,
              fill: 'card',
              stroke: 'line',
              notchAt: 90,
            ),
          ]),
        ).ops.cast<PathOp>();
        expect(ticket, hasLength(2));
        expect(ticket.first.fill, isNotNull);
        expect(ticket.last.stroke, isNotNull);
        for (final op in ticket) {
          final r = op.path.controlBounds;
          expect(r.left, greaterThanOrEqualTo(b.x - 1e-6));
          expect(r.bottom, lessThanOrEqualTo(b.y + b.h + 1e-6));
        }
        final dashed =
            draw(
                  inline([
                    const BoxElement(
                      id: 'd',
                      box: b,
                      stroke: 'line',
                      dashed: true,
                    ),
                  ]),
                ).ops.single
                as PathOp;
        final moves = dashed.path.commands.whereType<MoveTo>().length;
        expect(moves, greaterThan(40), reason: 'her parça ayrı alt yol');
      },
    );

    test('Satırlar: tepeden bir aralık aşağıdan başlar, kutuda biter', () {
      final op =
          draw(
                inline([
                  const LinesElement(
                    id: 'l',
                    box: Box(x: 10, y: 100, w: 50, h: 22.5),
                    spacingMm: 7.5,
                  ),
                ]),
              ).ops.single
              as PathOp;
      final ys = op.path.commands.whereType<MoveTo>().map((m) => m.y).toList();
      expect(ys, hasLength(3));
      expect(ys.first, closeTo(107.5, 1e-9));
      expect(ys.last, closeTo(122.5, 1e-9));
    });

    test('Koşullu öğe sayfa anahtarına göre çizilir ya da gizlenir', () {
      final t = inline(
        [
          const BoxElement(
            id: 'ticket',
            box: Box(x: 20, y: 20, w: 40, h: 20),
            fill: 'card',
            when: ElementCondition(toggle: 'ticket'),
          ),
          const BoxElement(
            id: 'letter',
            box: Box(x: 20, y: 60, w: 40, h: 20),
            fill: 'kraft',
            when: ElementCondition(toggle: 'ticket', on: false),
          ),
        ],
        toggles: const {'ticket': true},
      );
      int? fillOf(DrawList l) => (l.ops.single as PathOp).fill;
      expect(fillOf(draw(t)), AppPalette.card.toARGB32());
      expect(
        fillOf(draw(t, toggles: const {'ticket': false})),
        AppPalette.kraft.toARGB32(),
      );
    });

    test('Hava Postası bileti kapatılınca yerine not alanı gelir', () {
      final t = catalog['airmail_ticket']!;
      Issue withToggle(bool on) => Issue(
        id: 'i',
        title: 'A',
        number: 1,
        languageCode: 'tr',
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
        pages: [
          IssuePage(
            id: 'p',
            templateId: t.id,
            toggles: {'ticket': on},
            texts: const {'route': 'IST → LIS', 'letter': 'Sevgili Deniz'},
          ),
        ],
      );
      List<String> texts(Issue i) => [
        for (final op in layoutOf(t, i).ops)
          if (op is TextLineOp) op.text,
      ];
      expect(texts(withToggle(true)), contains('IST → LIS'));
      expect(texts(withToggle(true)), isNot(contains('Sevgili Deniz')));
      expect(texts(withToggle(false)), contains('Sevgili Deniz'));
      expect(texts(withToggle(false)), isNot(contains('IST → LIS')));
    });
  });
}
