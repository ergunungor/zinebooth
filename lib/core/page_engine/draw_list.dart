import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../domain/canvas_format.dart';
import '../domain/geometry.dart';

/// Bir sayfanın çizim listesi (DECISIONS.md, karar 2).
///
/// Sayfa motoru şablon ve içerikten bu listeyi **bir kez** üretir; ekran çizicisi ve PDF
/// çizicisi aynı listeyi çizer. Bütün ölçüler tuval biriminde (baskıda mm), renkler ARGB.
@immutable
class DrawList {
  const DrawList({
    required this.format,
    required this.background,
    required this.ops,
  });

  final CanvasFormat format;
  final int background;
  final List<DrawOp> ops;

  /// Ağaçtaki bütün komutlar (grupların içi dahil), çiziliş sırasıyla.
  Iterable<DrawOp> get flattened sync* {
    Iterable<DrawOp> walk(List<DrawOp> list) sync* {
      for (final op in list) {
        yield op;
        if (op is GroupOp) yield* walk(op.children);
      }
    }

    yield* walk(ops);
  }
}

/// Çizim komutu.
///
/// [printable] false ise komut yalnızca editörde görünür (boş yuva, ipucu metni); PDF ve
/// PNG çıktısı onu atlar.
@immutable
sealed class DrawOp {
  const DrawOp({this.printable = true});

  final bool printable;
}

/// Dolu dikdörtgen.
class RectOp extends DrawOp {
  const RectOp({required this.rect, required this.color, super.printable});

  final Rect2 rect;
  final int color;
}

/// Yol: doldurulur, çizilir ya da ikisi birden.
class PathOp extends DrawOp {
  const PathOp({
    required this.path,
    this.fill,
    this.stroke,
    this.strokeWidth = 0,
    super.printable,
  }) : assert(fill != null || stroke != null);

  final PathData path;
  final int? fill;
  final int? stroke;

  /// Tuval biriminde.
  final double strokeWidth;
}

/// Renk geçişiyle dolu dikdörtgen. Renkler ARGB; saydamlık da geçişin parçası.
///
/// Doğrusalda geçiş (x0, y0)'dan (x1, y1)'e; dairesel olanda (x0, y0) merkez,
/// [radius] yarıçap. İki uçtan sonrası uçtaki rengi sürdürür; [rect] dışına çizilmez.
class GradientOp extends DrawOp {
  const GradientOp({
    required this.rect,
    required this.radial,
    required this.x0,
    required this.y0,
    this.x1 = 0,
    this.y1 = 0,
    this.radius = 0,
    required this.colors,
    required this.stops,
  }) : assert(colors.length == stops.length && colors.length >= 2);

  final Rect2 rect;
  final bool radial;
  final double x0;
  final double y0;
  final double x1;
  final double y1;
  final double radius;
  final List<int> colors;
  final List<double> stops;
}

/// Fotoğraf: görselin tamamı [dest] alanına çizilir, [clip] ile kırpılır.
///
/// PDF, orijinal JPEG'i yeniden kodlamadan gömer ve aynı kırpma alanıyla maskeler; ekran
/// önizlemeyi aynı [dest] alanına çizer. Kaynak çözünürlüğü önemli değildir.
/// Fotoğrafa uygulanan baskı işlemi (karar 34): siyah-beyaz, gazete noktası, riso.
enum PhotoTreatment { none, mono, halftone, riso }

class ImageOp extends DrawOp {
  const ImageOp({
    required this.photoId,
    required this.clip,
    required this.dest,
    this.oval = false,
    this.treatment = PhotoTreatment.none,
  });

  final String photoId;
  final PhotoTreatment treatment;

  /// Görsel haritasındaki anahtar: işlenmemiş fotoğraf için kimliği, işlenmiş için
  /// `kimlik@işlem`. Ekran ve PDF aynı anahtarla arar.
  String get imageKey => imageKeyFor(photoId, treatment);

  static String imageKeyFor(String photoId, PhotoTreatment t) =>
      t == PhotoTreatment.none ? photoId : '$photoId@${t.name}';
  final Rect2 clip;
  final Rect2 dest;

  /// true ise kırpma [clip]'e oturan elipstir.
  final bool oval;
}

/// Metnin tek satırı. Harflerin konumu sayfa motorunda bir kez ölçülür (karar 1A); PDF her
/// harfi [glyphs]'teki konuma koyar, ekran aynı satırı aynı ölçüyle çizer.
class TextLineOp extends DrawOp {
  const TextLineOp({
    required this.text,
    required this.style,
    required this.x,
    required this.baseline,
    required this.width,
    required this.glyphs,
    super.printable,
  });

  /// Satırın son hâli (büyük harf dönüşümü ve "…" uygulanmış).
  final String text;
  final GlyphStyle style;

  /// Satırın sol kenarı ve taban çizgisi.
  final double x;
  final double baseline;
  final double width;

  /// Harf kümeleri; `x` satırın soluna göre.
  final List<PlacedGlyph> glyphs;
}

/// Döndürülmüş grup: çocuklar sayfa koordinatında verilir, grup [centerX], [centerY]
/// etrafında [rotation] derece (saat yönünde) döndürülür.
class GroupOp extends DrawOp {
  const GroupOp({
    this.centerX = 0,
    this.centerY = 0,
    this.rotation = 0,
    required this.children,
    this.clip,
  });

  final double centerX;
  final double centerY;
  final double rotation;
  final List<DrawOp> children;

  /// Verilirse çocuklar bu yolun içine kırpılır (dönüşten sonra, grup koordinatında).
  final PathData? clip;
}

/// Metin çizim stili: font ailesi ve boyutu, sayfa stilinden çözülmüş.
@immutable
class GlyphStyle {
  const GlyphStyle({
    required this.family,
    required this.weight,
    required this.italic,
    required this.size,
    required this.tracking,
    required this.color,
    required this.language,
  });

  final String family;
  final int weight;
  final bool italic;

  /// Font boyutu, tuval biriminde.
  final double size;

  /// Harf aralığı, em.
  final double tracking;
  final int color;

  /// Metnin dili (harf biçimlendirme kuralları için), ör. `tr`.
  final String language;

  @override
  bool operator ==(Object other) =>
      other is GlyphStyle &&
      other.family == family &&
      other.weight == weight &&
      other.italic == italic &&
      other.size == size &&
      other.tracking == tracking &&
      other.color == color &&
      other.language == language;

  @override
  int get hashCode =>
      Object.hash(family, weight, italic, size, tracking, color, language);
}

/// Bir harf kümesi (grapheme) ve satır içindeki konumu.
@immutable
class PlacedGlyph {
  const PlacedGlyph(this.text, this.x);

  final String text;
  final double x;
}

/// Yol komutları. Ekran ve PDF aynı komutları çizer.
@immutable
sealed class PathCommand {
  const PathCommand();
}

class MoveTo extends PathCommand {
  const MoveTo(this.x, this.y);
  final double x;
  final double y;
}

class LineTo extends PathCommand {
  const LineTo(this.x, this.y);
  final double x;
  final double y;
}

class CubicTo extends PathCommand {
  const CubicTo(this.x1, this.y1, this.x2, this.y2, this.x, this.y);
  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final double x;
  final double y;
}

class ClosePath extends PathCommand {
  const ClosePath();
}

/// Değişmez yol.
@immutable
class PathData {
  const PathData(this.commands);

  /// [r]'ye oturan elips, dört kübik Bezier ile.
  factory PathData.oval(Rect2 r) {
    const k = 0.5522847498; // çeyrek daire için kontrol noktası oranı
    final cx = (r.left + r.right) / 2, cy = (r.top + r.bottom) / 2;
    final rx = r.width / 2, ry = r.height / 2;
    final ox = rx * k, oy = ry * k;
    return PathData([
      MoveTo(cx + rx, cy),
      CubicTo(cx + rx, cy + oy, cx + ox, cy + ry, cx, cy + ry),
      CubicTo(cx - ox, cy + ry, cx - rx, cy + oy, cx - rx, cy),
      CubicTo(cx - rx, cy - oy, cx - ox, cy - ry, cx, cy - ry),
      CubicTo(cx + ox, cy - ry, cx + rx, cy - oy, cx + rx, cy),
      const ClosePath(),
    ]);
  }

  /// [r] dikdörtgeni.
  factory PathData.rect(Rect2 r) => PathData([
    MoveTo(r.left, r.top),
    LineTo(r.right, r.top),
    LineTo(r.right, r.bottom),
    LineTo(r.left, r.bottom),
    const ClosePath(),
  ]);

  final List<PathCommand> commands;

  /// Bütün uç ve kontrol noktalarını kapsayan alan. Bezier eğrisi kontrol noktalarının
  /// dışına çıkmadığı için yolun kendisini de kapsar.
  Rect2 get controlBounds {
    var minX = double.infinity, minY = double.infinity;
    var maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    void add(double x, double y) {
      minX = math.min(minX, x);
      minY = math.min(minY, y);
      maxX = math.max(maxX, x);
      maxY = math.max(maxY, y);
    }

    for (final c in commands) {
      switch (c) {
        case MoveTo(:final x, :final y) || LineTo(:final x, :final y):
          add(x, y);
        case CubicTo():
          add(c.x1, c.y1);
          add(c.x2, c.y2);
          add(c.x, c.y);
        case ClosePath():
          break;
      }
    }
    return Rect2(minX, minY, maxX, maxY);
  }
}

/// [PathData] kurucu. Yaylar kübik Bezier eğrilerine çevrilir (PDF'te yay komutu yok).
class PathBuilder {
  final List<PathCommand> _commands = [];
  double _x = 0;
  double _y = 0;

  void moveTo(double x, double y) {
    _commands.add(MoveTo(x, y));
    _x = x;
    _y = y;
  }

  void lineTo(double x, double y) {
    _commands.add(LineTo(x, y));
    _x = x;
    _y = y;
  }

  void cubicTo(double x1, double y1, double x2, double y2, double x, double y) {
    _commands.add(CubicTo(x1, y1, x2, y2, x, y));
    _x = x;
    _y = y;
  }

  /// Merkezi ([cx], [cy]) olan yay; açılar radyan, y aşağı doğru. Başlangıç noktası mevcut
  /// noktadan farklıysa oraya düz çizgi çekilir.
  void arc(double cx, double cy, double r, double start, double sweep) {
    final sx = cx + r * math.cos(start);
    final sy = cy + r * math.sin(start);
    if (_commands.isEmpty) {
      moveTo(sx, sy);
    } else if ((sx - _x).abs() > 1e-9 || (sy - _y).abs() > 1e-9) {
      lineTo(sx, sy);
    }
    // En fazla 90°'lik parçalar: Bezier yaklaşımı bu aralıkta çok hassas.
    final parts = math.max(1, (sweep.abs() / (math.pi / 2)).ceil());
    final step = sweep / parts;
    final k = 4 / 3 * math.tan(step / 4);
    var a = start;
    for (var i = 0; i < parts; i++) {
      final b = a + step;
      final ca = math.cos(a), sa = math.sin(a);
      final cb = math.cos(b), sb = math.sin(b);
      cubicTo(
        cx + r * (ca - k * sa),
        cy + r * (sa + k * ca),
        cx + r * (cb + k * sb),
        cy + r * (sb - k * cb),
        cx + r * cb,
        cy + r * sb,
      );
      a = b;
    }
  }

  /// Tam daire (kendi alt yolu).
  void circle(double cx, double cy, double r) {
    moveTo(cx + r, cy);
    arc(cx, cy, r, 0, 2 * math.pi);
    close();
  }

  void close() => _commands.add(const ClosePath());

  PathData build() => PathData(List.unmodifiable(_commands));
}
