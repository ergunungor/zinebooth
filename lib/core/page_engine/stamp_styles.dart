part of 'page_layout.dart';

/// Klasik dışındaki pul tiplerinin çizimi (karar 32). Yerleşim [StampGeometry.layoutFor]'dan
/// gelir; bu dosya yalnızca hangi alana ne çizildiğini söyler.
extension _StampStyles on PageLayoutEngine {
  List<DrawOp> _styledStamp(
    StampElement e,
    StampStyle style,
    PageContent content,
  ) {
    final r = e.box.rect;
    final inner = StampGeometry.layoutFor(style, r);
    final ops = switch (style) {
      StampStyle.classic => const <DrawOp>[],
      StampStyle.airmail => _airmail(e, r, inner, content),
      StampStyle.round => _round(e, r, inner, content),
      StampStyle.sticker => _sticker(e, r, inner, content),
      StampStyle.minimal => _minimal(e, r, inner, content),
      StampStyle.boarding => _boarding(e, r, inner, content),
      StampStyle.night => _night(e, r, inner, content),
      StampStyle.riso => _riso(e, r, inner, content),
    };
    final pm = content.postmarks[e.id];
    if (pm != null && StampGeometry.hasPostmark(style)) {
      ops.addAll(_postmark(inner.postmark, pm, content.languageCode));
    }
    return ops;
  }

  /// Kontur kutunun dışına taşmasın diye yarı kalınlığı kadar içeride.
  Rect2 _inset(Rect2 r, [double d = StampGeometry.outlineWidth / 2]) =>
      Rect2(r.left + d, r.top + d, r.right - d, r.bottom - d);

  PathOp _outline(PathData path, String fill, {bool stroke = true}) => PathOp(
    path: path,
    fill: PageLayoutEngine._color(fill),
    stroke: stroke ? PageLayoutEngine._color('line') : null,
    strokeWidth: StampGeometry.outlineWidth,
  );

  /// Tek satırlık pul yazısı; boşsa hiçbir şey. [baseline] verilmezse kutunun üstünden.
  List<DrawOp> _line(
    String? value,
    String styleName,
    Rect2 box,
    PageContent content, {
    double k = 1,
    String? color,
    TextAlign2 align = TextAlign2.left,
    double? baseline,
  }) {
    if (value == null || value.trim().isEmpty || box.width <= 0) {
      return const [];
    }
    final base = styles[styleName]!;
    final style = color == null ? base : base.withColor(color);
    final lines = text.layout(
      text: value,
      style: style,
      box: Rect2(
        box.left,
        box.top,
        box.right,
        math.max(box.bottom, box.top + 100),
      ),
      language: content.languageCode,
      align: align,
      maxLines: 1,
      sizePt: style.sizePt * k,
    );
    return [
      for (final op in lines)
        baseline == null ? op : PageLayoutEngine._withBaseline(op, baseline),
    ];
  }

  String _t(PageContent c, String key) => c.texts[key] ?? '';

  List<DrawOp> _airmail(
    StampElement e,
    Rect2 r,
    StampLayout inner,
    PageContent content,
  ) {
    final k = StampGeometry.scale(r);
    final outline = StampGeometry.perforatedOutline(_inset(r));
    final frame = math.max(3.0, r.width * 0.07);
    final stripe = (1.8 * k).clamp(1.4, 2.6);
    final band = inner.captionBand;
    final number = _t(content, e.numberKey);
    final caption = _t(content, e.captionKey);
    return [
      _outline(outline, 'card', stroke: false),
      GroupOp(
        clip: outline,
        children: [
          PathOp(
            path: StampGeometry.airmailStripes(r, stripe, 0),
            fill: PageLayoutEngine._color('postalRed'),
          ),
          PathOp(
            path: StampGeometry.airmailStripes(r, stripe, 2),
            fill: PageLayoutEngine._color('postalBlue'),
          ),
        ],
      ),
      RectOp(
        rect: Rect2(
          r.left + frame,
          r.top + frame,
          r.right - frame,
          r.bottom - frame,
        ),
        color: PageLayoutEngine._color(e.paper),
      ),
      PathOp(
        path: outline,
        stroke: PageLayoutEngine._color('line'),
        strokeWidth: StampGeometry.outlineWidth,
      ),
      ..._photo(e.id, inner.photo, content),
      ..._line(
        _t(content, StampElement.parAvionKey),
        EngineStyles.stampDisplay,
        band,
        content,
        k: k * 0.8,
        color: 'postalBlue',
        align: TextAlign2.center,
        baseline: band.top + band.height * 0.48,
      ),
      ..._line(
        [caption, number].where((s) => s.trim().isNotEmpty).join(' · '),
        EngineStyles.stampLabel,
        band,
        content,
        k: k,
        color: 'postalRed',
        align: TextAlign2.center,
        baseline: band.top + band.height * 0.82,
      ),
    ];
  }

  List<DrawOp> _round(
    StampElement e,
    Rect2 r,
    StampLayout inner,
    PageContent content,
  ) {
    final k = StampGeometry.scale(r);
    final circle = inner.frame!;
    final radius = circle.width / 2 - StampGeometry.outlineWidth / 2;
    final band = inner.captionBand;
    return [
      _outline(
        StampGeometry.perforatedCircle(
          circle.left + circle.width / 2,
          circle.top + circle.height / 2,
          radius,
        ),
        e.paper,
      ),
      ..._photo(e.id, inner.photo, content, oval: true),
      if (content.photos[e.id] != null)
        PathOp(
          path: PathData.oval(inner.photo),
          stroke: PageLayoutEngine._color('ink'),
          strokeWidth: StampGeometry.outlineWidth,
        ),
      ..._line(
        _t(content, e.captionKey),
        EngineStyles.stampCaption,
        band,
        content,
        k: k,
        align: TextAlign2.center,
        baseline: band.top + band.height * 0.5,
      ),
      ..._line(
        _t(content, e.numberKey),
        EngineStyles.stampNumber,
        band,
        content,
        k: k,
        align: TextAlign2.center,
        baseline: band.top + band.height * 0.85,
      ),
    ];
  }

  List<DrawOp> _sticker(
    StampElement e,
    Rect2 r,
    StampLayout inner,
    PageContent content,
  ) {
    final k = StampGeometry.scale(r);
    final band = inner.captionBand;
    final baseline = band.top + band.height * 0.66;
    final ops = <DrawOp>[
      _outline(StampGeometry.roundedRect(_inset(r), 4.5 * k), 'card'),
      GroupOp(
        clip: StampGeometry.roundedRect(inner.photo, 2.6 * k),
        children: _photo(e.id, inner.photo, content),
      ),
    ];

    // Numara: sağda dolu bir hap; yalnızca rakamlar.
    final digits = _t(content, e.numberKey).replaceAll(RegExp(r'\D'), '');
    var badgeLeft = band.right;
    if (digits.isNotEmpty) {
      final style = styles[EngineStyles.stampLabel]!.withColor('card');
      final glyph = text.glyphStyle(
        style,
        language: content.languageCode,
        sizePt: style.sizePt * k * 1.2,
      );
      final h = glyph.size * 2;
      final w = math.max(h, text.measure(digits, glyph) + glyph.size * 1.4);
      final pill = Rect2(
        band.right - w,
        baseline - glyph.size * 1.35,
        band.right,
        baseline - glyph.size * 1.35 + h,
      );
      badgeLeft = pill.left - 2 * k;
      ops
        ..add(
          PathOp(
            path: StampGeometry.roundedRect(pill, h / 2),
            fill: PageLayoutEngine._color('flare'),
          ),
        )
        ..add(
          text.line(
            digits,
            glyph,
            box: pill,
            align: TextAlign2.center,
            baseline: pill.top + h / 2 + glyph.size * 0.36,
            printable: true,
          ),
        );
    }
    ops.addAll(
      _line(
        _t(content, e.captionKey),
        EngineStyles.stampDisplay,
        Rect2(band.left, band.top, badgeLeft, band.bottom),
        content,
        k: k,
        baseline: baseline,
      ),
    );
    return ops;
  }

  List<DrawOp> _minimal(
    StampElement e,
    Rect2 r,
    StampLayout inner,
    PageContent content,
  ) {
    final k = StampGeometry.scale(r);
    final band = inner.captionBand;
    final day = _t(content, e.dayKey);
    final bigBaseline = band.bottom - 1.2 * k;
    final half = Rect2(
      band.left + band.width * 0.5,
      band.top,
      band.right,
      band.bottom,
    );
    return [
      PathOp(
        path: PathData.rect(_inset(r)),
        fill: PageLayoutEngine._color('card'),
        stroke: PageLayoutEngine._color('line'),
        strokeWidth: StampGeometry.outlineWidth,
      ),
      PathOp(
        path: PathData.rect(inner.frame!),
        stroke: PageLayoutEngine._color('ink'),
        strokeWidth: StampGeometry.outlineWidth,
      ),
      ..._photo(e.id, inner.photo, content),
      if (day.isNotEmpty)
        ..._line(
          day,
          EngineStyles.stampBig,
          band,
          content,
          k: k * 0.9,
          baseline: bigBaseline,
        )
      else
        ..._line(
          _t(content, e.captionKey),
          EngineStyles.stampCaption,
          band,
          content,
          k: k,
          baseline: bigBaseline,
        ),
      ..._line(
        _t(content, e.monthKey),
        EngineStyles.stampLabel,
        half,
        content,
        k: k * 1.2,
        color: 'ink',
        align: TextAlign2.right,
        baseline: band.top + band.height * 0.3,
      ),
      ..._line(
        _t(content, e.cityKey),
        EngineStyles.stampLabel,
        half,
        content,
        k: k * 1.2,
        color: 'ink',
        align: TextAlign2.right,
        baseline: band.top + band.height * 0.3 + 3 * k,
      ),
      ..._line(
        _t(content, e.numberKey),
        EngineStyles.stampLabel,
        half,
        content,
        k: k,
        align: TextAlign2.right,
        baseline: bigBaseline,
      ),
    ];
  }

  List<DrawOp> _boarding(
    StampElement e,
    Rect2 r,
    StampLayout inner,
    PageContent content,
  ) {
    final k = StampGeometry.scale(r);
    final notchY = inner.frame!.top;
    final notch = 2.6 * k;
    final band = inner.captionBand;
    final from = _t(content, e.fromKey);
    final city = _t(content, e.cityKey).trim().isNotEmpty
        ? _t(content, e.cityKey)
        : _t(content, e.captionKey);

    // Kesik çizgi: çentikten çentiğe.
    final dash = 1.2 * k;
    final dashes = PathBuilder();
    for (
      var x = r.left + notch + dash;
      x + dash < r.right - notch;
      x += 2 * dash
    ) {
      dashes
        ..moveTo(x, notchY)
        ..lineTo(x + dash, notchY);
    }

    final barcodeH = band.height * 0.3;
    final barcode = Rect2(
      band.left,
      band.bottom - barcodeH,
      band.right,
      band.bottom,
    );
    // Etiket ve değer, barkodun üstündeki alanın ortasında.
    final free = band.height - barcodeH;
    final valueBase = band.top + free * 0.5 + 2.6 * k;
    final labelBase = valueBase - 5.2 * k;
    final mid = band.left + band.width * 0.56;
    final left = Rect2(band.left, band.top, mid - 2 * k, band.bottom);
    final right = Rect2(mid, band.top, band.right, band.bottom);
    final hasFrom = from.trim().isNotEmpty;
    final toBox = hasFrom ? right : band;

    return [
      _outline(StampGeometry.ticketOutline(_inset(r), notchY, notch), e.paper),
      PathOp(
        path: dashes.build(),
        stroke: PageLayoutEngine._color('inkMuted'),
        strokeWidth: StampGeometry.outlineWidth,
      ),
      ..._photo(e.id, inner.photo, content),
      if (hasFrom) ...[
        ..._line(
          _t(content, StampElement.fromLabelKey),
          EngineStyles.stampLabel,
          left,
          content,
          k: k,
          baseline: labelBase,
        ),
        ..._line(
          from,
          EngineStyles.stampDisplay,
          left,
          content,
          k: k,
          baseline: valueBase,
        ),
        ..._line(
          '→',
          EngineStyles.stampLabel,
          Rect2(mid - 5 * k, band.top, mid - 1 * k, band.bottom),
          content,
          k: k * 1.6,
          color: 'postalRed',
          align: TextAlign2.center,
          baseline: valueBase - 0.6 * k,
        ),
      ],
      // Şehir yoksa yalnız kalan "Nereye" yazılmaz.
      if (city.trim().isNotEmpty)
        ..._line(
          _t(content, StampElement.toLabelKey),
          EngineStyles.stampLabel,
          toBox,
          content,
          k: k,
          baseline: labelBase,
        ),
      ..._line(
        city,
        EngineStyles.stampDisplay,
        toBox,
        content,
        k: k,
        baseline: valueBase,
      ),
      PathOp(
        path: StampGeometry.barcode(
          barcode,
          '${e.id}${_t(content, e.numberKey)}',
        ),
        fill: PageLayoutEngine._color('ink'),
      ),
    ];
  }

  List<DrawOp> _night(
    StampElement e,
    Rect2 r,
    StampLayout inner,
    PageContent content,
  ) {
    final k = StampGeometry.scale(r);
    final outline = StampGeometry.perforatedOutline(_inset(r));
    final band = inner.captionBand;
    final year = _t(content, e.yearKey);
    final ring = 1.4 * k;
    final p = inner.photo;
    final label = [
      _t(content, e.monthKey),
      _t(content, e.numberKey),
    ].where((s) => s.trim().isNotEmpty).join(' · ');
    return [
      _outline(outline, 'night', stroke: false),
      GroupOp(
        clip: outline,
        children: [
          GradientOp(
            rect: r,
            radial: true,
            x0: r.left + r.width * 0.25,
            y0: r.top + r.height * 0.2,
            radius: r.height * 0.9,
            colors: [
              PageLayoutEngine._color('flare'),
              PageLayoutEngine._color('deepBlue'),
              PageLayoutEngine._color('night'),
            ],
            stops: const [0, 0.35, 0.7],
          ),
        ],
      ),
      ..._photo(e.id, p, content, oval: true),
      PathOp(
        path: PathData.oval(
          Rect2(p.left - ring, p.top - ring, p.right + ring, p.bottom + ring),
        ),
        stroke: PageLayoutEngine._color('mist'),
        strokeWidth: StampGeometry.outlineWidth * 2,
      ),
      ..._line(
        year.isNotEmpty ? year : _t(content, e.captionKey),
        EngineStyles.stampDisplay,
        band,
        content,
        k: k * 1.5,
        color: 'card',
        align: TextAlign2.center,
        baseline: band.top + band.height * 0.5,
      ),
      ..._line(
        label,
        EngineStyles.stampLabel,
        band,
        content,
        k: k,
        color: 'fog',
        align: TextAlign2.center,
        baseline: band.top + band.height * 0.85,
      ),
    ];
  }

  List<DrawOp> _riso(
    StampElement e,
    Rect2 r,
    StampLayout inner,
    PageContent content,
  ) {
    final k = StampGeometry.scale(r);
    final band = inner.captionBand;
    final caption = _t(content, e.captionKey);
    final city = _t(content, e.cityKey);
    final title = caption.trim().isNotEmpty ? caption : city;
    final sub = [
      if (caption.trim().isNotEmpty) city,
      _t(content, e.monthKey),
    ].where((s) => s.trim().isNotEmpty).join(' · ');
    return [
      _outline(StampGeometry.cutCorners(r, 5 * k), 'risoYellow', stroke: false),
      GroupOp(
        clip: StampGeometry.cutCorners(inner.photo, 3.5 * k),
        children: _photo(e.id, inner.photo, content),
      ),
      ..._line(
        title,
        EngineStyles.stampDisplay,
        band,
        content,
        k: k * 1.2,
        color: 'risoBlue',
        baseline: band.top + band.height * 0.5,
      ),
      ..._line(
        sub,
        EngineStyles.stampLabel,
        band,
        content,
        k: k,
        color: 'risoBlue',
        baseline: band.top + band.height * 0.82,
      ),
    ];
  }
}
