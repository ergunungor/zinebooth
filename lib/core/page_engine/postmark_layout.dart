import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../domain/geometry.dart';
import 'draw_list.dart';
import 'stamp_geometry.dart';

/// Posta damgasının geometrisi: çift halka, içinde iki satır, sağında üç dalgalı çizgi
/// (Perfora mockup'ı). Metin düz yazılır.
abstract final class PostmarkGeometry {
  static const double outerStroke = 0.35;
  static const double innerStroke = 0.2;
  static const double waveStroke = 0.25;

  /// İç halka, dış halkanın yarıçapına oranla.
  static const double innerRatio = 0.8;

  /// Metnin iç halkaya olan en az boşluğu.
  static const double textPadding = 0.6;

  /// [box] içinde daireyi solda, dalgaları sağda yerleştirir.
  static PostmarkShape shape(Rect2 box) {
    final diameter = math.min(
      box.height,
      box.width / PostmarkProportions.widthToDiameter,
    );
    final r = diameter / 2;
    final cx = box.left + r;
    final cy = box.top + box.height / 2;

    final rings = (PathBuilder()..circle(cx, cy, r - outerStroke / 2)).build();
    final inner = (PathBuilder()..circle(cx, cy, r * innerRatio)).build();

    // Dalgalar dış halkanın kenarından başlayıp kutunun sağına kadar.
    final waves = PathBuilder();
    final x0 = cx + r * 0.85;
    final x1 = box.right - waveStroke / 2;
    final amplitude = diameter * 0.045;
    final halfWave = diameter * 0.14;
    for (final f in const [-0.22, 0.0, 0.22]) {
      final y = cy + diameter * f;
      waves.moveTo(x0, y);
      var x = x0;
      var up = true;
      while (x < x1 - 1e-6) {
        final step = math.min(halfWave, x1 - x);
        final a = (up ? -amplitude : amplitude) * step / halfWave;
        // Yarım sinüs dalgasına yakın kübik eğri.
        waves.cubicTo(
          x + step * 0.36,
          y + a * 1.33,
          x + step * 0.64,
          y + a * 1.33,
          x + step,
          y,
        );
        x += step;
        up = !up;
      }
    }

    return PostmarkShape(
      centerX: cx,
      centerY: cy,
      innerRadius: r * innerRatio,
      outerRing: rings,
      innerRing: inner,
      waves: waves.build(),
    );
  }

  /// İç halkada, taban çizgisi [baseline] olan ve [size] boyutundaki bir satırın
  /// kullanabileceği genişlik (harflerin üstü ve altı halkaya değmeden).
  static double chordWidth(PostmarkShape s, double baseline, double size) {
    final top = baseline - size * 0.75;
    final bottom = baseline + size * 0.05;
    final dy = math.max((top - s.centerY).abs(), (bottom - s.centerY).abs());
    final r = s.innerRadius;
    if (dy >= r) return 0;
    return 2 * math.sqrt(r * r - dy * dy) - 2 * textPadding;
  }
}

/// Damganın yolları ve metin alanı.
@immutable
class PostmarkShape {
  const PostmarkShape({
    required this.centerX,
    required this.centerY,
    required this.innerRadius,
    required this.outerRing,
    required this.innerRing,
    required this.waves,
  });

  final double centerX;
  final double centerY;
  final double innerRadius;
  final PathData outerRing;
  final PathData innerRing;
  final PathData waves;
}

/// Sığdırılmış metin.
@immutable
class FittedText {
  const FittedText(this.text, this.sizePt);

  final String text;
  final double sizePt;
}

/// Metni [maxWidth]'e sığdırır (DECISIONS.md, karar 2A): önce [startPt]'den [minPt]'ye
/// kadar [stepPt] adımlarla küçültür; yine sığmazsa [minPt]'de sonunu "…" ile keser.
///
/// [measure] metnin verilen puntodaki genişliğini döndürür (tuval biriminde).
FittedText fitToWidth(
  String text, {
  required double maxWidth,
  required double startPt,
  required double minPt,
  required double Function(String text, double sizePt) measure,
  double stepPt = 0.25,
  String ellipsis = '…',
}) {
  for (var size = startPt; size >= minPt - 1e-9; size -= stepPt) {
    if (measure(text, size) <= maxWidth + 1e-9) return FittedText(text, size);
  }
  final runes = text.runes.toList();
  for (var n = runes.length - 1; n > 0; n--) {
    final candidate =
        '${String.fromCharCodes(runes.take(n)).trimRight()}$ellipsis';
    if (measure(candidate, minPt) <= maxWidth + 1e-9) {
      return FittedText(candidate, minPt);
    }
  }
  return FittedText(ellipsis, minPt);
}
