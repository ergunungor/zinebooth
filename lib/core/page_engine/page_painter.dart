import 'package:flutter/foundation.dart';

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../design_system/tokens/app_palette.dart';
import '../domain/geometry.dart';
import 'draw_list.dart';
import 'text_layout.dart';

/// Çizim listesini ekrana çizer (Flutter çizicisi). PDF çizicisi 8. adımda aynı listeyi
/// okur.
///
/// [images] fotoğraf kimliği → ekran önizlemesi. Önizlemenin çözünürlüğü önemli değildir;
/// görsel çizim listesindeki alana ölçeklenir.
class PagePainter extends CustomPainter {
  PagePainter({
    required this.drawList,
    required this.images,
    this.imageOpacity,
    this.text = const TextLayoutEngine(),
    this.showEditorHints = true,
    this.showSafeArea = false,
  }) : super(repaint: imageOpacity);

  final DrawList drawList;
  final Map<String, ui.Image> images;

  /// Yalnızca ekranda: yeni yüklenen fotoğrafın belirme opaklığı (anahtar yoksa 1).
  /// Sona erdiğinde çizim PDF ile aynıdır.
  /// Değişince yalnızca yeniden boyanır; widget ağacı yeniden kurulmaz.
  final ValueListenable<Map<String, double>>? imageOpacity;
  final TextLayoutEngine text;

  /// Basılmayan öğeler (boş yuva, ipucu metni) görünsün mü.
  final bool showEditorHints;

  /// Güvenli alan çizgisi (geliştirme ve kontrol için).
  final bool showSafeArea;

  /// İpucu metinlerinin opaklığı; basılan metinden ayrılsın diye.
  static const double _hintOpacity = 0.5;

  /// Güvenli alan çizgisinin kalınlığı, tuval biriminde.
  static const double _guideWidth = 0.25;

  // Aynı komut için kurulan paragraf ve yol yeniden kullanılır.
  static final Expando<ui.Paragraph> _paragraphs = Expando();
  static final Expando<ui.Path> _paths = Expando();

  @override
  void paint(Canvas canvas, Size size) {
    final f = drawList.format;
    canvas
      ..save()
      ..scale(size.width / f.width)
      // Taşma payı ekranda görünmez; sayfa kenarında kesilir.
      ..clipRect(Rect.fromLTWH(0, 0, f.width, f.height));
    canvas.drawRect(
      Rect.fromLTWH(0, 0, f.width, f.height),
      Paint()..color = Color(drawList.background),
    );
    _drawAll(canvas, drawList.ops);
    if (showSafeArea) {
      final s = f.safeArea;
      canvas.drawRect(
        Rect.fromLTRB(s.left, s.top, s.right, s.bottom),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _guideWidth
          ..color = AppPalette.postalBlue,
      );
    }
    canvas.restore();
  }

  void _drawAll(Canvas canvas, List<DrawOp> ops) {
    for (final op in ops) {
      if (!op.printable && !showEditorHints) continue;
      switch (op) {
        case RectOp():
          canvas.drawRect(_rect(op.rect), Paint()..color = Color(op.color));
        case PathOp():
          final path = _paths[op] ??= _toPath(op.path);
          if (op.fill != null) {
            canvas.drawPath(path, Paint()..color = Color(op.fill!));
          }
          if (op.stroke != null) {
            canvas.drawPath(
              path,
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = op.strokeWidth
                ..color = Color(op.stroke!),
            );
          }
        case GradientOp():
          final colors = [for (final c in op.colors) Color(c)];
          canvas.drawRect(
            _rect(op.rect),
            Paint()
              ..shader = op.radial
                  ? ui.Gradient.radial(
                      Offset(op.x0, op.y0),
                      op.radius,
                      colors,
                      op.stops,
                    )
                  : ui.Gradient.linear(
                      Offset(op.x0, op.y0),
                      Offset(op.x1, op.y1),
                      colors,
                      op.stops,
                    ),
          );
        case ImageOp():
          _image(canvas, op);
        case TextLineOp():
          _text(canvas, op);
        case GroupOp():
          canvas
            ..save()
            ..translate(op.centerX, op.centerY)
            ..rotate(op.rotation * math.pi / 180)
            ..translate(-op.centerX, -op.centerY);
          if (op.clip case final clip?) canvas.clipPath(_toPath(clip));
          _drawAll(canvas, op.children);
          canvas.restore();
      }
    }
  }

  void _image(Canvas canvas, ImageOp op) {
    final image = images[op.imageKey];
    final clip = _rect(op.clip);
    final opacity = imageOpacity?.value[op.imageKey] ?? 1;
    if (image == null || opacity < 1) {
      final paint = Paint()..color = AppPalette.line;
      op.oval ? canvas.drawOval(clip, paint) : canvas.drawRect(clip, paint);
      if (image == null) return;
    }
    canvas.save();
    op.oval ? canvas.clipPath(Path()..addOval(clip)) : canvas.clipRect(clip);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      _rect(op.dest),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, opacity),
    );
    canvas.restore();
  }

  /// Satır, ölçüldüğü çözünürlükte yeniden kurulur ve ölçeklenerek çizilir: harf
  /// konumları çizim listesindekilerle aynıdır.
  void _text(Canvas canvas, TextLineOp op) {
    final p = _paragraphs[op] ??= text.lineParagraph(op.text, op.style);
    const k = TextLayoutEngine.pxPerUnit;
    canvas
      ..save()
      ..translate(op.x, op.baseline)
      ..scale(1 / k);
    if (!op.printable) {
      canvas.saveLayer(
        null,
        Paint()..color = const Color.fromRGBO(0, 0, 0, _hintOpacity),
      );
    }
    canvas.drawParagraph(p, Offset(0, -p.alphabeticBaseline));
    if (!op.printable) canvas.restore();
    canvas.restore();
  }

  static Rect _rect(Rect2 r) => Rect.fromLTRB(r.left, r.top, r.right, r.bottom);

  static ui.Path _toPath(PathData data) {
    final path = ui.Path();
    for (final c in data.commands) {
      switch (c) {
        case MoveTo():
          path.moveTo(c.x, c.y);
        case LineTo():
          path.lineTo(c.x, c.y);
        case CubicTo():
          path.cubicTo(c.x1, c.y1, c.x2, c.y2, c.x, c.y);
        case ClosePath():
          path.close();
      }
    }
    return path;
  }

  @override
  bool shouldRepaint(PagePainter old) =>
      old.drawList != drawList ||
      old.images != images ||
      old.imageOpacity != imageOpacity ||
      old.showEditorHints != showEditorHints ||
      old.showSafeArea != showSafeArea;
}

/// Bir sayfayı biçiminin oranında çizen widget.
class PageCanvas extends StatelessWidget {
  const PageCanvas({
    super.key,
    required this.drawList,
    required this.images,
    required this.semanticLabel,
    this.imageOpacity,
    this.showEditorHints = true,
    this.showSafeArea = false,
  });

  final DrawList drawList;
  final Map<String, ui.Image> images;
  final ValueListenable<Map<String, double>>? imageOpacity;

  /// Sayfanın VoiceOver etiketi (yerelleştirilmiş).
  final String semanticLabel;
  final bool showEditorHints;
  final bool showSafeArea;

  @override
  Widget build(BuildContext context) {
    final f = drawList.format;
    return AspectRatio(
      aspectRatio: f.width / f.height,
      child: Semantics(
        label: semanticLabel,
        image: true,
        // Sayfa kendi katmanında: üstündeki kayma, belirme ve kapak uçuşu çizimi
        // tekrarlatmaz, yalnızca katmanı taşır.
        child: RepaintBoundary(
          child: CustomPaint(
            painter: PagePainter(
              drawList: drawList,
              images: images,
              imageOpacity: imageOpacity,
              showEditorHints: showEditorHints,
              showSafeArea: showSafeArea,
            ),
          ),
        ),
      ),
    );
  }
}
