import '../domain/canvas_format.dart';
import '../domain/geometry.dart';
import '../domain/issue/issue.dart';
import '../domain/template/template.dart';

/// Sayfaya eklenen pul ve şeritlerin ölçüleri ve şablon öğesine çevrilmesi (karar 38).
///
/// Eklenen öğe, şablondaki pul ve şerit öğeleriyle aynı biçime çevrilir: motor, PDF ve
/// düzenleyicideki dokunma alanları onu şablonun parçası gibi işler (WYSIWYG).
abstract final class StickerGeometry {
  /// Pul ölçüleri (mm); oran şablonlardaki pullarla aynı (~4:5).
  static const Map<StickerSize, (double, double)> _stamp = {
    StickerSize.small: (36, 45),
    StickerSize.medium: (48, 60),
    StickerSize.large: (64, 80),
  };

  /// Şerit ölçüleri (mm); oran şerit tabakasındaki gibi 44:172. En büyüğü A5'in
  /// güvenli alanına sığar.
  static const Map<StickerSize, (double, double)> _booth = {
    StickerSize.small: (26, 101.6),
    StickerSize.medium: (32, 125.1),
    StickerSize.large: (40, 156.4),
  };

  /// Döndürürken bu kadar dereceden yakınsa düz konuma yapışır.
  static const double snapDegrees = 3;

  /// Öğenin ölçüsü (mm); kısa şerit aynı genişlikte, kare sayısına göre kısalır.
  static (double, double) sizeOf(PageSticker sticker) => switch (sticker.kind) {
    StickerKind.stamp => _stamp[sticker.size]!,
    StickerKind.booth => (
      _booth[sticker.size]!.$1,
      BoothElement.heightFor(_booth[sticker.size]!.$1, sticker.frames),
    ),
  };

  /// Öğenin kutusu: merkez, döndürülmüş hâli sayfanın içinde kalacak şekilde
  /// sıkıştırılır (karar 38: güvenli alan değil, sayfa kenarı).
  static Box boxOf(PageSticker sticker, CanvasFormat format) {
    final (w, h) = sizeOf(sticker);
    final (cx, cy) = clampCenter(sticker, format);
    return Box(
      x: cx - w / 2,
      y: cy - h / 2,
      w: w,
      h: h,
      rotation: sticker.rotation,
    );
  }

  static Rect2 _rotatedSize(PageSticker sticker) {
    final (w, h) = sizeOf(sticker);
    return Box(
      x: 0,
      y: 0,
      w: w,
      h: h,
      rotation: sticker.rotation,
    ).rotatedBounds;
  }

  /// [sticker]'ın merkezi, sayfaya sığacak en yakın noktaya çekilmiş hâli.
  static (double, double) clampCenter(
    PageSticker sticker,
    CanvasFormat format,
  ) {
    final b = _rotatedSize(sticker);
    final page = format.bounds;
    double clamp(double v, double lo, double hi) =>
        lo > hi ? (lo + hi) / 2 : v.clamp(lo, hi);
    return (
      clamp(sticker.x, page.left + b.width / 2, page.right - b.width / 2),
      clamp(sticker.y, page.top + b.height / 2, page.bottom - b.height / 2),
    );
  }

  /// Öğe baskı güvenli alanının dışına taşıyor mu (ekranda uyarı çizgisi için).
  static bool outsideSafeArea(PageSticker sticker, CanvasFormat format) {
    final b = boxOf(sticker, format).rotatedBounds;
    final safe = format.safeArea;
    const eps = 1e-6;
    return b.left < safe.left - eps ||
        b.top < safe.top - eps ||
        b.right > safe.right + eps ||
        b.bottom > safe.bottom + eps;
  }

  /// Açıyı (−180, 180] aralığına getirir; düz konuma yakınsa 0 yapar.
  static double snapRotation(double degrees) {
    var a = degrees % 360;
    if (a > 180) a -= 360;
    return a.abs() < snapDegrees ? 0 : a;
  }

  /// Şablon öğesi karşılığı; stil ve içerik sayfanın haritalarından öğe kimliğiyle gelir.
  static TemplateElement elementOf(PageSticker sticker, CanvasFormat format) {
    final box = boxOf(sticker, format);
    return switch (sticker.kind) {
      StickerKind.stamp => StampElement(id: sticker.id, box: box),
      StickerKind.booth => BoothElement(
        id: sticker.id,
        box: box,
        frames: sticker.frames,
      ),
    };
  }

  /// [template] ile sayfadaki eklenen öğeler, şablonun üstünde.
  static Template withStickers(Template template, IssuePage page) {
    if (page.stickers.isEmpty) return template;
    return Template(
      id: template.id,
      name: template.name,
      kind: template.kind,
      format: template.format,
      family: template.family,
      background: template.background,
      toggles: template.toggles,
      elements: [
        ...template.elements,
        for (final s in page.stickers) elementOf(s, template.format),
      ],
    );
  }
}
