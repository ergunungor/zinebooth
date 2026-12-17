import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/template_catalog.dart';
import 'package:zine/core/domain/canvas_format.dart';
import 'package:zine/core/domain/template/template.dart';
import 'package:zine/core/domain/template/template_validator.dart';

/// Uygulamayla gelen gerçek şablon dosyaları.
Future<TemplateCatalog> _loadFromDisk() => TemplateCatalog.parse(
  (name) => File('${TemplateCatalog.root}$name').readAsString(),
);

void main() {
  late TemplateCatalog catalog;

  setUpAll(() async => catalog = await _loadFromDisk());

  test('Dikey dilimin şablonları yüklenir', () {
    expect(catalog.all.map((t) => t.id).take(6), [
      'cover',
      'full_photo',
      'stamps_2',
      'stamps_4',
      'stamps_6',
      'back_simple',
    ]);
    // Teması olmayan albümler ilk kapak ve arka kapakla açılır.
    expect(catalog.ofKind(TemplateKind.cover).first.id, 'cover');
    expect(catalog.ofKind(TemplateKind.back).first.id, 'back_simple');
  });

  test('Temalar yüklenir; Hava Postası 8 sayfayla, kapaktan zarfa açılır', () {
    expect(catalog.themes.map((t) => t.id), [
      'airmail',
      'seasons',
      'art',
      'year',
      'collage',
      'classic',
    ]);
    // Seçilebilir her tema bir kapakla açılır; hazır olmayanlar "Yakında".
    for (final theme in catalog.themes) {
      if (!theme.available) continue;
      expect(catalog[theme.startPages.first]!.kind, TemplateKind.cover);
    }
    expect(catalog.theme('collage')!.available, isFalse);
    // Yılımız: 12 sayfa, mektup arka kapaktan hemen önce.
    final year = catalog.theme('year')!;
    expect(year.startPages, hasLength(12));
    expect(year.startPages[10], 'year_letter');
    expect(catalog[year.startPages.last]!.kind, TemplateKind.back);
    for (final id in ['airmail', 'seasons', 'art']) {
      final theme = catalog.theme(id)!;
      expect(theme.available, isTrue);
      expect(theme.startPages, hasLength(8));
      expect(theme.startPages.length % 4, 0, reason: 'kitapçığa hazır');
      expect(catalog[theme.startPages.first]!.kind, TemplateKind.cover);
      expect(catalog[theme.startPages.last]!.kind, TemplateKind.back);
      for (final page in theme.pages) {
        expect(catalog[page]!.family, id, reason: page);
      }
    }
  });

  test('Sayfa stilleri geçerli (font, renk, kalınlık)', () {
    expect(TemplateValidator.validateStyles(catalog.styles), isEmpty);
  });

  test('Her şablon doğrulamadan geçer (güvenli alan, kimlik, stil, renk)', () {
    final issues = [
      for (final t in catalog.all)
        ...TemplateValidator.validate(t, catalog.styles),
    ];
    expect(issues, isEmpty, reason: issues.join('\n'));
  });

  test('Pul varyantları aynı ailede ve doğru sayıda pul taşır', () {
    for (final (id, count) in [
      ('stamps_2', 2),
      ('stamps_4', 4),
      ('stamps_6', 6),
    ]) {
      final t = catalog[id]!;
      expect(t.family, 'stamps');
      expect(
        t.elements.whereType<StampElement>(),
        hasLength(count),
        reason: id,
      );
    }
  });

  test('Pul açıları −3° ile +3° arasında (TEMPLATES_AND_PRINT.md §5)', () {
    for (final t in catalog.all) {
      for (final s in t.elements.whereType<StampElement>()) {
        expect(
          s.box.rotation.abs(),
          lessThanOrEqualTo(3),
          reason: '${t.id}/${s.id}',
        );
      }
    }
  });

  test('Albüm şablonları A5, pul tabakaları A4 (karar 33)', () {
    for (final t in catalog.all) {
      if (t.kind == TemplateKind.social) continue;
      expect(
        t.format,
        t.family == 'sheet' ? CanvasFormat.a4 : CanvasFormat.a5,
        reason: t.id,
      );
    }
  });

  test(
    'Sosyal şablonlar story ya da gönderi; kaynakları albümde var (karar 41)',
    () {
      final year = catalog.theme('year')!;
      expect(year.socials, isNotEmpty);
      for (final id in year.socials) {
        final t = catalog[id]!;
        expect(t.kind, TemplateKind.social, reason: id);
        expect([CanvasFormat.story, CanvasFormat.post], contains(t.format));
        for (final e in t.elements) {
          final source = switch (e) {
            PhotoSlotElement() => e.source,
            TextFieldElement() => e.source,
            _ => null,
          };
          if (source == null) continue;
          expect(
            year.pages,
            contains(source.templateId),
            reason: '$id/${e.id}',
          );
        }
      }
    },
  );

  test('Pul tabakasında pullar düz, kesim çizgili ve birbirine değmez', () {
    for (final id in ['sheet_small', 'sheet_medium', 'sheet_large']) {
      final stamps = catalog[id]!.elements.whereType<StampElement>().toList();
      expect(stamps, isNotEmpty, reason: id);
      for (final a in stamps) {
        expect(a.cut, isTrue, reason: '$id ${a.id}');
        expect(a.box.rotation, 0, reason: '$id ${a.id}');
        for (final b in stamps) {
          if (identical(a, b)) continue;
          final ra = a.box.rect, rb = b.box.rect;
          final apart =
              ra.right + 4 <= rb.left ||
              rb.right + 4 <= ra.left ||
              ra.bottom + 4 <= rb.top ||
              rb.bottom + 4 <= ra.top;
          expect(apart, isTrue, reason: '$id ${a.id}-${b.id}');
        }
      }
    }
  });

  test('Uygulama asset bundle\'ından da yüklenir (pubspec kaydı)', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final fromBundle = await TemplateCatalog.load();
    expect(fromBundle.all.length, catalog.all.length);
  });
}
