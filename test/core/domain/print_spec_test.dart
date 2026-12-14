import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/domain/print_spec.dart';

void main() {
  test('Güvenli alan 128 × 190 mm', () {
    expect(PrintSpec.safeWidthMm, 128);
    expect(PrintSpec.safeHeightMm, 190);
  });

  test('Tam A5 için 1748 × 2480 piksel ≈ 300 DPI (dokümandaki örnek)', () {
    final dpi = PrintSpec.effectiveDpi(
      widthPx: 1748,
      heightPx: 2480,
      slotWidthMm: PrintSpec.pageWidthMm,
      slotHeightMm: PrintSpec.pageHeightMm,
    );
    expect(dpi, closeTo(300, 0.5));
  });

  test('Cover yerleşimde kısa kalan kenar sınırlar', () {
    // 12 MP yatay fotoğraf (4032 × 3024) dikey güvenli alanda: yükseklik sınırlar.
    final dpi = PrintSpec.effectiveDpi(
      widthPx: 4032,
      heightPx: 3024,
      slotWidthMm: 128,
      slotHeightMm: 190,
    );
    expect(dpi, closeTo(3024 * 25.4 / 190, 1e-9));
  });

  test('Yakınlaştırma çözünürlüğü düşürür', () {
    final base = PrintSpec.effectiveDpi(
      widthPx: 3000,
      heightPx: 3000,
      slotWidthMm: 100,
      slotHeightMm: 100,
    );
    final zoomed = PrintSpec.effectiveDpi(
      widthPx: 3000,
      heightPx: 3000,
      slotWidthMm: 100,
      slotHeightMm: 100,
      zoom: 2,
    );
    expect(zoomed, base / 2);
  });
}
