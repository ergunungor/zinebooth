import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:zine/core/domain/geo_point.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/domain/template/page_style.dart';
import 'package:zine/core/domain/template/template.dart';
import 'package:zine/core/domain/template/template_validator.dart';
import 'package:zine/core/page_engine/album_stats.dart';
import 'package:zine/core/page_engine/page_content.dart';

const _reykjavik = GeoPoint(64.1466, -21.9426);
const _vik = GeoPoint(63.4186, -19.0060);
const _akureyri = GeoPoint(65.6835, -18.0878);

PhotoAsset _photo(String id, {DateTime? at, GeoPoint? loc, String? city}) =>
    PhotoAsset(
      id: id,
      fileName: '$id.jpg',
      widthPx: 4000,
      heightPx: 3000,
      takenAt: at,
      location: loc,
      city: city,
    );

Issue _issue(String lang, {Map<String, PhotoAsset>? photos}) => Issue(
  id: 'i',
  title: 'İzlanda',
  number: 3,
  languageCode: lang,
  createdAt: DateTime.utc(2026, 9, 1),
  updatedAt: DateTime.utc(2026, 9, 1),
  photos:
      photos ??
      {
        'a': _photo(
          'a',
          at: DateTime(2026, 8, 12, 6, 40),
          loc: _reykjavik,
          city: 'Reykjavík',
        ),
        'b': _photo(
          'b',
          at: DateTime(2026, 8, 12, 14, 15),
          loc: _vik,
          city: 'Vík',
        ),
        'c': _photo(
          'c',
          at: DateTime(2026, 8, 14, 23, 58),
          loc: _akureyri,
          city: 'Akureyri',
        ),
        'd': _photo(
          'd',
          at: DateTime(2026, 8, 14, 10),
          loc: _akureyri,
          city: 'Akureyri',
        ),
        // Konumsuz, şehirsiz.
        'e': _photo('e', at: DateTime(2026, 7, 3, 12)),
        // Tarihsiz.
        'f': _photo('f', city: 'Vík'),
      },
);

Map<String, Object?> _text(String id, String autoFill, {int? rank}) => {
  'id': id,
  'type': 'text',
  'style': 'caption',
  'autoFill': autoFill,
  'photo': ?(autoFill.startsWith('photo') || autoFill == 'tripDay'
      ? 'ph'
      : null),
  'rank': ?rank,
  'box': {'x': 10, 'y': 10, 'w': 100, 'h': 10},
};

final _template = Template.fromJson({
  'id': 'numbers',
  'name': {'tr': 'Rakamlar', 'en': 'Numbers'},
  'kind': 'inner',
  'format': 'a5',
  'family': 'test',
  'background': 'card',
  'elements': [
    {
      'id': 'ph',
      'type': 'photo',
      'box': {'x': 0, 'y': 0, 'w': 148, 'h': 100},
    },
    for (final f in [
      'distanceKm',
      'earliestTime',
      'latestTime',
      'dayCount',
      'photoDay',
      'photoMonth',
      'tripDay',
      'topMonth',
      'topMonthCountLine',
      'busiestDay',
      'busiestDayCountLine',
      'albumYear',
    ])
      _text(f, f),
    _text('city1', 'topCity', rank: 1),
    _text('city1Line', 'topCityLine', rank: 1),
    _text('city2', 'topCity', rank: 2),
    _text('city4', 'topCity', rank: 4),
  ],
}, 't');

const _page = IssuePage(
  id: 'p',
  templateId: 'numbers',
  photos: {'ph': PhotoFill(photoId: 'c')},
);

Map<String, String> _resolve(String lang, {Map<String, PhotoAsset>? photos}) =>
    PageContent.resolve(
      issue: _issue(lang, photos: photos),
      page: _page,
      template: _template,
      strings: PageStrings(lang),
    ).texts;

void main() {
  setUpAll(initializeDateFormatting);

  test('Mesafe: Reykjavík–Akureyri kuş uçuşu yaklaşık 250 km', () {
    expect(haversineKm(_reykjavik, _akureyri), closeTo(250, 10));
    expect(haversineKm(_vik, _vik), 0);
  });

  test('Albüm rakamları yalnızca bilgisi olan fotoğraflardan', () {
    final s = AlbumStats(_issue('tr'));
    expect(s.dayCount, 3);
    expect(s.tripDayOf(DateTime(2026, 8, 14, 9)), 3);
    expect(s.tripDayOf(DateTime(2026, 8, 13)), isNull);
    expect(s.earliestTime, DateTime(2026, 8, 12, 6, 40));
    expect(s.latestTime, DateTime(2026, 8, 14, 23, 58));
    // Çekim sırası: e (konumsuz), a, b, d, c (d ile c aynı yerde).
    final expected =
        haversineKm(_reykjavik, _vik) + haversineKm(_vik, _akureyri);
    expect(s.distanceKm, expected.round());
    expect(s.topMonth, (DateTime(2026, 8), 4));
    // 12 ve 14 Ağustos ikişer fotoğraf: eşitlikte erken gün.
    expect(s.busiestDay, (DateTime(2026, 8, 12), 2));
    expect(s.year, 2026);
    // Eşit sayıda (2) Akureyri ve Vík: alfabetik. Tarihsiz fotoğraf gün saymaz.
    expect(
      [for (final c in s.cities) c.city],
      ['Akureyri', 'Vík', 'Reykjavík'],
    );
    expect(s.cityAt(2)!.photos, 2);
    expect(s.cityAt(2)!.days, 1);
    expect(s.cityAt(0), isNull);
    expect(s.cityAt(4), isNull);
  });

  test('Türkçe metinler', () {
    final t = _resolve('tr');
    final km = AlbumStats(_issue('tr')).distanceKm!;
    expect(t['distanceKm'], km >= 1000 ? contains('.') : km.toString());
    expect(t['earliestTime'], '06.40');
    expect(t['latestTime'], '23.58');
    expect(t['dayCount'], '3');
    expect(t['photoDay'], '14');
    expect(t['photoMonth'], 'Ağustos');
    expect(t['tripDay'], '3. gün');
    expect(t['topMonth'], 'Ağustos');
    expect(t['topMonthCountLine'], '4 fotoğraf');
    expect(t['busiestDay'], '12 Ağustos');
    expect(t['busiestDayCountLine'], '2 fotoğraf');
    expect(t['albumYear'], '2026');
    expect(t['city1'], 'Akureyri');
    expect(t['city1Line'], '2 fotoğraf · 1 gün');
    expect(t['city2'], 'Vík');
    expect(t['city4'], '');
  });

  test('İngilizce metinler ve binlik ayraç', () {
    final t = _resolve(
      'en',
      photos: {
        'a': _photo('a', at: DateTime(2026, 8, 1, 9), loc: _reykjavik),
        'b': _photo(
          'b',
          at: DateTime(2026, 8, 2, 9),
          loc: const GeoPoint(52.52, 13.40),
        ),
        'c': _photo('c', at: DateTime(2026, 8, 3, 9), city: 'Berlin'),
      },
    );
    expect(t['distanceKm'], matches(RegExp(r'^\d,\d{3}$')));
    expect(t['tripDay'], 'Day 3');
    expect(t['topMonth'], 'August');
    expect(t['topMonthCountLine'], '3 photos');
    expect(t['busiestDay'], 'August 1');
    expect(t['city1Line'], '1 photo · 1 day');
  });

  test('Bilgi yoksa alanlar boş kalır', () {
    final t = _resolve(
      'tr',
      photos: {
        'c': _photo('c'),
        'x': _photo('x', loc: _vik),
      },
    );
    for (final key in [
      'distanceKm',
      'earliestTime',
      'latestTime',
      'dayCount',
      'photoDay',
      'tripDay',
      'topMonth',
      'busiestDay',
      'city1',
      'city1Line',
    ]) {
      expect(t[key], '', reason: key);
    }
    // Yıl boş kalmaz: tarihli fotoğraf yoksa albümün oluşturulduğu yıl.
    expect(t['albumYear'], '2026');
  });

  test('Şehir satırı: gün bilgisi yoksa yalnızca fotoğraf sayısı', () {
    final t = _resolve('tr', photos: {'c': _photo('c', city: 'Vík')});
    expect(t['city1Line'], '1 fotoğraf');
  });

  test('Doğrulama: sıralı otomatik metin rank ister, diğerleri almaz', () {
    Template withText(Map<String, Object?> text) => Template.fromJson({
      'id': 't',
      'name': {'tr': 'T', 'en': 'T'},
      'kind': 'inner',
      'format': 'a5',
      'family': 'test',
      'background': 'card',
      'elements': [text],
    }, 't');
    const styles = PageStyleSheet({
      'caption': PageTextStyle(font: 'sans', sizePt: 8, color: 'ink'),
    });
    expect(
      TemplateValidator.validate(withText(_text('c', 'topCity')), styles),
      contains(contains('rank')),
    );
    expect(
      TemplateValidator.validate(
        withText(_text('c', 'topCity', rank: 1)),
        styles,
      ).where((i) => i.contains('rank')),
      isEmpty,
    );
    expect(
      TemplateValidator.validate(
        withText(_text('c', 'dayCount', rank: 1)),
        styles,
      ),
      contains(contains('rank')),
    );
  });
}
