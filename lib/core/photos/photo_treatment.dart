import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../design_system/tokens/app_palette.dart';
import '../page_engine/draw_list.dart';

/// Photobooth stillerinin fotoğraf işlemleri (karar 34): siyah-beyaz, gazete noktası ve
/// iki renk riso. Ekran ve PDF aynı fonksiyonu kullanır; nokta boyu ve riso kayması
/// görselin kısa kenarına oranlı olduğu için önizleme ile baskı aynı görünür.
abstract final class PhotoTreatments {
  /// Kısa kenar bu kadar hücreye bölünür (gazete noktası).
  static const double halftoneCells = 45;

  /// Riso'da pembe katmanın kayması: kısa kenarın bu kadarda biri.
  static const double risoShift = 90;

  /// RGBA pikselleri işler; [src] değişmez.
  static Uint8List apply(
    Uint8List src,
    int width,
    int height,
    PhotoTreatment treatment,
  ) => switch (treatment) {
    PhotoTreatment.none => src,
    PhotoTreatment.mono => _mono(src),
    PhotoTreatment.halftone => _halftone(src, width, height),
    PhotoTreatment.riso => _riso(src, width, height),
  };

  /// [image]'ı işleyip yeni görsel döndürür; hesap arka planda yapılır.
  static Future<ui.Image> image(ui.Image image, PhotoTreatment t) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) throw StateError('Görsel pikselleri okunamadı');
    final out = await compute(_applyMessage, (
      data.buffer.asUint8List(),
      image.width,
      image.height,
      t,
    ));
    final done = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      out,
      image.width,
      image.height,
      ui.PixelFormat.rgba8888,
      done.complete,
    );
    return done.future;
  }

  /// Kodlanmış görseli (JPEG) çözüp işler; PDF için RGBA ve boyut döner.
  static Future<(Uint8List, int, int)> encoded(
    Uint8List bytes,
    PhotoTreatment t,
  ) async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final img = frame.image;
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    final w = img.width, h = img.height;
    img.dispose();
    codec.dispose();
    if (data == null) throw StateError('Görsel pikselleri okunamadı');
    final out = await compute(_applyMessage, (
      data.buffer.asUint8List(),
      w,
      h,
      t,
    ));
    return (out, w, h);
  }

  static Uint8List _applyMessage((Uint8List, int, int, PhotoTreatment) m) =>
      apply(m.$1, m.$2, m.$3, m.$4);

  static double _lum(Uint8List p, int i) =>
      0.299 * p[i] + 0.587 * p[i + 1] + 0.114 * p[i + 2];

  static Uint8List _mono(Uint8List src) {
    final out = Uint8List(src.length);
    for (var i = 0; i < src.length; i += 4) {
      // Kabin fotoğrafı gibi biraz sert.
      final l = ((_lum(src, i) - 128) * 1.15 + 128).clamp(0, 255).round();
      out[i] = l;
      out[i + 1] = l;
      out[i + 2] = l;
      out[i + 3] = 255;
    }
    return out;
  }

  static Uint8List _halftone(Uint8List src, int w, int h) {
    final cell = math.max(3.0, math.min(w, h) / halftoneCells);
    final cols = (w / cell).ceil(), rows = (h / cell).ceil();
    // Hücre başına ortalama koyuluk.
    final sum = Float64List(cols * rows), count = Int32List(cols * rows);
    for (var y = 0; y < h; y++) {
      final row = (y / cell).floor() * cols;
      for (var x = 0; x < w; x++) {
        final c = row + (x / cell).floor();
        sum[c] += _lum(src, (y * w + x) * 4);
        count[c]++;
      }
    }
    final ink = AppPalette.newsInk, paper = AppPalette.newsprint;
    final out = Uint8List(src.length);
    for (var y = 0; y < h; y++) {
      final cy = (y / cell).floor();
      final dy = y + 0.5 - (cy + 0.5) * cell;
      for (var x = 0; x < w; x++) {
        final cx = (x / cell).floor();
        final c = cy * cols + cx;
        final dark = 1 - sum[c] / count[c] / 255;
        final radius = cell * 0.62 * math.sqrt(dark);
        final dx = x + 0.5 - (cx + 0.5) * cell;
        final d = math.sqrt(dx * dx + dy * dy);
        // Kenar yumuşatma: bir piksellik geçiş.
        final t = (radius - d + 0.5).clamp(0.0, 1.0);
        final i = (y * w + x) * 4;
        out[i] = _mix(paper.r, ink.r, t);
        out[i + 1] = _mix(paper.g, ink.g, t);
        out[i + 2] = _mix(paper.b, ink.b, t);
        out[i + 3] = 255;
      }
    }
    return out;
  }

  static Uint8List _riso(Uint8List src, int w, int h) {
    final shift = math.max(1, (math.min(w, h) / risoShift).round());
    final paper = AppPalette.card,
        blue = AppPalette.risoBlue,
        pink = AppPalette.risoPink;
    final out = Uint8List(src.length);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        final a = 1 - _lum(src, i) / 255;
        // Pembe kalıp biraz kaymış basılır (riso'nun tescil kayması).
        final sx = math.max(0, x - shift), sy = math.max(0, y - shift);
        final p = (1 - _lum(src, (sy * w + sx) * 4) / 255) * 0.55;
        double ch(double paperC, double blueC, double pinkC) =>
            paperC * (1 - a * (1 - blueC)) * (1 - p * (1 - pinkC));
        out[i] = (ch(paper.r, blue.r, pink.r) * 255).round();
        out[i + 1] = (ch(paper.g, blue.g, pink.g) * 255).round();
        out[i + 2] = (ch(paper.b, blue.b, pink.b) * 255).round();
        out[i + 3] = 255;
      }
    }
    return out;
  }

  static int _mix(double a, double b, double t) =>
      ((a + (b - a) * t) * 255).round();
}
