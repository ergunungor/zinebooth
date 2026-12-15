import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../domain/geometry.dart';
import '../domain/template/template.dart';
import 'draw_list.dart';

/// Pulun şekli ve iç yerleşimi (TEMPLATES_AND_PRINT.md §5, Perfora mockup'ı).
///
/// Ölçüler milimetre ve pul boyutundan bağımsız sabit: 2, 4 ve 6 pullu sayfalarda tırtık
/// aynı görünür. Bütün hesaplar döndürülmemiş pul dikdörtgeninde yapılır; dönüşü sayfa
/// motoru grup olarak uygular.
abstract final class StampGeometry {
  /// Delik merkezleri arası hedef mesafe. Gerçek aralık, her kenara tam sayıda delik
  /// sığacak şekilde buna en yakın değerdir.
  static const double targetPitch = 2.6;

  /// Delik yarıçapı.
  static const double holeRadius = 0.7;

  /// Pul tabakasında kesim çizgisinin pula uzaklığı ve kesik uzunluğu (karar 33).
  static const double cutGap = 2;
  static const double cutDash = 1.5;

  /// Tırtık boyunca ince kontur (karar 8).
  static const double outlineWidth = 0.2;

  /// Kenardaki aralık sayısı (delikler köşelerde ve aralık sınırlarında).
  static int intervals(double length) =>
      math.max(2, (length / targetPitch).round());

  /// Tırtıklı kenar: köşelerde çeyrek, kenarlarda yarım daire oyuklar. Tek ve kapalı bir
  /// yol; saat yönünde, sol üst köşeden başlar.
  static PathData perforatedOutline(Rect2 r) {
    const hr = holeRadius;
    final corners = [
      (r.left, r.top),
      (r.right, r.top),
      (r.right, r.bottom),
      (r.left, r.bottom),
    ];
    final b = PathBuilder()..moveTo(r.left + hr, r.top);
    for (var e = 0; e < 4; e++) {
      final (ax, ay) = corners[e];
      final (bx, by) = corners[(e + 1) % 4];
      final (nx, ny) = corners[(e + 2) % 4];
      final length = math.sqrt(math.pow(bx - ax, 2) + math.pow(by - ay, 2));
      final dx = (bx - ax) / length, dy = (by - ay) / length;
      // y aşağı doğru: saat yönünde ilerlerken iç taraf yönün +90°'si.
      final inX = -dy, inY = dx;
      final back = math.atan2(-dy, -dx);

      final n = intervals(length);
      final pitch = length / n;
      final holeSweep = 2 * _wrap(math.atan2(inY, inX) - back);
      for (var k = 1; k < n; k++) {
        b.arc(ax + dx * pitch * k, ay + dy * pitch * k, hr, back, holeSweep);
      }

      // Köşe: sonraki kenarın yönüne çeyrek daire.
      final nLength = math.sqrt(math.pow(nx - bx, 2) + math.pow(ny - by, 2));
      final next = math.atan2((ny - by) / nLength, (nx - bx) / nLength);
      b.arc(bx, by, hr, back, _wrap(next - back));
    }
    b.close();
    return b.build();
  }

  /// Tırtıklı daire: çember boyunca eşit aralıklı yarım daire oyuklar (yuvarlak pul).
  static PathData perforatedCircle(double cx, double cy, double radius) {
    const hr = holeRadius;
    final n = math.max(8, (2 * math.pi * radius / targetPitch).round());
    final pitch = 2 * math.pi / n;
    // Oyuk ile çemberin kesiştiği nokta: oyuk merkezinden bakınca merkeze olan
    // yönden ±phi; çember üzerinde ±delta.
    final phi = math.acos(hr / (2 * radius));
    final delta = 2 * math.asin(hr / (2 * radius));
    final b = PathBuilder();
    for (var i = 0; i < n; i++) {
      final t = i * pitch;
      final px = cx + radius * math.cos(t), py = cy + radius * math.sin(t);
      b
        ..arc(px, py, hr, t + math.pi + phi, -2 * phi)
        ..arc(cx, cy, radius, t + delta, pitch - 2 * delta);
    }
    b.close();
    return b.build();
  }

  /// Yuvarlak köşeli dikdörtgen.
  static PathData roundedRect(Rect2 r, double radius) {
    final k = math.min(radius, math.min(r.width, r.height) / 2);
    final b = PathBuilder()..moveTo(r.left + k, r.top);
    b
      ..arc(r.right - k, r.top + k, k, -math.pi / 2, math.pi / 2)
      ..arc(r.right - k, r.bottom - k, k, 0, math.pi / 2)
      ..arc(r.left + k, r.bottom - k, k, math.pi / 2, math.pi / 2)
      ..arc(r.left + k, r.top + k, k, math.pi, math.pi / 2)
      ..close();
    return b.build();
  }

  /// Bilet: iki yanda [notchY] hizasında yarım daire çentik (biniş kartı).
  static PathData ticketOutline(Rect2 r, double notchY, double notchRadius) {
    final nr = notchRadius;
    final b = PathBuilder()
      ..moveTo(r.left, r.top)
      ..lineTo(r.right, r.top)
      ..lineTo(r.right, notchY - nr)
      ..arc(r.right, notchY, nr, -math.pi / 2, -math.pi)
      ..lineTo(r.right, r.bottom)
      ..lineTo(r.left, r.bottom)
      ..lineTo(r.left, notchY + nr)
      ..arc(r.left, notchY, nr, math.pi / 2, -math.pi)
      ..close();
    return b.build();
  }

  /// Sol üst ve sağ alt köşesi çapraz kesik dikdörtgen (riso pul).
  static PathData cutCorners(Rect2 r, double cut) {
    final b = PathBuilder()
      ..moveTo(r.left + cut, r.top)
      ..lineTo(r.right, r.top)
      ..lineTo(r.right, r.bottom - cut)
      ..lineTo(r.right - cut, r.bottom)
      ..lineTo(r.left, r.bottom)
      ..lineTo(r.left, r.top + cut)
      ..close();
    return b.build();
  }

  /// Hava postası şeridi: [r]'yi kaplayan 45° eğik şeritler. Dört şeritlik bir döngüde
  /// yalnızca [index]. şerit (0: ilk renk, 2: ikinci renk); aradakiler zemin.
  static PathData airmailStripes(Rect2 r, double width, int index) {
    final h = r.height;
    final period = 4 * width;
    final b = PathBuilder();
    for (var x = r.left + index * width - h; x < r.right + h; x += period) {
      b
        ..moveTo(x + h, r.top)
        ..lineTo(x + h + width, r.top)
        ..lineTo(x + width, r.bottom)
        ..lineTo(x, r.bottom)
        ..close();
    }
    return b.build();
  }

  /// Barkod çubukları: [seed]'den her seferinde aynı desen (biniş kartı).
  static PathData barcode(Rect2 r, String seed) {
    var h = 0x811C9DC5;
    for (final c in seed.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
    }
    final unit = math.max(0.35, r.width / 90);
    final b = PathBuilder();
    var x = r.left;
    var i = 0;
    while (x < r.right) {
      h = (h * 1103515245 + 12345) & 0x7FFFFFFF;
      final w = unit * (1 + (h >> 8) % 3);
      if (i.isEven && x + w <= r.right) {
        b
          ..moveTo(x, r.top)
          ..lineTo(x + w, r.top)
          ..lineTo(x + w, r.bottom)
          ..lineTo(x, r.bottom)
          ..close();
      }
      x += w + (i.isEven ? 0 : unit * ((h >> 4) % 2));
      i++;
    }
    return b.build();
  }

  /// Açıyı (-π, π] aralığına getirir.
  static double _wrap(double a) {
    var v = a;
    while (v <= -math.pi) {
      v += 2 * math.pi;
    }
    while (v > math.pi) {
      v -= 2 * math.pi;
    }
    return v;
  }

  /// Ölçek: 4'lü sayfadaki pul genişliğine (58 mm) göre; yazılar ve aralıklar bununla büyür.
  static double scale(Rect2 r) => (r.width / 58).clamp(0.7, 2.0);

  /// Tipe göre iç bölümler (karar 32). Editör ve kırpma ekranı fotoğraf alanını buradan alır.
  static StampLayout layoutFor(StampStyle style, Rect2 r) {
    final k = scale(r);
    Rect2 postmarkIn(Rect2 photo) {
      final d = (photo.width * 0.38).clamp(17.0, 24.0);
      const inset = 1.5;
      return Rect2(
        photo.right - inset - d * PostmarkProportions.widthToDiameter,
        photo.top + inset,
        photo.right - inset,
        photo.top + inset + d,
      );
    }

    Rect2 band(Rect2 photo, double bottom) =>
        Rect2(photo.left, photo.bottom, photo.right, bottom);

    switch (style) {
      case StampStyle.classic:
        return layout(r);
      case StampStyle.airmail:
        final frame = math.max(3.0, r.width * 0.07);
        final photo = Rect2(
          r.left + frame + 1.5 * k,
          r.top + frame + 1.5 * k,
          r.right - frame - 1.5 * k,
          r.bottom - frame - r.height * 0.18,
        );
        return StampLayout(
          photo: photo,
          captionBand: band(photo, r.bottom - frame),
          postmark: postmarkIn(photo),
        );
      case StampStyle.round:
        final size = math.min(r.width, r.height * 0.82);
        final circle = Rect2(
          r.left + (r.width - size) / 2,
          r.top,
          r.left + (r.width + size) / 2,
          r.top + size,
        );
        final inset = size * 0.11;
        final photo = Rect2(
          circle.left + inset,
          circle.top + inset,
          circle.right - inset,
          circle.bottom - inset,
        );
        return StampLayout(
          photo: photo,
          oval: true,
          frame: circle,
          captionBand: Rect2(r.left, circle.bottom, r.right, r.bottom),
          postmark: postmarkIn(circle),
        );
      case StampStyle.sticker:
        final m = 2.6 * k;
        final photo = Rect2(
          r.left + m,
          r.top + m,
          r.right - m,
          r.bottom - m - r.height * 0.17,
        );
        return StampLayout(
          photo: photo,
          captionBand: band(photo, r.bottom - m),
          postmark: postmarkIn(photo),
        );
      case StampStyle.minimal:
        final m = 4.5 * k;
        final w = r.width - 2 * m;
        final photo = Rect2(
          r.left + m,
          r.top + m,
          r.right - m,
          r.top + m + math.min(w, r.height * 0.55),
        );
        return StampLayout(
          photo: photo,
          frame: Rect2(
            r.left + 2.5 * k,
            r.top + 2.5 * k,
            r.right - 2.5 * k,
            r.bottom - 2.5 * k,
          ),
          captionBand: band(photo, r.bottom - m),
          postmark: postmarkIn(photo),
        );
      case StampStyle.boarding:
        final m = 3.0 * k;
        final notch = r.top + r.height * 0.52;
        final photo = Rect2(r.left + m, r.top + m, r.right - m, notch - m);
        return StampLayout(
          photo: photo,
          frame: Rect2(r.left, notch, r.right, notch),
          captionBand: Rect2(photo.left, notch + m, photo.right, r.bottom - m),
          postmark: postmarkIn(photo),
        );
      case StampStyle.night:
        final size = r.width * 0.62;
        final photo = Rect2(
          r.left + (r.width - size) / 2,
          r.top + r.height * 0.13,
          r.left + (r.width + size) / 2,
          r.top + r.height * 0.13 + size,
        );
        return StampLayout(
          photo: photo,
          oval: true,
          captionBand: Rect2(
            r.left + 3 * k,
            photo.bottom + 2 * k,
            r.right - 3 * k,
            r.bottom - 3 * k,
          ),
          postmark: postmarkIn(photo),
        );
      case StampStyle.riso:
        final m = 3.0 * k;
        final photo = Rect2(
          r.left + m,
          r.top + m,
          r.right - m,
          r.bottom - m - r.height * 0.22,
        );
        return StampLayout(
          photo: photo,
          captionBand: band(photo, r.bottom - m),
          postmark: postmarkIn(photo),
        );
    }
  }

  /// Damga basılan tipler; diğerleri tarih ve şehri kendi düzeninde gösterir.
  static bool hasPostmark(StampStyle style) => switch (style) {
    StampStyle.classic ||
    StampStyle.airmail ||
    StampStyle.round ||
    StampStyle.sticker => true,
    _ => false,
  };

  /// Pulun iç bölümleri.
  static StampLayout layout(Rect2 r) {
    final margin = math.max(3.0, r.width * 0.06);
    final band = r.height * 0.14;
    final photo = Rect2(
      r.left + margin,
      r.top + margin,
      r.right - margin,
      r.bottom - margin - band,
    );
    final caption = Rect2(
      photo.left,
      photo.bottom,
      photo.right,
      r.bottom - margin,
    );

    // Damga fotoğrafın sağ üstünde, fotoğrafın içinde (dalgalar dışarı taşmaz).
    final diameter = (photo.width * 0.38).clamp(17.0, 24.0);
    const inset = 1.5;
    final pmWidth = diameter * PostmarkProportions.widthToDiameter;
    final postmark = Rect2(
      photo.right - inset - pmWidth,
      photo.top + inset,
      photo.right - inset,
      photo.top + inset + diameter,
    );
    return StampLayout(photo: photo, captionBand: caption, postmark: postmark);
  }
}

/// Damga kutusunun oranı: genişlik = çap × bu değer (daire + dalgalar).
abstract final class PostmarkProportions {
  static const double widthToDiameter = 1.6;
}

/// Pulun iç bölümleri, döndürülmemiş sayfa koordinatında.
@immutable
class StampLayout {
  const StampLayout({
    required this.photo,
    required this.captionBand,
    required this.postmark,
    this.oval = false,
    this.frame,
  });

  final Rect2 photo;

  /// Fotoğraf daire mi (yuvarlak ve gece pulu).
  final bool oval;

  /// Tipe özgü ek alan: yuvarlak pulda tırtıklı daire, minimalde iç çerçeve, biniş
  /// kartında çentik hizası (yüksekliği sıfır).
  final Rect2? frame;

  /// Altta başlık (solda) ve numara (sağda).
  final Rect2 captionBand;

  /// Damga kutusu (daire + dalgalar).
  final Rect2 postmark;
}
