part of 'page_layout.dart';

/// Photobooth şeridinin çizimi (karar 34). Ölçüler 33 mm genişlikteki şeride göre
/// milimetre cinsinden; başka genişlikte [_BoothFrame.s] ile ölçeklenir.
extension _BoothStyles on PageLayoutEngine {
  List<DrawOp> _booth(BoothElement e, PageContent content) {
    final r = e.box.rect;
    final empty = e.frameKeys.every((k) => content.photos[k] == null);
    // Tabakada fotoğrafsız şerit basılmaz; editörde yalnızca yeri görünür.
    if (e.cut && empty) {
      return [
        RectOp(
          rect: r,
          color: PageLayoutEngine._color('line'),
          printable: false,
        ),
      ];
    }
    final style = content.boothStyles[e.id] ?? e.style;
    final f = _BoothFrame(e, r, content);
    final ops = switch (style) {
      BoothStyle.classic => _boothClassic(f),
      BoothStyle.booth => _boothCabin(f),
      BoothStyle.film => _boothFilm(f),
      BoothStyle.ticket => _boothTicket(f),
      BoothStyle.pop => _boothPop(f),
      BoothStyle.night => _boothNight(f),
      BoothStyle.instant => _boothInstant(f),
      BoothStyle.riso => _boothRiso(f),
      BoothStyle.newspaper => _boothNewspaper(f),
      BoothStyle.airmail => _boothAirmail(f),
      BoothStyle.sparkle => _boothSparkle(f),
    };
    return [if (e.cut) ..._cutLine(r), ...ops];
  }

  /// Bir kare: fotoğraf (varsa işlenmiş), [radius] verilirse yuvarlak köşeli.
  List<DrawOp> _boothPhoto(
    _BoothFrame f,
    int i,
    Rect2 slot, {
    PhotoTreatment treatment = PhotoTreatment.none,
    double radius = 0,
  }) {
    final ops = [
      for (final op in _photo(f.e.frameKey(i), slot, f.content))
        if (op is ImageOp)
          ImageOp(
            photoId: op.photoId,
            clip: op.clip,
            dest: op.dest,
            treatment: treatment,
          )
        else
          op,
    ];
    if (radius <= 0) return ops;
    return [
      GroupOp(clip: StampGeometry.roundedRect(slot, radius), children: ops),
    ];
  }

  RectOp _fill(Rect2 r, String color) =>
      RectOp(rect: r, color: PageLayoutEngine._color(color));

  /// Yazı: boşsa hiçbir şey; [baseline] milimetre.
  List<DrawOp> _boothText(
    _BoothFrame f,
    String value,
    String style,
    double baseline, {
    double size = 1,
    String? color,
    TextAlign2 align = TextAlign2.center,
    Rect2? box,
  }) => _line(
    value,
    style,
    box ?? f.textBox,
    f.content,
    k: size * f.s,
    color: color,
    align: align,
    baseline: baseline,
  );

  /// Kesik yatay çizgi (bilet koçanı).
  PathOp _dashH(double x0, double x1, double y, double dash, String color) {
    final b = PathBuilder();
    for (var x = x0; x < x1; x += dash * 2) {
      b
        ..moveTo(x, y)
        ..lineTo(math.min(x + dash, x1), y);
    }
    return PathOp(
      path: b.build(),
      stroke: PageLayoutEngine._color(color),
      strokeWidth: StampGeometry.outlineWidth,
    );
  }

  List<DrawOp> _boothClassic(_BoothFrame f) => [
    _fill(f.r, 'card'),
    for (var i = 1; i <= f.n; i++) ..._boothPhoto(f, i, f.frame(i)),
    ..._boothText(
      f,
      f.caption,
      EngineStyles.stampCaption,
      f.footer(0.5),
      size: 1.1,
    ),
    ..._boothText(
      f,
      f.date(' · ', pad: true, fullYear: true),
      EngineStyles.stampLabel,
      f.footer(0.85),
    ),
  ];

  List<DrawOp> _boothCabin(_BoothFrame f) => [
    _fill(f.r, 'boothBlack'),
    for (var i = 1; i <= f.n; i++)
      ..._boothPhoto(
        f,
        i,
        f.frame(i),
        treatment: PhotoTreatment.mono,
        radius: 1 * f.s,
      ),
    ..._boothText(
      f,
      f.caption.isNotEmpty ? f.caption : f.city,
      EngineStyles.stampDisplay,
      f.footer(0.6),
      size: 0.6,
      color: 'card',
      align: TextAlign2.left,
    ),
    ..._boothText(
      f,
      f.date('.', pad: true),
      EngineStyles.stampLabel,
      f.footer(0.6),
      color: 'fog',
      align: TextAlign2.right,
    ),
  ];

  List<DrawOp> _boothFilm(_BoothFrame f) {
    final r = f.r, s = f.s;
    final holes = PathBuilder();
    final holeW = 1.8 * s, holeH = 2.4 * s, pitch = 4.6 * s;
    for (var y = r.top + 1.5 * s; y + holeH < r.bottom - 1 * s; y += pitch) {
      for (final x in [r.left + 1.2 * s, r.right - 1.2 * s - holeW]) {
        holes
          ..moveTo(x, y)
          ..lineTo(x + holeW, y)
          ..lineTo(x + holeW, y + holeH)
          ..lineTo(x, y + holeH)
          ..close();
      }
    }
    final inset = 5 * s, gap = 3.6 * s;
    final side = r.width - 2 * inset;
    Rect2 frame(int i) {
      final top = r.top + 4.5 * s + (i - 1) * (side + gap);
      return Rect2(r.left + inset, top, r.right - inset, top + side);
    }

    final numberBox = Rect2(r.left + inset, r.top, r.right - inset, r.bottom);
    final year = f.year.length >= 2
        ? '’${f.year.substring(f.year.length - 2)}'
        : '';
    final stamp = [year, f.monthNumber, f.day].where((v) => v.isNotEmpty);
    return [
      _fill(r, 'filmBase'),
      PathOp(path: holes.build(), fill: PageLayoutEngine._color('paper')),
      for (var i = 1; i <= f.n; i++) ...[
        ..._boothPhoto(f, i, frame(i)),
        ..._boothText(
          f,
          '${11 + i} · ${11 + i}A',
          EngineStyles.stampLabel,
          frame(i).bottom + 2.4 * s,
          size: 0.75,
          color: 'filmOrange',
          align: TextAlign2.left,
          box: numberBox,
        ),
        ..._boothText(
          f,
          'ZB 400',
          EngineStyles.stampLabel,
          frame(i).bottom + 2.4 * s,
          size: 0.75,
          color: 'filmOrange',
          align: TextAlign2.right,
          box: numberBox,
        ),
      ],
      ..._boothText(
        f,
        stamp.join('  '),
        EngineStyles.stampLabel,
        r.bottom - 5 * s,
        size: 1.5,
        color: 'filmOrange',
      ),
    ];
  }

  List<DrawOp> _boothTicket(_BoothFrame f) {
    final r = f.r, s = f.s;
    final stub = f.footerTop + 1 * s;
    final outline = StampGeometry.ticketOutline(r, stub, 1.6 * s);
    return [
      PathOp(path: outline, fill: PageLayoutEngine._color('ticketCream')),
      for (var i = 1; i <= f.n; i++) ..._boothPhoto(f, i, f.frame(i)),
      _dashH(r.left + 2.4 * s, r.right - 2.4 * s, stub, 0.8 * s, 'inkMuted'),
      ..._boothText(
        f,
        f.content.texts[f.e.ticketKey] ?? '',
        EngineStyles.stampLabel,
        stub + 3.4 * s,
        size: 0.8,
        align: TextAlign2.left,
      ),
      ..._boothText(
        f,
        f.number,
        EngineStyles.stampDisplay,
        stub + 7.8 * s,
        size: 0.6,
        color: 'ember',
        align: TextAlign2.left,
      ),
      ..._boothText(
        f,
        f.dateShort,
        EngineStyles.stampLabel,
        stub + 7.8 * s,
        size: 0.9,
        color: 'ink',
        align: TextAlign2.right,
      ),
    ];
  }

  List<DrawOp> _boothPop(_BoothFrame f) {
    final s = f.s;
    return [
      PathOp(
        path: StampGeometry.roundedRect(f.r, 2.5 * s),
        fill: PageLayoutEngine._color('popRed'),
      ),
      for (var i = 1; i <= f.n; i++) ...[
        PathOp(
          path: StampGeometry.roundedRect(f.frame(i), 1.5 * s),
          fill: PageLayoutEngine._color('card'),
        ),
        ..._boothPhoto(f, i, _inset(f.frame(i), 1 * s), radius: 1 * s),
      ],
      ..._boothText(
        f,
        f.caption.isNotEmpty ? f.caption : f.dayMonth,
        EngineStyles.handNote,
        f.footer(0.62),
        size: 1.05,
        color: 'card',
      ),
    ];
  }

  List<DrawOp> _boothNight(_BoothFrame f) {
    final r = f.r;
    return [
      GradientOp(
        rect: r,
        radial: true,
        x0: r.left + r.width * 0.2,
        y0: r.top + r.height * 0.08,
        radius: r.height * 1.1,
        colors: [
          PageLayoutEngine._color('flare'),
          PageLayoutEngine._color('deepBlue'),
          PageLayoutEngine._color('night'),
        ],
        stops: const [0, 0.3, 0.65],
      ),
      for (var i = 1; i <= f.n; i++) ...[
        ..._boothPhoto(f, i, f.frame(i)),
        PathOp(
          path: PathData.rect(f.frame(i)),
          stroke: PageLayoutEngine._color('mist'),
          strokeWidth: StampGeometry.outlineWidth,
        ),
      ],
      ..._boothText(
        f,
        f.year.isNotEmpty ? f.year : f.caption,
        EngineStyles.stampDisplay,
        f.footer(0.58),
        size: 1.3,
        color: 'card',
      ),
      ..._boothText(
        f,
        [f.month, f.city].where((v) => v.isNotEmpty).join(' · '),
        EngineStyles.stampLabel,
        f.footer(0.88),
        size: 0.85,
        color: 'fog',
      ),
    ];
  }

  List<DrawOp> _boothInstant(_BoothFrame f) {
    final r = f.r, s = f.s;
    final w = r.width - 7 * s, lip = 2.6 * s, gap = 1.2 * s;
    final h = w + lip;
    final ops = <DrawOp>[_fill(r, 'instantGray')];
    for (var i = 1; i <= f.n; i++) {
      final top = r.top + 2.2 * s + (i - 1) * (h + gap);
      final card = Rect2(r.left + 3.5 * s, top, r.right - 3.5 * s, top + h);
      final photo = Rect2(
        card.left + 1.3 * s,
        card.top + 1.3 * s,
        card.right - 1.3 * s,
        card.top + 1.3 * s + (w - 2.6 * s),
      );
      ops.add(
        GroupOp(
          centerX: (card.left + card.right) / 2,
          centerY: (card.top + card.bottom) / 2,
          rotation: i.isOdd ? -1.2 : 1.2,
          children: [
            RectOp(rect: card, color: PageLayoutEngine._color('white')),
            ..._boothPhoto(f, i, photo),
            if (i == f.n)
              ..._boothText(
                f,
                f.caption,
                EngineStyles.handNote,
                card.bottom - 1.2 * s,
                size: 0.45,
                box: card,
              ),
          ],
        ),
      );
    }
    ops.addAll(
      _boothText(
        f,
        f.dateLong,
        EngineStyles.stampLabel,
        r.bottom - 2.6 * s,
        size: 0.8,
      ),
    );
    return ops;
  }

  List<DrawOp> _boothRiso(_BoothFrame f) => [
    _fill(f.r, 'risoYellow'),
    for (var i = 1; i <= f.n; i++)
      ..._boothPhoto(f, i, f.frame(i), treatment: PhotoTreatment.riso),
    ..._boothText(
      f,
      f.caption.isNotEmpty ? f.caption : '${f.monthShort} ${f.year}',
      EngineStyles.stampDisplay,
      f.footer(0.5),
      size: 0.95,
      color: 'risoBlue',
      align: TextAlign2.left,
    ),
    ..._boothText(
      f,
      [f.city, f.dayMonth].where((v) => v.isNotEmpty).join(' · '),
      EngineStyles.stampLabel,
      f.footer(0.82),
      size: 0.85,
      color: 'risoBlue',
      align: TextAlign2.left,
    ),
  ];

  List<DrawOp> _boothNewspaper(_BoothFrame f) {
    final r = f.r, s = f.s;
    final head = 8.5 * s, foot = 8 * s, m = 2.5 * s, gap = 1.5 * s;
    // Kare kenarı 4 karelik şeritten; kısa şeritte kareler aynı boyda kalır.
    final full = BoothElement.heightFor(r.width, BoothElement.frameCount);
    final side = (full - head - foot - m - 3 * gap) / 4;
    final left = r.left + (r.width - side) / 2;
    Rect2 frame(int i) {
      final top = r.top + head + (i - 1) * (side + gap);
      return Rect2(left, top, left + side, top + side);
    }

    PathOp rule(double y, double w) => PathOp(
      path:
          (PathBuilder()
                ..moveTo(r.left + m, y)
                ..lineTo(r.right - m, y))
              .build(),
      stroke: PageLayoutEngine._color('newsInk'),
      strokeWidth: w,
    );
    final footTop = frame(f.n).bottom + 2.2 * s;
    return [
      _fill(r, 'newsprint'),
      ..._boothText(
        f,
        f.content.texts[BoothElement.mastheadKey] ?? '',
        EngineStyles.masthead,
        r.top + 5.6 * s,
        size: 0.9,
      ),
      rule(r.top + 6.8 * s, 0.35 * s),
      rule(r.top + 7.5 * s, 0.12 * s),
      for (var i = 1; i <= f.n; i++)
        ..._boothPhoto(f, i, frame(i), treatment: PhotoTreatment.halftone),
      rule(footTop, 0.12 * s),
      ..._boothText(
        f,
        f.dateLong,
        EngineStyles.stampLabel,
        footTop + 3.6 * s,
        size: 0.8,
        color: 'newsInk',
        align: TextAlign2.left,
      ),
      ..._boothText(
        f,
        f.number,
        EngineStyles.stampLabel,
        footTop + 3.6 * s,
        size: 0.8,
        color: 'newsInk',
        align: TextAlign2.right,
      ),
    ];
  }

  List<DrawOp> _boothAirmail(_BoothFrame f) {
    final r = f.r, s = f.s;
    final band = 1.8 * s;
    final inner = _inset(r, band);
    final m = 1.6 * s, gap = 1.5 * s;
    final side = inner.width - 2 * m;
    Rect2 frame(int i) {
      final top = inner.top + m + (i - 1) * (side + gap);
      return Rect2(inner.left + m, top, inner.right - m, top + side);
    }

    final footTop = frame(f.n).bottom;
    final foot = inner.bottom - footTop;
    return [
      _fill(r, 'card'),
      GroupOp(
        clip: PathData.rect(r),
        children: [
          PathOp(
            path: StampGeometry.airmailStripes(r, 1.4 * s, 0),
            fill: PageLayoutEngine._color('postalRed'),
          ),
          PathOp(
            path: StampGeometry.airmailStripes(r, 1.4 * s, 2),
            fill: PageLayoutEngine._color('postalBlue'),
          ),
        ],
      ),
      _fill(inner, 'card'),
      for (var i = 1; i <= f.n; i++) ..._boothPhoto(f, i, frame(i)),
      ..._boothText(
        f,
        f.content.texts[StampElement.parAvionKey] ?? '',
        EngineStyles.stampDisplay,
        footTop + foot * 0.5,
        size: 0.6,
        color: 'postalBlue',
      ),
      ..._boothText(
        f,
        [f.city, f.dateShort].where((v) => v.isNotEmpty).join(' · '),
        EngineStyles.stampLabel,
        footTop + foot * 0.8,
        size: 0.8,
        color: 'postalRed',
      ),
    ];
  }

  List<DrawOp> _boothSparkle(_BoothFrame f) {
    final r = f.r, s = f.s;
    final full = BoothElement.heightFor(r.width, BoothElement.frameCount);
    final outline = StampGeometry.roundedRect(r, 4 * s);
    PathData star(double cx, double cy, double k) {
      final b = PathBuilder()
        ..moveTo(cx, cy - k)
        ..cubicTo(cx, cy, cx, cy, cx + k, cy)
        ..cubicTo(cx, cy, cx, cy, cx, cy + k)
        ..cubicTo(cx, cy, cx, cy, cx - k, cy)
        ..cubicTo(cx, cy, cx, cy, cx, cy - k)
        ..close();
      return b.build();
    }

    return [
      GroupOp(
        clip: outline,
        children: [
          GradientOp(
            rect: r,
            radial: false,
            x0: r.left,
            y0: r.top,
            x1: r.right,
            y1: r.bottom,
            colors: [
              PageLayoutEngine._color('sparkleLilac'),
              PageLayoutEngine._color('sparklePink'),
              PageLayoutEngine._color('sparkleSky'),
            ],
            stops: const [0, 0.5, 1],
          ),
        ],
      ),
      for (var i = 1; i <= f.n; i++) ...[
        ..._boothPhoto(f, i, f.frame(i), radius: 3 * s),
        PathOp(
          path: StampGeometry.roundedRect(f.frame(i), 3 * s),
          stroke: PageLayoutEngine._color('white'),
          strokeWidth: 0.5 * s,
        ),
      ],
      // Yıldızlar 4 karelik şeride göre yerleşik, karelerle aynı yerde kalır; kısa
      // şeritte kare bölümünün altına düşenler çizilmez.
      for (final (x, y, k) in [
        (0.88, 0.035, 2.0),
        (0.1, 0.3, 1.5),
        (0.9, 0.56, 1.7),
        (0.12, 0.84, 1.2),
      ])
        if (r.top + full * y < f.footerTop)
          PathOp(
            path: star(r.left + r.width * x, r.top + full * y, k * s),
            fill: PageLayoutEngine._color('white'),
          ),
      ..._boothText(
        f,
        f.caption,
        EngineStyles.stampDisplay,
        f.footer(0.5),
        size: 0.8,
        color: 'sparkleInk',
      ),
      ..._boothText(
        f,
        f.date(' · ', pad: true),
        EngineStyles.stampLabel,
        f.footer(0.82),
        size: 0.85,
        color: 'sparkleInk',
      ),
    ];
  }
}

/// Şeridin ortak ölçüleri ve metinleri.
class _BoothFrame {
  _BoothFrame(this.e, this.r, this.content) : s = r.width / baseWidth;

  /// Ölçülerin tasarlandığı şerit genişliği (mm).
  static const double baseWidth = 33;

  final BoothElement e;
  final Rect2 r;
  final PageContent content;
  final double s;

  /// Kare sayısı (1–4).
  int get n => e.frames;

  double get m => 2.5 * s;
  double get gap => 1.5 * s;
  double get side => r.width - 2 * m;

  /// Standart yerleşimde [i]. kare (1–[n]).
  Rect2 frame(int i) {
    final top = r.top + m + (i - 1) * (side + gap);
    return Rect2(r.left + m, top, r.right - m, top + side);
  }

  double get footerTop => frame(n).bottom;

  /// Alt bölümde [t] oranındaki yükseklik (0 üst, 1 alt).
  double footer(double t) => footerTop + (r.bottom - footerTop) * t;

  /// Metinlerin yatay sınırı: kare kenarlarıyla hizalı.
  Rect2 get textBox => Rect2(r.left + m, r.top, r.right - m, r.bottom);

  String _t(String key) => content.texts[key] ?? '';
  String get caption => _t(e.captionKey).trim();
  String get city => _t(e.cityKey);
  String get day => _t(e.dayKey);
  String get monthNumber => _t(e.monthNumberKey);
  String get month => _t(e.monthKey);
  String get monthShort => _t(e.monthShortKey);
  String get year => _t(e.yearKey);
  String get number => _t(e.numberKey);

  /// "14 · 02 · 2026", "14.02.26".
  String date(String sep, {bool pad = false, bool fullYear = false}) {
    if (day.isEmpty) return '';
    String two(String v) => pad ? v.padLeft(2, '0') : v;
    final y = fullYear || year.length < 2
        ? year
        : year.substring(year.length - 2);
    return [two(day), two(monthNumber), y].join(sep);
  }

  /// "14 Şub 26".
  String get dateShort {
    if (day.isEmpty) return '';
    final y = year.length >= 2 ? year.substring(year.length - 2) : year;
    return '$day $monthShort $y';
  }

  /// "14 Şubat 2026".
  String get dateLong => day.isEmpty ? '' : '$day $month $year';

  /// "14 Şubat".
  String get dayMonth => day.isEmpty ? '' : '$day $month';
}
