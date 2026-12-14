import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../domain/geometry.dart';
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
  });

  final Rect2 photo;

  /// Altta başlık (solda) ve numara (sağda).
  final Rect2 captionBand;

  /// Damga kutusu (daire + dalgalar).
  final Rect2 postmark;
}
