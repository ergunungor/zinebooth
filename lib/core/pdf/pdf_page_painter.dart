import 'dart:math' as math;

import 'package:flutter/widgets.dart' show Matrix4;
import 'package:pdf/pdf.dart';

import '../design_system/tokens/app_palette.dart';
import '../page_engine/draw_list.dart';
import 'pdf_fonts.dart';

/// Çizim listesini bir PDF sayfasına çizer: ekran çizicisinin (`PagePainter`) PDF
/// karşılığı, aynı komutlar aynı sırayla (karar 2).
///
/// Sayfa kesim boyutundadır (okuma PDF'i, taşma payı yok); kenara taşan öğeler sayfa
/// kenarında kesilir. Basılmayan komutlar (boş yuva, ipucu) atlanır.
class PdfPagePainter {
  PdfPagePainter({required this.fonts, required this.images});

  final PdfFontBinding fonts;

  /// Fotoğraf kimliği → belgeye eklenmiş görsel.
  final Map<String, PdfImage> images;

  /// Çizilen sayfanın belgesi (gölgelendirme ve maske nesneleri buna eklenir).
  late PdfDocument _document;

  /// Sayfayı belgeye ekler ve çizer.
  PdfPage addPage(PdfDocument document, DrawList list) {
    final f = list.format;
    return addSheet(document, f.width, f.height, [(list, 0, 0)]);
  }

  /// [widthMm] × [heightMm] boyutunda bir sayfa ekler ve her çizim listesini verilen
  /// konuma (mm, sol üstten) kesim boyutunda kırparak çizer. Kitapçık yaprağının bir
  /// yüzü: yatay A4'e yan yana iki A5 sayfa.
  PdfPage addSheet(
    PdfDocument document,
    double widthMm,
    double heightMm,
    List<(DrawList, double, double)> pages,
  ) {
    _document = document;
    final page = PdfPage(
      document,
      pageFormat: PdfPageFormat(
        widthMm * PdfPageFormat.mm,
        heightMm * PdfPageFormat.mm,
      ),
    );
    final g = page.getGraphics();
    // Tuval birimi (mm), y aşağı doğru: ekranla aynı koordinatlar.
    g.setTransform(
      Matrix4.identity()
        ..translateByDouble(0, heightMm * PdfPageFormat.mm, 0, 1)
        ..scaleByDouble(PdfPageFormat.mm, -PdfPageFormat.mm, 1, 1),
    );
    for (final (list, x, y) in pages) {
      final f = list.format;
      g
        ..saveContext()
        ..setTransform(Matrix4.translationValues(x, y, 0))
        // Sayfanın kesim alanı: taşma payına uzanan öğeler komşu sayfaya geçmez.
        ..drawRect(0, 0, f.width, f.height)
        ..clipPath();
      _fill(g, list.background);
      g
        ..drawRect(0, 0, f.width, f.height)
        ..fillPath();
      _drawAll(g, list.ops);
      g.restoreContext();
    }
    return page;
  }

  void _drawAll(PdfGraphics g, List<DrawOp> ops) {
    for (final op in ops) {
      if (!op.printable) continue;
      switch (op) {
        case RectOp(:final rect):
          _fill(g, op.color);
          g
            ..drawRect(rect.left, rect.top, rect.width, rect.height)
            ..fillPath();
          _resetAlpha(g, op.color);
        case PathOp():
          _path(g, op);
        case GradientOp():
          _gradient(g, op);
        case ImageOp():
          _image(g, op);
        case TextLineOp():
          _text(g, op);
        case GroupOp():
          g
            ..saveContext()
            ..setTransform(
              Matrix4.identity()
                ..translateByDouble(op.centerX, op.centerY, 0, 1)
                ..rotateZ(op.rotation * math.pi / 180)
                ..translateByDouble(-op.centerX, -op.centerY, 0, 1),
            );
          if (op.clip case final clip?) {
            _trace(g, clip);
            g.clipPath();
          }
          _drawAll(g, op.children);
          g.restoreContext();
      }
    }
  }

  static void _trace(PdfGraphics g, PathData path) {
    for (final c in path.commands) {
      switch (c) {
        case MoveTo():
          g.moveTo(c.x, c.y);
        case LineTo():
          g.lineTo(c.x, c.y);
        case CubicTo():
          g.curveTo(c.x1, c.y1, c.x2, c.y2, c.x, c.y);
        case ClosePath():
          g.closePath();
      }
    }
  }

  void _path(PdfGraphics g, PathOp op) {
    void trace() => _trace(g, op.path);

    if (op.fill case final fill?) {
      _fill(g, fill);
      trace();
      g.fillPath();
      _resetAlpha(g, fill);
    }
    if (op.stroke case final stroke?) {
      g
        ..saveContext()
        ..setStrokeColor(PdfColor.fromInt(stroke))
        ..setLineWidth(op.strokeWidth);
      _alpha(g, stroke, stroke: true);
      trace();
      g
        ..strokePath()
        ..restoreContext();
    }
  }

  void _image(PdfGraphics g, ImageOp op) {
    final c = op.clip;
    final image = images[op.imageKey];
    void outline() => op.oval
        ? g.drawEllipse(
            (c.left + c.right) / 2,
            (c.top + c.bottom) / 2,
            c.width / 2,
            c.height / 2,
          )
        : g.drawRect(c.left, c.top, c.width, c.height);
    g.saveContext();
    if (image == null) {
      // Ekrandaki gibi: görsel yüklenemediyse yuva çizgi renginde.
      outline();
      g
        ..setFillColor(_missing)
        ..fillPath()
        ..restoreContext();
      return;
    }
    final d = op.dest;
    outline();
    g
      ..clipPath()
      // Görsel PDF'te alttan yukarı çizilir; dest'in alt kenarında yerel olarak çevrilir.
      ..setTransform(
        Matrix4.identity()
          ..translateByDouble(d.left, d.bottom, 0, 1)
          ..scaleByDouble(1, -1, 1, 1),
      )
      ..drawImage(image, 0, 0, d.width, d.height)
      ..restoreContext();
  }

  /// Her harf, sayfa motorunun ölçtüğü konuma ayrı ayrı konur: ekranla aynı yerleşim.
  void _text(PdfGraphics g, TextLineOp op) {
    final s = op.style;
    g
      ..saveContext()
      ..setTransform(
        Matrix4.identity()
          ..translateByDouble(op.x, op.baseline, 0, 1)
          ..scaleByDouble(1, -1, 1, 1),
      )
      ..setFillColor(PdfColor.fromInt(s.color));
    _alpha(g, s.color);
    for (final glyph in op.glyphs) {
      if (glyph.text.trim().isEmpty) continue;
      final font = fonts.fontFor(s.family, s.weight, s.italic, glyph.text);
      g.drawString(font, s.size, glyph.text, glyph.x, 0);
    }
    g.restoreContext();
  }

  static final PdfColor _missing = PdfColor.fromInt(AppPalette.line.toARGB32());

  /// PDF'te gölgelendirme (shading) saydamlık taşımaz: renk bir shading ile, saydamlık
  /// aynı geometrideki gri bir shading'den yapılan yumuşak maskeyle (luminosity) çizilir.
  /// Böylece geçiş ekrandaki gibi kesintisizdir, şeritlere bölünmez.
  void _gradient(PdfGraphics g, GradientOp op) {
    final document = _document;
    final r = op.rect;
    PdfShading shading(List<PdfColor> colors) => PdfShading(
      document,
      shadingType: op.radial ? PdfShadingType.radial : PdfShadingType.axial,
      boundingBox: PdfRect(r.left, r.top, r.width, r.height),
      function: PdfBaseFunction.colorsAndStops(document, colors, op.stops),
      start: PdfPoint(op.x0, op.y0),
      end: op.radial ? PdfPoint(op.x0, op.y0) : PdfPoint(op.x1, op.y1),
      radius0: op.radial ? 0 : null,
      radius1: op.radial ? op.radius : null,
      extendStart: true,
      extendEnd: true,
    );

    g
      ..saveContext()
      ..drawRect(r.left, r.top, r.width, r.height)
      ..clipPath();
    final alphas = [for (final c in op.colors) (c >>> 24) / 255];
    if (alphas.any((a) => a < 1)) {
      // BBox, PdfRect'in sırasıyla [sol alt sağ üst] olarak yazılır.
      final mask = PdfSoftMask(
        document,
        boundingBox: PdfRect(r.left, r.top, r.right, r.bottom),
      );
      mask.getGraphics()!.applyShader(
        shading([for (final a in alphas) PdfColor(a, a, a)]),
      );
      g.setGraphicState(PdfGraphicState(softMask: mask));
    }
    g
      ..applyShader(
        shading([for (final c in op.colors) PdfColor.fromInt(c | 0xFF000000)]),
      )
      ..restoreContext();
  }

  void _fill(PdfGraphics g, int argb) {
    g.setFillColor(PdfColor.fromInt(argb));
    _alpha(g, argb);
  }

  /// Yarı saydam renk (palette yok ama model izin veriyor) grafik durumuyla çizilir.
  void _alpha(PdfGraphics g, int argb, {bool stroke = false}) {
    final a = (argb >>> 24) / 255;
    if (a >= 1) return;
    g.setGraphicState(
      stroke
          ? PdfGraphicState(strokeOpacity: a)
          : PdfGraphicState(fillOpacity: a),
    );
  }

  void _resetAlpha(PdfGraphics g, int argb) {
    if ((argb >>> 24) < 255) {
      g.setGraphicState(const PdfGraphicState(fillOpacity: 1));
    }
  }
}
