import 'dart:math' as math;

import '../design_system/tokens/app_palette.dart';
import '../domain/geometry.dart';
import '../domain/issue/issue.dart';
import '../domain/template/page_style.dart';
import '../domain/template/template.dart';
import 'draw_list.dart';
import 'page_content.dart';
import 'postmark_layout.dart';
import 'stamp_geometry.dart';
import 'text_layout.dart';

part 'booth_styles.dart';
part 'stamp_styles.dart';

/// Şablon + içerik → çizim listesi. Ekranın ve PDF'in ortak çekirdeği (karar 2).
class PageLayoutEngine {
  const PageLayoutEngine({
    required this.styles,
    this.text = const TextLayoutEngine(),
  });

  final PageStyleSheet styles;
  final TextLayoutEngine text;

  /// Damga yazısının inebileceği en küçük boyut (karar 2A).
  static const double postmarkMinPt = 4.5;

  /// Pul başlığı ile numara arasındaki boşluk.
  static const double _captionGap = 2;

  DrawList layout(Template template, PageContent content) {
    final ops = <DrawOp>[];
    for (final e in template.elements) {
      if (e.when case final c?
          when !c.matches(content.toggles, content.texts)) {
        continue;
      }
      final items = switch (e) {
        PhotoSlotElement() => _photo(
          e.id,
          e.box.rect,
          content,
          oval: e.shape == PhotoShape.circle,
        ),
        TextFieldElement() => _textField(e, content),
        StampElement() => _stamp(e, content),
        BoothElement() => _booth(e, content),
        PostmarkElement() => switch (content.postmarks[e.id]) {
          final pm? => _postmark(e.box.rect, pm, content.languageCode),
          null => const <DrawOp>[],
        },
        RuleElement() => _rule(e),
        StripesElement() => _stripes(e),
        BoxElement() => _box(e),
        GradientElement() => [_gradient(e)],
        LinesElement() => _lines(e),
        ContentsElement() => _contents(e, content),
      };
      if (items.isEmpty) continue;
      if (e.box.rotation == 0) {
        ops.addAll(items);
      } else {
        ops.add(
          GroupOp(
            centerX: e.box.centerX,
            centerY: e.box.centerY,
            rotation: e.box.rotation,
            children: items,
          ),
        );
      }
    }
    return DrawList(
      format: template.format,
      background: _color(template.background),
      ops: ops,
    );
  }

  /// Fotoğrafın yuvayı tamamen kaplayacak şekilde çizileceği alan ("cover" × zoom). Merkez,
  /// yuvada boşluk kalmayacak şekilde sınırlanır.
  static Rect2 coverRect(Rect2 slot, int widthPx, int heightPx, Crop crop) {
    final scale =
        math.max(slot.width / widthPx, slot.height / heightPx) * crop.zoom;
    final w = widthPx * scale;
    final h = heightPx * scale;
    final cx = slot.left + slot.width / 2;
    final cy = slot.top + slot.height / 2;
    // Görsel yuvayı tam kapladığında (w == genişlik) yuvarlama sınırları ters çevirebilir.
    final left = (cx - crop.centerX * w)
        .clamp(math.min(slot.right - w, slot.left), slot.left)
        .toDouble();
    final top = (cy - crop.centerY * h)
        .clamp(math.min(slot.bottom - h, slot.top), slot.top)
        .toDouble();
    return Rect2(left, top, left + w, top + h);
  }

  List<DrawOp> _photo(
    String id,
    Rect2 slot,
    PageContent content, {
    bool oval = false,
  }) {
    final photo = content.photos[id];
    if (photo == null) {
      // Boş yuva yalnızca editörde görünür.
      return [
        if (oval)
          PathOp(
            path: PathData.oval(slot),
            fill: _color('line'),
            printable: false,
          )
        else
          RectOp(rect: slot, color: _color('line'), printable: false),
      ];
    }
    return [
      ImageOp(
        photoId: photo.asset.id,
        clip: slot,
        dest: coverRect(
          slot,
          photo.asset.widthPx,
          photo.asset.heightPx,
          photo.fill.crop,
        ),
        oval: oval,
      ),
    ];
  }

  List<DrawOp> _textField(TextFieldElement e, PageContent content) {
    final base = styles[e.style]!;
    final style = switch (content.textColors[e.id]) {
      final c? => base.withColor(c),
      null => base,
    };
    final value = content.texts[e.id] ?? '';
    final placeholder = content.placeholders[e.id];
    final printable = value.trim().isNotEmpty;
    if (!printable && placeholder == null) return const [];
    if (e.isFlow) {
      return text.layoutFlow(
        text: printable ? value : placeholder!,
        style: style,
        box: e.box.rect,
        language: content.languageCode,
        columns: e.columns,
        columnGap: e.columnGap,
        dropCapLines: e.dropCapLines,
        align: e.align,
        maxLines: e.maxLines,
        printable: printable,
      );
    }
    return text.layout(
      text: printable ? value : placeholder!,
      style: style,
      box: e.box.rect,
      language: content.languageCode,
      align: e.align,
      maxLines: e.maxLines,
      printable: printable,
    );
  }

  List<DrawOp> _stamp(StampElement e, PageContent content) {
    // Tabakada fotoğrafsız pul basılmaz; editörde yalnızca yeri görünür.
    if (e.cut && content.photos[e.id] == null) {
      return [
        RectOp(rect: e.box.rect, color: _color('line'), printable: false),
      ];
    }
    final ops = _stampBody(e, content);
    if (!e.cut) return ops;
    return [..._cutLine(e.box.rect), ...ops];
  }

  /// Makasla kesmek için pulun [StampGeometry.cutGap] dışında kesik çizgi.
  List<DrawOp> _cutLine(Rect2 r) {
    const gap = StampGeometry.cutGap, dash = StampGeometry.cutDash;
    final o = Rect2(r.left - gap, r.top - gap, r.right + gap, r.bottom + gap);
    final b = PathBuilder();
    void edge(double ax, double ay, double bx, double by) {
      final length = math.sqrt(math.pow(bx - ax, 2) + math.pow(by - ay, 2));
      final n = (length / (2 * dash)).floor();
      final dx = (bx - ax) / length, dy = (by - ay) / length;
      // Kesikler kenarın ortasına göre dizilir; köşeler boş kalmasın diye uçtan başlar.
      final step = n > 0 ? length / n : length;
      for (var i = 0; i <= n; i++) {
        final t = i * step;
        final a = math.max(0.0, t - dash / 2),
            z = math.min(length, t + dash / 2);
        b
          ..moveTo(ax + dx * a, ay + dy * a)
          ..lineTo(ax + dx * z, ay + dy * z);
      }
    }

    edge(o.left, o.top, o.right, o.top);
    edge(o.right, o.top, o.right, o.bottom);
    edge(o.right, o.bottom, o.left, o.bottom);
    edge(o.left, o.bottom, o.left, o.top);
    return [
      PathOp(
        path: b.build(),
        stroke: _color('inkMuted'),
        strokeWidth: StampGeometry.outlineWidth,
      ),
    ];
  }

  List<DrawOp> _stampBody(StampElement e, PageContent content) {
    final style = content.stampStyles[e.id] ?? e.style;
    if (style != StampStyle.classic) return _styledStamp(e, style, content);
    final rect = e.box.rect;
    final inner = StampGeometry.layout(rect);
    final lang = content.languageCode;
    final ops = <DrawOp>[
      // Dikey dilimde yalnızca tırtıklı kenar çizilir (karar 9).
      PathOp(
        // Kontur kutunun dışına taşmasın diye yarı kalınlığı kadar içeriden.
        path: StampGeometry.perforatedOutline(
          Rect2(
            rect.left + StampGeometry.outlineWidth / 2,
            rect.top + StampGeometry.outlineWidth / 2,
            rect.right - StampGeometry.outlineWidth / 2,
            rect.bottom - StampGeometry.outlineWidth / 2,
          ),
        ),
        fill: _color(e.paper),
        stroke: _color('line'),
        strokeWidth: StampGeometry.outlineWidth,
      ),
      ..._photo(e.id, inner.photo, content),
    ];

    // Alt bant: başlık solda, numara sağda, aynı taban çizgisinde.
    final band = inner.captionBand;
    final captionStyle = styles[EngineStyles.stampCaption]!;
    final numberStyle = styles[EngineStyles.stampNumber]!;
    final baseline = band.top + band.height / 2 + captionStyle.sizeUnits * 0.35;

    final number = text.prepare(
      content.texts[e.numberKey] ?? '',
      numberStyle,
      lang,
    );
    var numberWidth = 0.0;
    if (number.trim().isNotEmpty) {
      final op = text.line(
        number,
        text.glyphStyle(numberStyle, language: lang),
        box: band,
        align: TextAlign2.right,
        baseline: baseline,
        printable: true,
      );
      numberWidth = op.width + _captionGap;
      ops.add(op);
    }

    final caption = content.texts[e.captionKey] ?? '';
    final captionBox = Rect2(
      band.left,
      band.top,
      band.right - numberWidth,
      band.bottom,
    );
    if (caption.trim().isNotEmpty && captionBox.width > 0) {
      for (final op in text.layout(
        text: caption,
        style: captionStyle,
        box: captionBox,
        language: lang,
        maxLines: 1,
      )) {
        ops.add(_withBaseline(op, baseline));
      }
    }

    final pm = content.postmarks[e.id];
    if (pm != null) ops.addAll(_postmark(inner.postmark, pm, lang));
    return ops;
  }

  List<DrawOp> _postmark(Rect2 box, PostmarkText pm, String lang) {
    final shape = PostmarkGeometry.shape(box);
    final ink = _color('ink');
    final ops = <DrawOp>[
      PathOp(
        path: shape.outerRing,
        stroke: ink,
        strokeWidth: PostmarkGeometry.outerStroke,
      ),
      PathOp(
        path: shape.innerRing,
        stroke: ink,
        strokeWidth: PostmarkGeometry.innerStroke,
      ),
      PathOp(
        path: shape.waves,
        stroke: ink,
        strokeWidth: PostmarkGeometry.waveStroke,
      ),
    ];

    final style = styles[EngineStyles.postmark]!;
    final size = style.sizeUnits;
    final lines = [
      for (final t in [pm.city, pm.date])
        if (t != null && t.trim().isNotEmpty) text.prepare(t, style, lang),
    ];
    final baselines = lines.length == 2
        ? [shape.centerY - size * 0.15, shape.centerY + size * 1.05]
        : [shape.centerY + size * 0.35];

    for (var i = 0; i < lines.length; i++) {
      final fitted = fitToWidth(
        lines[i],
        maxWidth: PostmarkGeometry.chordWidth(shape, baselines[i], size),
        startPt: style.sizePt,
        minPt: math.min(postmarkMinPt, style.sizePt),
        measure: (t, pt) =>
            text.measure(t, text.glyphStyle(style, language: lang, sizePt: pt)),
      );
      ops.add(
        text.line(
          fitted.text,
          text.glyphStyle(style, language: lang, sizePt: fitted.sizePt),
          box: Rect2(shape.centerX, 0, shape.centerX, 0),
          align: TextAlign2.center,
          baseline: baselines[i],
          printable: true,
        ),
      );
    }
    return ops;
  }

  /// İçindekiler: numara sütunu, başlık, altında alt satır ve ince çizgi.
  List<DrawOp> _contents(ContentsElement e, PageContent content) {
    final b = e.box;
    final number = styles[e.numberStyle]!;
    final title = styles[e.titleStyle]!;
    final subtitle = switch (e.subtitleStyle) {
      final s? => styles[s],
      null => null,
    };
    final entries = content.contents.take(e.maxRows).toList();
    if (entries.isEmpty) {
      final hint = content.contentsPlaceholders[e.id];
      if (hint == null) return const [];
      return text.layout(
        text: hint,
        style: subtitle ?? title,
        box: b.rect,
        language: content.languageCode,
        printable: false,
      );
    }
    final ops = <DrawOp>[];
    final textLeft = b.x + e.numberWidth;
    final titleH = title.sizeUnits * title.lineHeight;
    for (final (i, entry) in entries.indexed) {
      final top = b.y + i * e.rowHeight;
      final bottom = top + e.rowHeight;
      ops
        ..addAll(
          text.layout(
            text: entry.pageNumber.toString().padLeft(2, '0'),
            style: number,
            box: Rect2(b.x, top, textLeft, bottom),
            language: content.languageCode,
            maxLines: 1,
          ),
        )
        ..addAll(
          text.layout(
            text: entry.title,
            style: title,
            box: Rect2(textLeft, top, b.x + b.w, top + titleH),
            language: content.languageCode,
            maxLines: 1,
          ),
        );
      if (subtitle != null && entry.subtitle != null) {
        final subTop = top + titleH;
        final subH = subtitle.sizeUnits * subtitle.lineHeight;
        if (subTop + subH <= bottom + 1e-6) {
          ops.addAll(
            text.layout(
              text: entry.subtitle!,
              style: subtitle,
              box: Rect2(textLeft, subTop, b.x + b.w, subTop + subH),
              language: content.languageCode,
              maxLines: 1,
            ),
          );
        }
      }
      if (e.ruleColor case final c? when i < entries.length - 1) {
        ops.addAll(
          _rule(
            RuleElement(
              id: e.id,
              box: Box(x: b.x, y: bottom - e.rowHeight * 0.12, w: b.w, h: 0),
              color: c,
            ),
          ),
        );
      }
    }
    return ops;
  }

  List<DrawOp> _rule(RuleElement e) {
    final b = e.box;
    final weight = e.weightPt * PageTextStyle.mmPerPt;
    final color = _color(e.color);
    final horizontal = b.h == 0;
    final length = horizontal ? b.w : b.h;
    final path = PathBuilder();
    switch (e.style) {
      case RuleStyle.solid:
        path
          ..moveTo(b.x, b.y)
          ..lineTo(horizontal ? b.x + b.w : b.x, horizontal ? b.y : b.y + b.h);
        return [PathOp(path: path.build(), stroke: color, strokeWidth: weight)];
      case RuleStyle.dotted:
        final gap = weight * 3;
        final count = math.max(1, (length / gap).floor());
        for (var i = 0; i <= count; i++) {
          final t = length * i / count;
          path.circle(
            horizontal ? b.x + t : b.x,
            horizontal ? b.y : b.y + t,
            weight / 2,
          );
        }
        return [PathOp(path: path.build(), fill: color)];
    }
  }

  /// Çapraz şeritler: her şerit kutuya kırpılmış bir çokgen (PDF'te kırpma gerekmez).
  List<DrawOp> _stripes(StripesElement e) {
    final rect = e.box.rect;
    final a = e.angle * math.pi / 180;
    final dx = math.cos(a), dy = math.sin(a);
    // Şeritlere dik yön.
    final nx = -dy, ny = dx;
    final corners = [
      (rect.left, rect.top),
      (rect.right, rect.top),
      (rect.right, rect.bottom),
      (rect.left, rect.bottom),
    ];
    final projections = [for (final (x, y) in corners) x * nx + y * ny];
    final lo = projections.reduce(math.min);
    final hi = projections.reduce(math.max);
    final reach = rect.width + rect.height;
    final cx = (rect.left + rect.right) / 2;
    final cy = (rect.top + rect.bottom) / 2;
    final along = cx * dx + cy * dy;
    final w = e.stripeMm;
    final ops = <DrawOp>[];
    for (var k = (lo / w).floor(); k * w < hi; k++) {
      final colorName = e.colors[k % e.colors.length];
      (double, double) point(double n, double d) =>
          (nx * n + dx * d, ny * n + dy * d);
      final band = [
        point(k * w, along - reach),
        point(k * w, along + reach),
        point((k + 1) * w, along + reach),
        point((k + 1) * w, along - reach),
      ];
      final clipped = clipToRect(band, rect);
      if (clipped.length < 3) continue;
      final path = PathBuilder()..moveTo(clipped.first.$1, clipped.first.$2);
      for (final (x, y) in clipped.skip(1)) {
        path.lineTo(x, y);
      }
      path.close();
      ops.add(PathOp(path: path.build(), fill: _color(colorName)));
    }
    return ops;
  }

  /// Dışbükey çokgeni dikdörtgene kırpar (Sutherland–Hodgman).
  static List<(double, double)> clipToRect(
    List<(double, double)> polygon,
    Rect2 rect,
  ) {
    var out = polygon;
    final edges =
        <
          (
            bool Function(double, double),
            (double, double) Function((double, double), (double, double)),
          )
        >[
          ((x, y) => x >= rect.left, (p, q) => _atX(p, q, rect.left)),
          ((x, y) => x <= rect.right, (p, q) => _atX(p, q, rect.right)),
          ((x, y) => y >= rect.top, (p, q) => _atY(p, q, rect.top)),
          ((x, y) => y <= rect.bottom, (p, q) => _atY(p, q, rect.bottom)),
        ];
    for (final (inside, cross) in edges) {
      if (out.isEmpty) break;
      final input = out;
      out = [];
      for (var i = 0; i < input.length; i++) {
        final p = input[i];
        final q = input[(i + 1) % input.length];
        final pIn = inside(p.$1, p.$2);
        final qIn = inside(q.$1, q.$2);
        if (pIn) out.add(p);
        if (pIn != qIn) out.add(cross(p, q));
      }
    }
    return out;
  }

  static (double, double) _atX(
    (double, double) p,
    (double, double) q,
    double x,
  ) {
    final t = (x - p.$1) / (q.$1 - p.$1);
    return (x, p.$2 + (q.$2 - p.$2) * t);
  }

  static (double, double) _atY(
    (double, double) p,
    (double, double) q,
    double y,
  ) {
    final t = (y - p.$2) / (q.$2 - p.$2);
    return (p.$1 + (q.$1 - p.$1) * t, y);
  }

  /// Kesik çizginin parça ve boşluk uzunluğu (mm).
  static const double _dash = 1.6;
  static const double _dashGap = 1.1;

  /// Kutu: dolgu, çerçeve (düz ya da kesik) ve isteğe bağlı bilet çentikleri.
  List<DrawOp> _box(BoxElement e) {
    final weight = e.strokePt * PageTextStyle.mmPerPt;
    final r = e.box.rect;
    final ops = <DrawOp>[];
    if (e.fill case final fill?) {
      ops.add(PathOp(path: _boxPath(r, e), fill: _color(fill)));
    }
    if (e.stroke case final stroke?) {
      // Çerçeve kutunun dışına taşmasın diye yarı kalınlık içeriden.
      final inset = Rect2(
        r.left + weight / 2,
        r.top + weight / 2,
        r.right - weight / 2,
        r.bottom - weight / 2,
      );
      final path = e.dashed ? _dashedRect(inset) : _boxPath(inset, e);
      ops.add(PathOp(path: path, stroke: _color(stroke), strokeWidth: weight));
    }
    return ops;
  }

  /// Renk geçişi: durakların rengi saydamlığıyla birlikte ARGB'ye çevrilir.
  static GradientOp _gradient(GradientElement e) {
    final r = e.box.rect;
    final colors = [
      for (final s in e.stops)
        AppPalette.byName[s.color]!.withValues(alpha: s.opacity).toARGB32(),
    ];
    final stops = [for (final s in e.stops) s.at];
    final cx = (r.left + r.right) / 2;
    final cy = (r.top + r.bottom) / 2;
    if (e.shape == GradientShape.radial) {
      return GradientOp(
        rect: r,
        radial: true,
        x0: e.centerX ?? cx,
        y0: e.centerY ?? cy,
        radius: e.radius ?? math.min(r.width, r.height) / 2,
        colors: colors,
        stops: stops,
      );
    }
    final (x0, y0, x1, y1) = switch (e.from) {
      GradientEdge.top => (cx, r.top, cx, r.bottom),
      GradientEdge.bottom => (cx, r.bottom, cx, r.top),
      GradientEdge.left => (r.left, cy, r.right, cy),
      GradientEdge.right => (r.right, cy, r.left, cy),
    };
    return GradientOp(
      rect: r,
      radial: false,
      x0: x0,
      y0: y0,
      x1: x1,
      y1: y1,
      colors: colors,
      stops: stops,
    );
  }

  static PathData _boxPath(Rect2 r, BoxElement e) {
    final path = PathBuilder()..moveTo(r.left, r.top);
    final notch = e.notchAt;
    final nr = e.notchRadius;
    if (notch == null) {
      path
        ..lineTo(r.right, r.top)
        ..lineTo(r.right, r.bottom)
        ..lineTo(r.left, r.bottom);
    } else {
      // Kutunun dış ölçüsüne göre konum: içeri alınmış çerçevede de aynı yerde kalır.
      final x = e.box.rect.left + notch;
      path
        ..lineTo(x - nr, r.top)
        ..arc(x, r.top, nr, math.pi, -math.pi)
        ..lineTo(r.right, r.top)
        ..lineTo(r.right, r.bottom)
        ..lineTo(x + nr, r.bottom)
        ..arc(x, r.bottom, nr, 0, -math.pi)
        ..lineTo(r.left, r.bottom);
    }
    path.close();
    return path.build();
  }

  static PathData _dashedRect(Rect2 r) {
    final path = PathBuilder();
    void edge(double x0, double y0, double x1, double y1) {
      final length = math.sqrt(math.pow(x1 - x0, 2) + math.pow(y1 - y0, 2));
      final step = _dash + _dashGap;
      final count = math.max(1, ((length + _dashGap) / step).round());
      // Parçalar kenara tam yayılır; köşeler dolu başlar ve biter.
      final gap = count == 1 ? 0.0 : (length - count * _dash) / (count - 1);
      for (var i = 0; i < count; i++) {
        final t0 = i * (_dash + gap) / length;
        final t1 = math.min(1.0, (i * (_dash + gap) + _dash) / length);
        path
          ..moveTo(x0 + (x1 - x0) * t0, y0 + (y1 - y0) * t0)
          ..lineTo(x0 + (x1 - x0) * t1, y0 + (y1 - y0) * t1);
      }
    }

    edge(r.left, r.top, r.right, r.top);
    edge(r.right, r.top, r.right, r.bottom);
    edge(r.right, r.bottom, r.left, r.bottom);
    edge(r.left, r.bottom, r.left, r.top);
    return path.build();
  }

  /// Yazı satırları: ilk çizgi tepeden bir aralık aşağıda, kutunun altına kadar.
  List<DrawOp> _lines(LinesElement e) {
    final r = e.box.rect;
    final path = PathBuilder();
    for (var y = r.top + e.spacingMm; y <= r.bottom + 1e-6; y += e.spacingMm) {
      path
        ..moveTo(r.left, y)
        ..lineTo(r.right, y);
    }
    return [
      PathOp(
        path: path.build(),
        stroke: _color(e.color),
        strokeWidth: e.weightPt * PageTextStyle.mmPerPt,
      ),
    ];
  }

  static TextLineOp _withBaseline(TextLineOp op, double baseline) => TextLineOp(
    text: op.text,
    style: op.style,
    x: op.x,
    baseline: baseline,
    width: op.width,
    glyphs: op.glyphs,
    printable: op.printable,
  );

  static int _color(String name) => AppPalette.byName[name]!.toARGB32();
}
