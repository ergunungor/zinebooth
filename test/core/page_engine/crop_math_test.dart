import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/page_engine/crop_math.dart';

void main() {
  // 3000×2000 yatay fotoğraf, 100×100 kare yuva: cover'da 150×100.
  const w = 3000, h = 2000;

  test('normalize yuvada boşluk bırakmaz', () {
    final c = CropMath.normalize(
      100,
      100,
      w,
      h,
      const Crop(centerX: 0, centerY: 0.5),
    );
    // Görsel 150 geniş; sol kenar 0'da durur: merkez 50/150.
    expect(c.centerX, closeTo(1 / 3, 1e-9));
    expect(c.centerY, 0.5);
  });

  test('sürükleme fotoğrafı parmakla birlikte kaydırır', () {
    final c = CropMath.gesture(
      slotW: 100,
      slotH: 100,
      wPx: w,
      hPx: h,
      start: Crop.centered,
      fromX: 50,
      fromY: 50,
      toX: 70,
      toY: 50,
      scale: 1,
    );
    // Sağa 20 birim: merkez fotoğrafta 20/150 sola kayar.
    expect(c.centerX, closeTo(0.5 - 20 / 150, 1e-9));
    expect(c.zoom, 1);
  });

  test('yakınlaştırma sınırlı, uzaklaştırma 1 altına inmez', () {
    Crop pinch(double s) => CropMath.gesture(
      slotW: 100,
      slotH: 100,
      wPx: w,
      hPx: h,
      start: Crop.centered,
      fromX: 50,
      fromY: 50,
      toX: 50,
      toY: 50,
      scale: s,
    );
    expect(pinch(20).zoom, CropMath.maxZoom);
    expect(pinch(0.2).zoom, 1);
  });

  test('merkeze yakınsa mıknatıslanır', () {
    final c = CropMath.snap(100, 100, w, h, const Crop(centerX: 0.505));
    expect(c.centerX, 0.5);
  });

  test('etkin çözünürlük yakınlaştırınca düşer', () {
    // 100 mm yuvaya 2000 piksel yükseklik: 508 dpi; 3× yakında ~169.
    expect(CropMath.effectiveDpi(100, 100, w, h, 1), closeTo(508, 0.5));
    expect(
      CropMath.effectiveDpi(100, 100, w, h, 3),
      lessThan(CropMath.minPrintDpi),
    );
  });
}
