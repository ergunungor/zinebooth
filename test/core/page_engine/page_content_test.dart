import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:zine/core/data/template_catalog.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/page_engine/page_content.dart';

Issue _issue(String lang, List<IssuePage> pages, {bool withCity = true}) =>
    Issue(
      id: 'i',
      title: 'Lizbon',
      number: 3,
      languageCode: lang,
      createdAt: DateTime.utc(2026, 9, 20, 12),
      updatedAt: DateTime.utc(2026, 9, 20, 12),
      photos: {
        'p1': PhotoAsset(
          id: 'p1',
          fileName: 'p1.jpg',
          previewFileName: 'p1_s.jpg',
          widthPx: 3000,
          heightPx: 4000,
          takenAt: DateTime(2026, 11, 6, 18),
          city: withCity ? 'istanbul' : null,
        ),
        'p2': PhotoAsset(
          id: 'p2',
          fileName: 'p2.jpg',
          previewFileName: 'p2_s.jpg',
          widthPx: 4000,
          heightPx: 3000,
          takenAt: DateTime(2026, 9, 14),
          city: withCity ? 'Lizbon' : null,
        ),
      },
      pages: pages,
    );

void main() {
  late TemplateCatalog catalog;

  setUpAll(() async {
    await initializeDateFormatting();
    catalog = await TemplateCatalog.parse(
      (f) => File('${TemplateCatalog.root}$f').readAsString(),
    );
  });

  PageContent resolve(Issue issue, int pageIndex, {String? lang}) {
    final page = issue.pages[pageIndex];
    return PageContent.resolve(
      issue: issue,
      page: page,
      template: catalog[page.templateId]!,
      strings: PageStrings(lang ?? issue.languageCode),
      firstStampNumber: firstStampNumber(issue, pageIndex, (id) => catalog[id]),
    );
  }

  group('Otomatik metinler', () {
    test('Kapak: dergi adı, sayı satırı ve özet (tr)', () {
      final c = resolve(
        _issue('tr', const [IssuePage(id: 'a', templateId: 'cover')]),
        0,
      );
      expect(c.texts['title'], 'Lizbon');
      expect(c.texts['issueLine'], 'Sayı 03 · Eylül 2026');
      expect(c.texts['coverLine'], 'Bu sayıda: 2 şehir, 2 fotoğraf.');
    });

    test('Kapak (en) ve şehirsiz özet', () {
      final c = resolve(
        _issue('en', const [
          IssuePage(id: 'a', templateId: 'cover'),
        ], withCity: false),
        0,
      );
      expect(c.texts['issueLine'], 'Issue 03 · September 2026');
      expect(c.texts['coverLine'], 'In this issue: 2 photos.');
    });

    test('Arka kapak: imza ve dergiden dolan damga', () {
      final c = resolve(
        _issue('tr', const [IssuePage(id: 'a', templateId: 'back_simple')]),
        0,
      );
      expect(c.texts['credit'], 'ZineBooth ile yapıldı');
      final pm = c.postmarks['postmark']!;
      // En son tarih; şehirler eşit sayıdaysa ilk gelen.
      expect(pm.date, '06 KAS 26');
      expect(pm.city, 'istanbul');
    });

    test('Damga tarihi dile göre ve dile duyarlı büyük harfle', () {
      final d = DateTime(2026, 11, 6);
      expect(PageStrings('tr').postmarkDate(d), '06 KAS 26');
      expect(PageStrings('en').postmarkDate(d), '06 NOV 26');
      expect(PageStrings('tr').postmarkDate(DateTime(2026, 4, 1)), '01 NİS 26');
    });
  });

  group('Öncelik', () {
    test(
      'Kullanıcının metni otomatik değerin önüne geçer; boş metin de geçerli',
      () {
        final c = resolve(
          _issue('tr', const [
            IssuePage(
              id: 'a',
              templateId: 'cover',
              texts: {'title': 'Porto', 'coverLine': ''},
            ),
          ]),
          0,
        );
        expect(c.texts['title'], 'Porto');
        expect(c.texts['coverLine'], '', reason: 'bilerek boş bırakıldı');
        expect(
          c.placeholders['coverLine'],
          'Bu sayıda…',
          reason: 'editör ipucu',
        );
        expect(c.placeholders.containsKey('title'), isFalse);
      },
    );

    test('Boş alt yazı yalnızca ipucu taşır', () {
      final c = resolve(
        _issue('en', const [IssuePage(id: 'a', templateId: 'full_photo')]),
        0,
      );
      expect(c.texts['caption'], '');
      expect(c.placeholders['caption'], 'Caption (optional)');
    });
  });

  group('Pullar', () {
    final pages = [
      const IssuePage(
        id: 'a',
        templateId: 'stamps_2',
        photos: {
          's1': PhotoFill(photoId: 'p1'),
          's2': PhotoFill(photoId: 'p2'),
        },
        toggles: {'s2.postmark': false},
        texts: {'s1.caption': 'Moda'},
      ),
      const IssuePage(id: 'b', templateId: 'full_photo'),
      const IssuePage(
        id: 'c',
        templateId: 'stamps_4',
        photos: {'s1': PhotoFill(photoId: 'p2')},
        texts: {'s2.number': 'No. 100'},
      ),
    ];

    test('Numaralar sayfalar boyunca sürer; kullanıcı değiştirebilir', () {
      final issue = _issue('tr', pages);
      final first = resolve(issue, 0);
      expect(first.texts['s1.number'], 'No. 001');
      expect(first.texts['s2.number'], 'No. 002');
      final third = resolve(issue, 2);
      expect(third.texts['s1.number'], 'No. 003');
      expect(third.texts['s2.number'], 'No. 100');
      expect(third.texts['s3.number'], 'No. 005');
    });

    test('Damga fotoğraftan dolar; kapatılabilir; fotoğrafsız pulda yok', () {
      final issue = _issue('tr', pages);
      final first = resolve(issue, 0);
      expect(first.postmarks['s1']!.city, 'istanbul');
      expect(first.postmarks['s1']!.date, '06 KAS 26');
      expect(first.postmarks.containsKey('s2'), isFalse, reason: 'kapalı');
      expect(first.texts['s1.caption'], 'Moda');
      expect(first.texts['s2.caption'], '');

      final third = resolve(issue, 2);
      expect(third.postmarks.keys, ['s1'], reason: 'diğer pullar boş');
    });
  });

  group('Hava Postası otomatik alanları', () {
    test('Tarih aralığı, fotoğraf ve şehir sayısı, sayfa numarası', () {
      final issue = _issue('tr', const [
        IssuePage(id: 'a', templateId: 'airmail_ticket'),
      ]);
      final c = PageContent.resolve(
        issue: issue,
        page: issue.pages.single,
        template: catalog['airmail_ticket']!,
        strings: PageStrings('tr'),
        pageNumber: 3,
      );
      expect(c.texts['dates'], '14 EYL–06 KAS');
      expect(c.texts['photoCount'], '2');
      expect(c.texts['cityCount'], '2');
      expect(c.texts['folio'], '03');
      expect(c.toggles, {'ticket': true});
    });

    test('Şehir bilgisi yoksa şehir sayısı boş kalır', () {
      final issue = _issue('en', const [
        IssuePage(
          id: 'a',
          templateId: 'airmail_ticket',
          toggles: {'ticket': false, 'unknown': true},
        ),
      ], withCity: false);
      final c = resolve(issue, 0);
      expect(c.texts['cityCount'], '');
      expect(c.toggles, {
        'ticket': false,
      }, reason: 'yalnızca şablonun anahtarları');
    });

    test('Aynı ay ve tek gün biçimleri', () {
      final s = PageStrings('en');
      expect(
        s.dateRange(DateTime(2026, 11, 4), DateTime(2026, 11, 7)),
        '04–07 NOV',
      );
      expect(
        s.dateRange(DateTime(2026, 11, 4), DateTime(2026, 11, 4, 20)),
        '04 NOV',
      );
    });
  });

  group('Mevsim', () {
    test('Ay sınırları ve diller', () {
      final tr = PageStrings('tr'), en = PageStrings('en');
      expect(tr.season(DateTime(2026, 12, 1)), 'Kış 2026');
      expect(tr.season(DateTime(2027, 2, 28)), 'Kış 2027');
      expect(tr.season(DateTime(2026, 3, 1)), 'İlkbahar 2026');
      expect(tr.season(DateTime(2026, 8, 31)), 'Yaz 2026');
      expect(en.season(DateTime(2026, 11, 30)), 'Autumn 2026');
    });

    test(
      'Kapak: fotoğraf tarihlerinin ortancası, yoksa oluşturulma tarihi',
      () {
        final page = const IssuePage(id: 'c', templateId: 'seasons_cover');
        // Fotoğraflar Eylül ve Kasım'da; ortanca (ikinci) Kasım → sonbahar.
        expect(
          resolve(_issue('tr', [page]), 0).texts['season'],
          'Sonbahar 2026',
        );
        final empty = Issue(
          id: 'e',
          title: 'Boş',
          number: 1,
          languageCode: 'en',
          createdAt: DateTime(2026, 7, 1),
          updatedAt: DateTime(2026, 7, 1),
          pages: [page],
        );
        expect(resolve(empty, 0).texts['season'], 'Summer 2026');
      },
    );
  });

  group('Mevsim istatistik ve künye', () {
    test('Etiketli sayılar', () {
      expect(PageStrings('tr').photoCountLine(47), '47 fotoğraf');
      expect(PageStrings('en').photoCountLine(1), '1 photo');
      expect(PageStrings('en').cityCountLine(2), '2 cities');
    });

    test('Künye: sıra, şehir, saat; eksik parça atlanır', () {
      final s = PageStrings('tr');
      expect(
        s.photoLabel(1, city: 'Alfama', time: DateTime(2026, 11, 4, 21, 40)),
        '01 · Alfama, 21.40',
      );
      expect(s.photoLabel(2, time: DateTime(2026, 11, 4, 9, 5)), '02 · 09.05');
      expect(s.photoLabel(3), '03');
    });

    test(
      'Izgarada her künye kendi yuvasının fotoğrafından, albüm sırasıyla',
      () {
        PhotoFill f(String id) => PhotoFill(photoId: id);
        final issue = _issue('tr', [
          IssuePage(
            id: 'a',
            templateId: 'seasons_full',
            photos: {'photo': f('p2')},
          ),
          IssuePage(
            id: 'b',
            templateId: 'seasons_grid4',
            photos: {'p1': f('p2'), 'p2': f('p1')},
          ),
        ]);
        final texts = resolve(issue, 1).texts;
        expect(texts['l1'], '01 · Lizbon, 00.00');
        expect(texts['l2'], '02 · istanbul, 18.00');
        expect(texts['l3'], isEmpty, reason: 'boş yuvanın künyesi basılmaz');
      },
    );
  });
}
