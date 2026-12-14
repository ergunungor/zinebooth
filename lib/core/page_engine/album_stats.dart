import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../domain/geo_point.dart';
import '../domain/issue/issue.dart';

/// Bir şehrin albümdeki payı: kaç fotoğraf, kaç farklı gün.
@immutable
class CityStat {
  const CityStat(this.city, this.photos, this.days);

  final String city;
  final int photos;
  final int days;
}

/// Albümdeki fotoğraflardan çıkan rakamlar ("Rakamlarla" ve Yılımız sayfaları).
///
/// Yalnızca albüme eklenen fotoğraflar sayılır, galerinin tamamı değil (karar: albüm
/// "bizim" fotoğraflarımızdır). Bilgisi olmayan fotoğraf o rakama katılmaz; rakam
/// hesaplanamıyorsa null döner, şablon da alanı boş bırakır.
class AlbumStats {
  AlbumStats(Issue issue)
    : _dated = [
        for (final p in issue.photos.values)
          if (p.takenAt != null) p,
      ]..sort((a, b) => a.takenAt!.compareTo(b.takenAt!)),
      _photos = issue.photos.values.toList();

  final List<PhotoAsset> _photos;

  /// Tarihi olan fotoğraflar, çekim sırasına göre.
  final List<PhotoAsset> _dated;

  static DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

  /// Fotoğraf çekilmiş farklı günler, sıralı.
  late final List<DateTime> days = {for (final p in _dated) _day(p.takenAt!)}
      .toList();

  /// Farklı gün sayısı; tarihli fotoğraf yoksa null.
  int? get dayCount => days.isEmpty ? null : days.length;

  /// [t] tarihinin albümdeki kaçıncı gün olduğu (1'den); albümde yoksa null.
  int? tripDayOf(DateTime t) {
    final i = days.indexOf(_day(t));
    return i < 0 ? null : i + 1;
  }

  /// Günün en erken ve en geç fotoğrafı (saat olarak; tarih önemsiz).
  DateTime? get earliestTime => _byTimeOfDay(min: true);
  DateTime? get latestTime => _byTimeOfDay(min: false);

  DateTime? _byTimeOfDay({required bool min}) {
    DateTime? best;
    int minutes(DateTime t) => t.hour * 60 + t.minute;
    for (final p in _dated) {
      final t = p.takenAt!;
      if (best == null ||
          (min ? minutes(t) < minutes(best) : minutes(t) > minutes(best))) {
        best = t;
      }
    }
    return best;
  }

  /// Konumlu fotoğrafların çekim sırasıyla aralarındaki mesafelerin toplamı, km.
  /// İkiden az konumlu fotoğraf varsa ya da toplam 1 km'nin altındaysa null.
  /// Kuş uçuşu olduğu için gerçek yoldan kısadır; "yaklaşık" okunmalı.
  late final int? distanceKm = () {
    final points = [
      for (final p in _dated)
        if (p.location != null) p.location!,
    ];
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += haversineKm(points[i - 1], points[i]);
    }
    return total < 1 ? null : total.round();
  }();

  /// En çok fotoğrafın çekildiği ay (yılın ilk günü olarak) ve o aydaki sayı.
  /// Eşitlikte daha erken ay.
  late final (DateTime, int)? topMonth = _top((t) => DateTime(t.year, t.month));

  /// En çok fotoğrafın çekildiği gün ve o gündeki sayı. Eşitlikte daha erken gün.
  late final (DateTime, int)? busiestDay = _top(_day);

  (DateTime, int)? _top(DateTime Function(DateTime) bucket) {
    final counts = <DateTime, int>{};
    for (final p in _dated) {
      final k = bucket(p.takenAt!);
      counts[k] = (counts[k] ?? 0) + 1;
    }
    (DateTime, int)? best;
    for (final e in counts.entries) {
      // Sıralı eklendiği için ilk en büyük, en erken olandır.
      if (best == null || e.value > best.$2) best = (e.key, e.value);
    }
    return best;
  }

  /// Albümün yılı: tarihli fotoğrafların ortancası; tarih yoksa null.
  int? get year =>
      _dated.isEmpty ? null : _dated[_dated.length ~/ 2].takenAt!.year;

  /// Şehirler, fotoğraf sayısına göre çoktan aza (eşitlikte alfabetik).
  late final List<CityStat> cities = () {
    final photos = <String, int>{};
    final days = <String, Set<DateTime>>{};
    for (final p in _photos) {
      final c = p.city;
      if (c == null) continue;
      photos[c] = (photos[c] ?? 0) + 1;
      final t = p.takenAt;
      if (t != null) (days[c] ??= {}).add(_day(t));
    }
    return [
      for (final e in photos.entries)
        CityStat(e.key, e.value, days[e.key]?.length ?? 0),
    ]..sort(
      (a, b) => b.photos != a.photos
          ? b.photos.compareTo(a.photos)
          : a.city.compareTo(b.city),
    );
  }();

  /// [rank]. şehir (1'den); yoksa null.
  CityStat? cityAt(int rank) =>
      rank >= 1 && rank <= cities.length ? cities[rank - 1] : null;
}

/// İki nokta arasındaki büyük daire mesafesi, km.
double haversineKm(GeoPoint a, GeoPoint b) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(b.latitude - a.latitude);
  final dLon = rad(b.longitude - a.longitude);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(a.latitude)) *
          math.cos(rad(b.latitude)) *
          math.pow(math.sin(dLon / 2), 2);
  return 2 * r * math.asin(math.sqrt(h));
}
