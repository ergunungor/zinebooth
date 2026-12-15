import 'dart:math' as math;

import '../domain/geometry.dart';
import '../domain/issue/issue.dart';
import 'page_layout.dart';

/// Kadraj düzenleyicinin hesapları (karar 31). Ekran ve PDF'in kullandığı
/// [PageLayoutEngine.coverRect] üstüne kurulur; düzenleyicide görülen kırpma basılanla aynıdır.
abstract final class CropMath {
  static const double maxZoom = 5;

  /// Baskıda net görünmesi için en düşük etkin çözünürlük.
  static const double minPrintDpi = 200;

  /// Merkeze mıknatıslanma mesafesi, yuva genişliğinin oranı olarak.
  static const double snapFraction = 0.02;

  /// [crop]'u yuvada boşluk bırakmayacak, gerçekte çizilen kırpmaya çevirir.
  static Crop normalize(
    double slotW,
    double slotH,
    int wPx,
    int hPx,
    Crop crop,
  ) {
    final zoom = crop.zoom.clamp(1.0, maxZoom).toDouble();
    final dest = PageLayoutEngine.coverRect(
      Rect2(0, 0, slotW, slotH),
      wPx,
      hPx,
      Crop(centerX: crop.centerX, centerY: crop.centerY, zoom: zoom),
    );
    return Crop(
      centerX: (slotW / 2 - dest.left) / dest.width,
      centerY: (slotH / 2 - dest.top) / dest.height,
      zoom: zoom,
    );
  }

  /// Sürükleme ve iki parmakla yakınlaştırma: [start]'tan, parmakların ilk ortası
  /// ([fromX], [fromY]) şimdi ([toX], [toY]) noktasına gelmiş ve [scale] kat büyümüş.
  /// Parmakların altındaki fotoğraf noktası yerinde kalır. Koordinatlar yuvaya göredir.
  static Crop gesture({
    required double slotW,
    required double slotH,
    required int wPx,
    required int hPx,
    required Crop start,
    required double fromX,
    required double fromY,
    required double toX,
    required double toY,
    required double scale,
  }) {
    final slot = Rect2(0, 0, slotW, slotH);
    final d0 = PageLayoutEngine.coverRect(slot, wPx, hPx, start);
    final zoom = (start.zoom * scale).clamp(1.0, maxZoom).toDouble();
    final w = d0.width * zoom / start.zoom;
    final h = d0.height * zoom / start.zoom;
    final u = (fromX - d0.left) / d0.width;
    final v = (fromY - d0.top) / d0.height;
    final left = toX - u * w;
    final top = toY - v * h;
    return snap(
      slotW,
      slotH,
      wPx,
      hPx,
      Crop(
        centerX: (slotW / 2 - left) / w,
        centerY: (slotH / 2 - top) / h,
        zoom: zoom,
      ),
    );
  }

  /// Fotoğrafın ortası yuvanın ortasına yakınsa tam ortalar (eksen eksen).
  static Crop snap(double slotW, double slotH, int wPx, int hPx, Crop crop) {
    final c = normalize(slotW, slotH, wPx, hPx, crop);
    final dest = PageLayoutEngine.coverRect(
      Rect2(0, 0, slotW, slotH),
      wPx,
      hPx,
      c,
    );
    final reach = snapFraction * math.max(slotW, slotH);
    final dx = (c.centerX - 0.5).abs() * dest.width;
    final dy = (c.centerY - 0.5).abs() * dest.height;
    return Crop(
      centerX: dx < reach ? 0.5 : c.centerX,
      centerY: dy < reach ? 0.5 : c.centerY,
      zoom: c.zoom,
    );
  }

  /// Yuvanın [slotWMm]×[slotHMm] boyutunda basıldığında fotoğrafın etkin çözünürlüğü.
  static double effectiveDpi(
    double slotWMm,
    double slotHMm,
    int wPx,
    int hPx,
    double zoom,
  ) {
    final mmPerPx = math.max(slotWMm / wPx, slotHMm / hPx) * zoom;
    return 25.4 / mmPerPx;
  }
}
