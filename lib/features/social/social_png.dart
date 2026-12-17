import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/data/issue_library.dart';
import '../../core/design_system/tokens/app_palette.dart';
import '../../core/domain/canvas_format.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/page_engine/draw_list.dart';
import '../../core/page_engine/issue_layout.dart';
import '../../core/page_engine/page_painter.dart';
import '../../core/photos/photo_treatment.dart';
import '../album/issue_pdf_export.dart';

/// Sosyal çıktının PNG'leri (karar 41). Sayfalar ekrandaki ve PDF'teki çizim
/// listesinden, aynı çiziciyle çizilir (WYSIWYG); yalnızca fotoğraflar ekran
/// önizlemesi yerine tam çözünürlükten okunur.
abstract final class SocialPng {
  /// Fotoğrafların çözüldüğü en uzun kenar: 1080 px genişlikte en büyük yuva ve
  /// yakınlaştırma payı için yeterli, bellek için sınırlı.
  static const int _photoLongSide = 2160;

  /// Tek sayfa ve kaydırmalı gönderi çerçevesi: 4:5 gönderide sayfanın kenar payı
  /// (gönderi yüksekliğine oran) ve gölgesi.
  static const double _pageInset = 0.067;
  static const double _spreadInset = 0.035;
  static const double _shadowElevation = 24;

  /// [list]'i [format] ölçüsünde (ör. 1080 × 1920) PNG'ye çizer.
  static Future<Uint8List> page(
    IssueLibrary library,
    Issue issue,
    DrawList list,
  ) async {
    final (w, h) = list.format.pixelSize;
    return _render(library, issue, [list], w, h, (canvas, images) {
      PagePainter(
        drawList: list,
        images: images,
        showEditorHints: false,
      ).paint(canvas, Size(w.toDouble(), h.toDouble()));
    });
  }

  /// Dergi sayfası, 4:5 gönderinin ortasında, zeminiyle zıt bir çerçevede.
  static Future<Uint8List> framedPage(
    IssueLibrary library,
    Issue issue,
    DrawList list,
  ) {
    final (w, h) = CanvasFormat.post.pixelSize;
    final f = list.format;
    final pageH = h * (1 - 2 * _pageInset);
    final pageW = pageH * f.width / f.height;
    final rect = Rect.fromLTWH((w - pageW) / 2, (h - pageH) / 2, pageW, pageH);
    return _render(library, issue, [list], w, h, (canvas, images) {
      _frame(canvas, w, h, list.background);
      _paintPage(canvas, list, images, rect);
    });
  }

  /// Açık dergi: iki karşılıklı sayfa yan yana, 4:5 gönderide.
  static Future<Uint8List> framedSpread(
    IssueLibrary library,
    Issue issue,
    DrawList left,
    DrawList right,
  ) {
    final (w, h) = CanvasFormat.post.pixelSize;
    final f = left.format;
    final pageW = w * (1 - 2 * _spreadInset) / 2;
    final pageH = pageW * f.height / f.width;
    final top = (h - pageH) / 2;
    final l = Rect.fromLTWH(w / 2 - pageW, top, pageW, pageH);
    final r = Rect.fromLTWH(w / 2, top, pageW, pageH);
    return _render(library, issue, [left, right], w, h, (canvas, images) {
      _frame(canvas, w, h, left.background);
      canvas.drawShadow(
        Path()..addRect(l.expandToInclude(r)),
        AppPalette.night,
        _shadowElevation,
        false,
      );
      _paintPage(canvas, left, images, l, shadow: false);
      _paintPage(canvas, right, images, r, shadow: false);
      // Sırt: ortada hafif bir kat gölgesi.
      final gutter = Rect.fromLTRB(
        l.right - pageW * 0.06,
        top,
        r.left + pageW * 0.06,
        top + pageH,
      );
      canvas.drawRect(
        gutter,
        Paint()
          ..shader = ui.Gradient.linear(
            gutter.centerLeft,
            gutter.centerRight,
            [
              AppPalette.night.withValues(alpha: 0),
              AppPalette.night.withValues(alpha: 0.28),
              AppPalette.night.withValues(alpha: 0),
            ],
            const [0, 0.5, 1],
          ),
      );
    });
  }

  /// Albümün kaydırmalı gönderisi: açık dergi (2. ve 3. sayfa), sonra sayfalar tek
  /// tek. Instagram en çok 20 görsel alır.
  static Future<List<Uint8List>> carousel(
    IssueLibrary library,
    Issue issue,
  ) async {
    const maxItems = 20;
    final lists = [
      for (var i = 0; i < issue.pages.length; i++)
        ?layoutIssuePage(issue, i, library.catalog),
    ];
    final out = <Uint8List>[];
    if (lists.length >= 3) {
      out.add(await framedSpread(library, issue, lists[1], lists[2]));
    }
    for (final list in lists) {
      if (out.length >= maxItems) break;
      out.add(await framedPage(library, issue, list));
    }
    return out;
  }

  /// PNG'leri geçici klasöre yazar (öncekiler silinir) ve dosyaları döner.
  static Future<List<File>> write(List<Uint8List> images, String name) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/social');
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final base = safeFileName(name);
    return [
      for (final (i, bytes) in images.indexed)
        await File(
          images.length == 1
              ? '${dir.path}/$base.png'
              : '${dir.path}/$base ${(i + 1).toString().padLeft(2, '0')}.png',
        ).writeAsBytes(bytes, flush: true),
    ];
  }

  static void _frame(Canvas canvas, int w, int h, int pageBackground) {
    // Sayfa zemininin tersi: koyu sayfa krem masada, açık sayfa koyu zeminde durur.
    final light = Color(pageBackground).computeLuminance() > 0.5;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
      Paint()..color = light ? AppPalette.night : AppPalette.paper,
    );
  }

  static void _paintPage(
    Canvas canvas,
    DrawList list,
    Map<String, ui.Image> images,
    Rect rect, {
    bool shadow = true,
  }) {
    if (shadow) {
      canvas.drawShadow(
        Path()..addRect(rect),
        AppPalette.night,
        _shadowElevation,
        false,
      );
    }
    canvas
      ..save()
      ..translate(rect.left, rect.top);
    PagePainter(
      drawList: list,
      images: images,
      showEditorHints: false,
    ).paint(canvas, rect.size);
    canvas.restore();
  }

  static Future<Uint8List> _render(
    IssueLibrary library,
    Issue issue,
    List<DrawList> lists,
    int w,
    int h,
    void Function(Canvas canvas, Map<String, ui.Image> images) paint,
  ) async {
    final images = await _images(
      library,
      issue,
      lists.expand((l) => l.flattened.whereType<ImageOp>()),
    );
    try {
      final recorder = ui.PictureRecorder();
      paint(Canvas(recorder), images);
      final picture = recorder.endRecording();
      final image = await picture.toImage(w, h);
      picture.dispose();
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        return data!.buffer.asUint8List();
      } finally {
        image.dispose();
      }
    } finally {
      for (final i in images.values) {
        i.dispose();
      }
    }
  }

  /// Sayfadaki fotoğraflar, tam çözünürlükten (sınırlı) ve işlenmiş hâlleriyle.
  static Future<Map<String, ui.Image>> _images(
    IssueLibrary library,
    Issue issue,
    Iterable<ImageOp> ops,
  ) async {
    final out = <String, ui.Image>{};
    for (final op in ops) {
      if (out.containsKey(op.imageKey)) continue;
      final photo = issue.photos[op.photoId];
      if (photo == null) continue;
      final file = library.store.photoFile(issue.id, photo);
      if (!await file.exists()) continue;
      final original = await _decode(file.path);
      if (op.treatment == PhotoTreatment.none) {
        out[op.imageKey] = original;
      } else {
        out[op.imageKey] = await PhotoTreatments.image(original, op.treatment);
        original.dispose();
      }
    }
    return out;
  }

  static Future<ui.Image> _decode(String path) async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(path);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      final w = descriptor.width, h = descriptor.height;
      final scale = math.min(1.0, _photoLongSide / math.max(w, h));
      final codec = await descriptor.instantiateCodec(
        targetWidth: w >= h ? (w * scale).round() : null,
        targetHeight: h > w ? (h * scale).round() : null,
      );
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor.dispose();
      buffer.dispose();
    }
  }
}
