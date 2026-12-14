import 'dart:io';
import 'dart:typed_data';

import 'package:exif/exif.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/photo_metadata.dart';

IfdTag _text(String value) =>
    IfdTag(tag: 0, tagType: 'ASCII', printable: value, values: const IfdNone());

IfdTag _dms(List<(int, int)> ratios) => IfdTag(
  tag: 0,
  tagType: 'Ratio',
  printable: '',
  values: IfdRatios([for (final (n, d) in ratios) Ratio(n, d)]),
);

/// Lizbon, Praça do Comércio: 38°42'27.6"N 9°8'12.6"W
Map<String, IfdTag> _lisbon({String latRef = 'N', String lonRef = 'W'}) => {
  'GPS GPSLatitude': _dms([(38, 1), (42, 1), (276, 10)]),
  'GPS GPSLatitudeRef': _text(latRef),
  'GPS GPSLongitude': _dms([(9, 1), (8, 1), (126, 10)]),
  'GPS GPSLongitudeRef': _text(lonRef),
};

void main() {
  group('Tarih', () {
    test('DateTimeOriginal duvar saati olarak okunur', () {
      final m = PhotoMetadata.fromExifTags({
        'EXIF DateTimeOriginal': _text('2026:09:14 23:32:05'),
        'Image DateTime': _text('2026:09:20 10:00:00'),
      });
      expect(m.takenAt, DateTime(2026, 9, 14, 23, 32, 5));
    });

    test('DateTimeOriginal yoksa Image DateTime kullanılır', () {
      final m = PhotoMetadata.fromExifTags({
        'Image DateTime': _text('2026:09:20 10:00:00'),
      });
      expect(m.takenAt, DateTime(2026, 9, 20, 10));
    });

    test('Boş, bozuk ve taşan tarihler null olur', () {
      for (final raw in [
        '0000:00:00 00:00:00',
        '    :  :     :  :  ',
        '2026-09-14',
        '2026:02:31 10:00:00',
        '2026:13:01 10:00:00',
        '2026:09:14 25:00:00',
      ]) {
        final m = PhotoMetadata.fromExifTags({
          'EXIF DateTimeOriginal': _text(raw),
        });
        expect(m.takenAt, isNull, reason: raw);
      }
    });
  });

  group('Konum', () {
    test('Derece, dakika, saniye ondalığa çevrilir; W negatif', () {
      final m = PhotoMetadata.fromExifTags(_lisbon());
      expect(m.location!.latitude, closeTo(38.7077, 1e-4));
      expect(m.location!.longitude, closeTo(-9.1368, 1e-4));
    });

    test('S ve E yönleri', () {
      final m = PhotoMetadata.fromExifTags(_lisbon(latRef: 'S', lonRef: 'E'));
      expect(m.location!.latitude, isNegative);
      expect(m.location!.longitude, isPositive);
    });

    test('Yalnızca derece verilmişse de okunur', () {
      final m = PhotoMetadata.fromExifTags({
        'GPS GPSLatitude': _dms([(41, 1)]),
        'GPS GPSLongitude': _dms([(29, 1)]),
      });
      expect(m.location, const GeoPoint(41, 29));
    });

    test('0,0, eksik enlem, sıfır payda ve aralık dışı değer null olur', () {
      final cases = <String, Map<String, IfdTag>>{
        '0,0': {
          'GPS GPSLatitude': _dms([(0, 1), (0, 1), (0, 1)]),
          'GPS GPSLongitude': _dms([(0, 1), (0, 1), (0, 1)]),
        },
        'eksik enlem': {
          'GPS GPSLongitude': _dms([(9, 1)]),
        },
        'sıfır payda': {
          'GPS GPSLatitude': _dms([(38, 0)]),
          'GPS GPSLongitude': _dms([(9, 1)]),
        },
        'aralık dışı': {
          'GPS GPSLatitude': _dms([(95, 1)]),
          'GPS GPSLongitude': _dms([(9, 1)]),
        },
      };
      cases.forEach((name, tags) {
        expect(PhotoMetadata.fromExifTags(tags).location, isNull, reason: name);
      });
    });
  });

  group('Kamera', () {
    test('Model markayla başlıyorsa tekrar edilmez', () {
      expect(
        PhotoMetadata.fromExifTags({
          'Image Make': _text('Apple'),
          'Image Model': _text('iPhone 15'),
        }).camera,
        'Apple iPhone 15',
      );
      expect(
        PhotoMetadata.fromExifTags({
          'Image Make': _text('Canon'),
          'Image Model': _text('Canon EOS R6'),
        }).camera,
        'Canon EOS R6',
      );
    });
  });

  test('Hiç etiket yoksa her alan null', () {
    final m = PhotoMetadata.fromExifTags(const {});
    expect(m.takenAt, isNull);
    expect(m.location, isNull);
    expect(m.camera, isNull);
  });

  // iOS ImageIO ile yazılmış gerçek JPEG (image_picker de ImageIO ile yazar).
  // Üretim: swift tool/make_exif_fixture.swift test/fixtures/exif_lisbon.jpg
  test('Gerçek JPEG dosyasından tarih, konum ve kamera okunur', () async {
    final bytes = File('test/fixtures/exif_lisbon.jpg').readAsBytesSync();
    final m = await PhotoMetadataReader.read(bytes);
    expect(m.takenAt, DateTime(2026, 9, 14, 23, 32, 5));
    expect(m.location!.latitude, closeTo(38.7077, 1e-4));
    expect(m.location!.longitude, closeTo(-9.1368, 1e-4));
    expect(m.camera, 'Apple iPhone 15');
  });

  test('Okuyucu fotoğraf olmayan baytlarda hata fırlatmaz', () async {
    final m = await PhotoMetadataReader.read(
      Uint8List.fromList(List.filled(64, 7)),
    );
    expect(m.takenAt, isNull);
    expect(m.location, isNull);
  });
}
