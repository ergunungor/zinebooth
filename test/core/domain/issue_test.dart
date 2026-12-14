import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/domain/geo_point.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/domain/template/album_theme.dart';
import 'package:zine/core/domain/json_reader.dart';

Issue _sample() => Issue(
  id: 'abc123',
  title: 'Lizbon',
  number: 3,
  languageCode: 'tr',
  createdAt: DateTime.utc(2026, 12, 8, 10),
  updatedAt: DateTime.utc(2026, 12, 8, 11, 30),
  pages: const [
    IssuePage(id: 'p1', templateId: 'cover'),
    IssuePage(
      id: 'p2',
      templateId: 'stamps_2',
      photos: {
        's1': PhotoFill(
          photoId: 'ph1',
          crop: Crop(centerX: 0.4, centerY: 0.6, zoom: 1.5),
        ),
      },
      texts: {'s1.caption': 'Moda gün batımı', 's2.caption': ''},
      toggles: {'s2.postmark': false},
    ),
  ],
  photos: {
    'ph1': PhotoAsset(
      id: 'ph1',
      fileName: 'ph1.jpg',
      previewFileName: 'ph1_preview.jpg',
      widthPx: 3024,
      heightPx: 4032,
      // Lizbon'da gece yarısına yakın: duvar saati korunmalı.
      takenAt: DateTime(2026, 9, 14, 23, 32, 5),
      location: const GeoPoint(38.7077, -9.1368),
      city: 'Lizbon',
    ),
  },
);

void main() {
  test('Dergi JSON\'a yazılıp geri okununca aynı kalır', () {
    final issue = _sample();
    final text = jsonEncode(issue.toJson());
    final back = Issue.fromJson(jsonDecode(text), 'issue.json');
    expect(back, issue);
    expect(
      back.pages[1].texts['s2.caption'],
      '',
      reason: 'bilerek boş bırakılan metin',
    );
  });

  test('Fotoğraf tarihi saat dilimine çevrilmez (duvar saati)', () {
    final json = _sample().toJson();
    final photo = (json['photos']! as List).single as Map;
    expect(photo['takenAt'], '2026-09-14T23:32:05.000');
    final back = Issue.fromJson(jsonDecode(jsonEncode(json)), 'issue.json');
    expect(back.photos['ph1']!.takenAt!.isUtc, isFalse);
    expect(back.photos['ph1']!.takenAt!.day, 14);
  });

  test('Boş alanlar JSON\'a yazılmaz', () {
    final cover = _sample().pages.first.toJson();
    expect(cover.keys, ['id', 'template']);
  });

  test(
    'Temasız eski albüm klasik temayla okunur; tema yazılıp geri okunur',
    () {
      final json = _sample().toJson()..remove('theme');
      expect(Issue.fromJson(json, 'issue.json').themeId, AlbumTheme.classicId);
      final airmail = Issue(
        id: 'a',
        title: 'A',
        number: 1,
        languageCode: 'tr',
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
        themeId: 'airmail',
      );
      expect(Issue.fromJson(airmail.toJson(), 'issue.json'), airmail);
    },
  );

  test('Daha yeni şema sürümü anlaşılır hatayla reddedilir', () {
    final json = _sample().toJson()..['schemaVersion'] = issueSchemaVersion + 1;
    expect(
      () => Issue.fromJson(json, 'issue.json'),
      throwsA(
        isA<JsonFormatException>().having(
          (e) => e.path,
          'path',
          'issue.json.schemaVersion',
        ),
      ),
    );
  });

  test('Geçersiz kırpma reddedilir', () {
    for (final crop in [
      {'cx': 0.5, 'cy': 0.5, 'zoom': 0.8},
      {'cx': 1.2, 'cy': 0.5, 'zoom': 1},
    ]) {
      expect(
        () => Crop.fromJson(crop, 'crop'),
        throwsA(isA<JsonFormatException>()),
        reason: '$crop',
      );
    }
  });

  test('Yerel kimlikler 12 onaltılık karakter ve tekrar etmiyor', () {
    final ids = {for (var i = 0; i < 1000; i++) LocalId.next()};
    expect(ids, hasLength(1000));
    expect(ids.every((id) => RegExp(r'^[0-9a-f]{12}$').hasMatch(id)), isTrue);
  });
}
