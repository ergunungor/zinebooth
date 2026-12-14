import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'json_reader.dart';

/// Eksenlere hizalı dikdörtgen, tuval biriminde (baskıda mm).
@immutable
class Rect2 {
  const Rect2(this.left, this.top, this.right, this.bottom);

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;

  /// [other] tamamen bunun içinde mi ([tolerance] kadar taşma serbest).
  bool contains(Rect2 other, {double tolerance = 1e-6}) =>
      other.left >= left - tolerance &&
      other.top >= top - tolerance &&
      other.right <= right + tolerance &&
      other.bottom <= bottom + tolerance;

  @override
  bool operator ==(Object other) =>
      other is Rect2 &&
      other.left == left &&
      other.top == top &&
      other.right == right &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(left, top, right, bottom);

  @override
  String toString() =>
      'Rect2(${left.toStringAsFixed(2)}, ${top.toStringAsFixed(2)}, '
      '${right.toStringAsFixed(2)}, ${bottom.toStringAsFixed(2)})';
}

/// Şablon öğesinin yeri: sol üst köşe, boyut ve merkez etrafında dönüş (derece, saat
/// yönünde pozitif).
@immutable
class Box {
  const Box({
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    this.rotation = 0,
  });

  factory Box.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    final box = Box(
      x: r.number('x'),
      y: r.number('y'),
      w: r.number('w'),
      h: r.number('h'),
      rotation: r.optNumber('rotation', 0),
    );
    if (box.w < 0 || box.h < 0) {
      throw JsonFormatException(path, 'genişlik ve yükseklik negatif olamaz');
    }
    return box;
  }

  final double x;
  final double y;
  final double w;
  final double h;

  /// Derece.
  final double rotation;

  double get centerX => x + w / 2;
  double get centerY => y + h / 2;

  Rect2 get rect => Rect2(x, y, x + w, y + h);

  /// Dönmüş hâlinin kapladığı eksen hizalı alan (güvenli alan kontrolü için).
  Rect2 get rotatedBounds {
    if (rotation == 0) return rect;
    final a = rotation * math.pi / 180;
    final c = math.cos(a).abs();
    final s = math.sin(a).abs();
    final bw = w * c + h * s;
    final bh = w * s + h * c;
    return Rect2(
      centerX - bw / 2,
      centerY - bh / 2,
      centerX + bw / 2,
      centerY + bh / 2,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Box &&
      other.x == x &&
      other.y == y &&
      other.w == w &&
      other.h == h &&
      other.rotation == rotation;

  @override
  int get hashCode => Object.hash(x, y, w, h, rotation);
}

/// Kenar payları, tuval biriminde.
@immutable
class EdgeInsets2 {
  const EdgeInsets2({
    required this.top,
    required this.right,
    required this.bottom,
    required this.left,
  });

  const EdgeInsets2.all(double v) : this(top: v, right: v, bottom: v, left: v);

  final double top;
  final double right;
  final double bottom;
  final double left;
}
