import 'package:exif/exif.dart';
import 'package:flutter/foundation.dart';

import '../domain/geo_point.dart';

export '../domain/geo_point.dart';

/// Fotoğrafın içinden okunan bilgiler. Her alan eksik olabilir (PRODUCT.md §5).
@immutable
class PhotoMetadata {
  const PhotoMetadata({this.takenAt, this.location, this.camera});

  static const PhotoMetadata empty = PhotoMetadata();

  /// Çekim anı, çekildiği yerin saatiyle (saat dilimi uygulanmaz). Posta damgasındaki
  /// tarih bu "duvar saati"dir: Lizbon'da 23:30'da çekilen fotoğraf o günün tarihini alır.
  final DateTime? takenAt;

  final GeoPoint? location;

  /// "Apple iPhone 15" gibi; yalnızca bilgi amaçlı.
  final String? camera;

  /// exif paketinin etiketlerinden okur. Bozuk ya da eksik alanlar null kalır, hata
  /// fırlatılmaz.
  factory PhotoMetadata.fromExifTags(Map<String, IfdTag> tags) {
    return PhotoMetadata(
      takenAt:
          _parseDateTime(tags['EXIF DateTimeOriginal']?.printable) ??
          _parseDateTime(tags['Image DateTime']?.printable),
      location: _parseLocation(tags),
      camera: _camera(tags),
    );
  }

  /// "2026:09:14 18:32:05" (EXIF biçimi).
  static DateTime? _parseDateTime(String? raw) {
    if (raw == null) return null;
    final match = RegExp(r'^(\d{4}):(\d{2}):(\d{2})[ T](\d{2}):(\d{2}):(\d{2})')
        .firstMatch(raw.trim());
    if (match == null) return null;
    int part(int i) => int.parse(match.group(i)!);
    final (y, mo, d, h, mi, s) = (
      part(1),
      part(2),
      part(3),
      part(4),
      part(5),
      part(6),
    );
    // "0000:00:00 00:00:00" gibi boş değerler ve geçersiz tarihler.
    if (y < 1900 || mo < 1 || mo > 12 || d < 1 || d > 31) return null;
    if (h > 23 || mi > 59 || s > 60) return null;
    final value = DateTime(y, mo, d, h, mi, s);
    // DateTime 31 Şubat'ı 3 Mart'a taşır; taşan tarih geçersizdir.
    if (value.month != mo || value.day != d) return null;
    return value;
  }

  static GeoPoint? _parseLocation(Map<String, IfdTag> tags) {
    final lat = _degrees(tags['GPS GPSLatitude']);
    final lon = _degrees(tags['GPS GPSLongitude']);
    if (lat == null || lon == null) return null;
    final latRef = tags['GPS GPSLatitudeRef']?.printable.trim();
    final lonRef = tags['GPS GPSLongitudeRef']?.printable.trim();
    final signedLat = latRef == 'S' ? -lat : lat;
    final signedLon = lonRef == 'W' ? -lon : lon;
    if (signedLat.abs() > 90 || signedLon.abs() > 180) return null;
    // 0,0 (Gine Körfezi) neredeyse her zaman "konum yok" anlamına gelir.
    if (signedLat == 0 && signedLon == 0) return null;
    return GeoPoint(signedLat, signedLon);
  }

  /// [derece, dakika, saniye] oranlarından ondalık derece.
  static double? _degrees(IfdTag? tag) {
    if (tag == null) return null;
    final values = tag.values.toList().whereType<Ratio>().toList();
    if (values.isEmpty || values.any((r) => r.denominator == 0)) return null;
    final parts = values.map((r) => r.numerator / r.denominator).toList();
    final degrees = parts[0];
    final minutes = parts.length > 1 ? parts[1] : 0.0;
    final seconds = parts.length > 2 ? parts[2] : 0.0;
    return degrees + minutes / 60 + seconds / 3600;
  }

  static String? _camera(Map<String, IfdTag> tags) {
    final make = tags['Image Make']?.printable.trim();
    final model = tags['Image Model']?.printable.trim();
    if (model == null || model.isEmpty) {
      return make == null || make.isEmpty ? null : make;
    }
    if (make == null || make.isEmpty || model.startsWith(make)) return model;
    return '$make $model';
  }
}

/// Dosya baytlarından [PhotoMetadata] okur. Okunamayan dosyada [PhotoMetadata.empty].
abstract final class PhotoMetadataReader {
  static Future<PhotoMetadata> read(Uint8List bytes) async {
    try {
      // Makernote ayrıntıları gereksiz ve yavaş.
      final tags = await readExifFromBytes(bytes, details: false);
      return PhotoMetadata.fromExifTags(tags);
    } catch (_) {
      return PhotoMetadata.empty;
    }
  }
}
