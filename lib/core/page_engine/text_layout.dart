import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart' show StringCharacters;

import '../design_system/foundations/text_case.dart';
import '../design_system/tokens/app_fonts.dart';
import '../design_system/tokens/app_palette.dart';
import '../domain/geometry.dart';
import '../domain/template/page_style.dart';
import '../domain/template/template.dart';
import 'draw_list.dart';

/// Metni satırlara böler ve her harfin konumunu ölçer (DECISIONS.md, karar 2 ve 1A).
///
/// Ölçümü Flutter'ın metin motoru yapar; kerning açık. Sonuç [TextLineOp] olarak çizim
/// listesine yazılır: PDF her harfi o konuma koyar, ekran aynı satırı [lineParagraph] ile
/// aynı ölçüde yeniden kurup ölçekleyerek çizer. Böylece iki çıktı birebir aynıdır.
///
/// Ligatürler kapalı: PDF harfleri tek tek koyduğu için "fi" gibi birleşik glifleri
/// ekranda da göstermeyiz.
class TextLayoutEngine {
  const TextLayoutEngine();

  /// Ölçüm çözünürlüğü: tuval birimi başına piksel. Ekran yoğunluğundan bağımsız, yeterince
  /// büyük bir sabit; küçük boyutlardaki yuvarlama farklarını ortadan kaldırır.
  static const double pxPerUnit = 40;

  static const String ellipsis = '…';

  static const List<ui.FontFeature> _features = [
    ui.FontFeature.disable('liga'),
    ui.FontFeature.disable('clig'),
  ];

  /// Sayfa stilini çizim stiline çevirir. [sizePt] verilirse stilin boyutu yerine kullanılır
  /// (damga yazısını küçültmek için).
  GlyphStyle glyphStyle(
    PageTextStyle style, {
    required String language,
    double? sizePt,
  }) {
    return GlyphStyle(
      family: AppFonts.byName[style.font]!,
      weight: style.weight,
      italic: style.italic,
      size: (sizePt ?? style.sizePt) * PageTextStyle.mmPerPt,
      tracking: style.tracking,
      color: AppPalette.byName[style.color]!.toARGB32(),
      language: language,
    );
  }

  /// Stilin büyük harf kuralını uygular.
  String prepare(String text, PageTextStyle style, String language) =>
      style.textCase == TextCaseMode.upper
      ? AppTextCase.upper(text, ui.Locale(language))
      : text;

  /// [text]'i [box] içine yerleştirir. Satır sayısı [maxLines] ve kutu yüksekliğiyle
  /// sınırlıdır; sığmayan metin son satırda "…" ile biter.
  List<TextLineOp> layout({
    required String text,
    required PageTextStyle style,
    required Rect2 box,
    required String language,
    TextAlign2 align = TextAlign2.left,
    int? maxLines,
    double? sizePt,
    bool printable = true,
  }) {
    final prepared = prepare(text, style, language);
    if (prepared.trim().isEmpty) return const [];

    final glyph = glyphStyle(style, language: language, sizePt: sizePt);
    final lineHeight = glyph.size * style.lineHeight;
    final fitLines = math.max(1, ((box.height + 1e-6) / lineHeight).floor());
    final limit = math.min(maxLines ?? fitLines, fitLines);

    final block = _paragraph(prepared, glyph, lineHeight: style.lineHeight)
      ..layout(ui.ParagraphConstraints(width: box.width * pxPerUnit));
    final metrics = block.computeLineMetrics();
    final ranges = _lineRanges(block, prepared, metrics.length);

    final lines = <String>[
      for (final r in ranges.take(limit)) prepared.substring(r.$1, r.$2),
    ];
    if (ranges.length > limit) {
      // Kalan metin son satıra katılıp "…" ile kısaltılır.
      final rest = prepared
          .substring(ranges[limit - 1].$1)
          .replaceAll('\n', ' ');
      lines[limit - 1] = _ellipsize(rest, glyph, box.width);
    }

    return [
      for (var i = 0; i < lines.length; i++)
        line(
          lines[i].trimRight(),
          glyph,
          box: box,
          align: align,
          baseline: box.top + metrics[i].baseline / pxPerUnit,
          printable: printable,
        ),
    ];
  }

  /// Dergi metni: [columns] sütuna akan, isteğe bağlı büyük ilk harfli ([dropCapLines]
  /// satır yüksekliğinde) metin. Satırlar sırayla doldurulur: önce ilk sütun, sonra
  /// diğerleri. Sığmayan metin son satırda "…" ile biter. Tek sütun ve büyük harf yoksa
  /// [layout] ile aynı sonucu verir.
  List<TextLineOp> layoutFlow({
    required String text,
    required PageTextStyle style,
    required Rect2 box,
    required String language,
    int columns = 1,
    double columnGap = 0,
    int dropCapLines = 0,
    TextAlign2 align = TextAlign2.left,
    int? maxLines,
    bool printable = true,
  }) {
    final prepared = prepare(text, style, language).trim();
    if (prepared.isEmpty) return const [];
    final glyph = glyphStyle(style, language: language);
    final lineHeight = glyph.size * style.lineHeight;
    final perColumn = math.max(1, ((box.height + 1e-6) / lineHeight).floor());
    final colWidth = (box.width - columnGap * (columns - 1)) / columns;

    // Büyük ilk harf: üstü ilk satırın büyük harf hizasında, tabanı
    // [dropCapLines]. satırın tabanında. Büyük harf yüksekliği ≈ 0,7 em.
    final ops = <TextLineOp>[];
    var rest = prepared;
    var capWidth = 0.0;
    final firstBaseline =
        (_paragraph('Hg', glyph, lineHeight: style.lineHeight)
              ..layout(const ui.ParagraphConstraints(width: double.infinity)))
            .computeLineMetrics()
            .first
            .baseline /
        pxPerUnit;
    final useCap = dropCapLines > 1 && perColumn >= dropCapLines;
    if (useCap) {
      final cap = prepared.characters.first;
      rest = prepared.substring(cap.length).trimLeft();
      const capRatio = 0.7;
      final capSize =
          ((dropCapLines - 1) * lineHeight + capRatio * glyph.size) / capRatio;
      final capGlyph = GlyphStyle(
        family: glyph.family,
        weight: glyph.weight,
        italic: glyph.italic,
        size: capSize,
        tracking: 0,
        color: glyph.color,
        language: language,
      );
      capWidth = measure(cap, capGlyph) + glyph.size * 0.35;
      ops.add(
        line(
          cap,
          capGlyph,
          box: Rect2(box.left, box.top, box.left + capWidth, box.bottom),
          align: TextAlign2.left,
          baseline: box.top + (dropCapLines - 1) * lineHeight + firstBaseline,
          printable: printable,
        ),
      );
    }

    // Satır yuvaları: (sol, genişlik, taban çizgisi).
    final slots = <(double, double, double)>[
      for (var c = 0; c < columns; c++)
        for (var i = 0; i < perColumn; i++)
          (
            box.left +
                c * (colWidth + columnGap) +
                (useCap && c == 0 && i < dropCapLines ? capWidth : 0),
            colWidth - (useCap && c == 0 && i < dropCapLines ? capWidth : 0),
            box.top + i * lineHeight + firstBaseline,
          ),
    ];
    final limit = math.min(maxLines ?? slots.length, slots.length);

    for (var s = 0; s < limit && rest.isNotEmpty; s++) {
      final (x, width, baseline) = slots[s];
      String lineText;
      if (s == limit - 1) {
        // Son yuva: kalan her şey sığmıyorsa "…".
        final p = _paragraph(rest, glyph)
          ..layout(ui.ParagraphConstraints(width: width * pxPerUnit));
        final fits = p.computeLineMetrics().length == 1 && !rest.contains('\n');
        lineText = fits
            ? rest
            : _ellipsize(rest.replaceAll('\n', ' '), glyph, width);
        rest = '';
      } else {
        final p = _paragraph(rest, glyph)
          ..layout(ui.ParagraphConstraints(width: width * pxPerUnit));
        final range = _lineRanges(p, rest, 1).first;
        lineText = rest.substring(range.$1, range.$2);
        var next = range.$2;
        if (next < rest.length && rest[next] == '\n') next++;
        rest = rest.substring(next).trimLeft();
      }
      ops.add(
        line(
          lineText.trimRight(),
          glyph,
          box: Rect2(x, box.top, x + width, box.bottom),
          align: align,
          baseline: baseline,
          printable: printable,
        ),
      );
    }
    return ops;
  }

  /// Tek satırın genişliği (tuval biriminde, son harften sonraki aralık hariç).
  double measure(String text, GlyphStyle style) {
    final p = lineParagraph(text, style);
    return _visualWidth(p, style);
  }

  /// Bir satırı ölçüm çözünürlüğünde kurar. Ekran çizicisi de bunu kullanır: aynı metin,
  /// aynı stil, aynı boyut → aynı harf konumları.
  ui.Paragraph lineParagraph(String text, GlyphStyle style) =>
      _paragraph(text, style)
        ..layout(const ui.ParagraphConstraints(width: double.infinity));

  ui.Paragraph _paragraph(String text, GlyphStyle s, {double? lineHeight}) {
    final locale = ui.Locale(s.language);
    final builder =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(
              textDirection: ui.TextDirection.ltr,
              locale: locale,
            ),
          )
          ..pushStyle(
            ui.TextStyle(
              color: ui.Color(s.color),
              fontFamily: s.family,
              // Fontta olmayan karakterler (ör. "→" serif ve el yazısında yok) sistem
              // fontuna değil, uygulamayla gelen Inter'e düşer: her cihazda aynı çizim.
              fontFamilyFallback: const [AppFonts.sans],
              fontSize: s.size * pxPerUnit,
              fontWeight: ui.FontWeight.values[s.weight ~/ 100 - 1],
              fontStyle: s.italic ? ui.FontStyle.italic : ui.FontStyle.normal,
              letterSpacing: s.tracking * s.size * pxPerUnit,
              height: lineHeight,
              locale: locale,
              fontFeatures: _features,
            ),
          )
          ..addText(text);
    return builder.build();
  }

  /// Satırların metin aralıkları (sonlarındaki satır sonu hariç).
  List<(int, int)> _lineRanges(ui.Paragraph p, String text, int lineCount) {
    final ranges = <(int, int)>[];
    var start = 0;
    for (var i = 0; i < lineCount && start <= text.length; i++) {
      final b = p.getLineBoundary(ui.TextPosition(offset: start));
      final end = math.max(b.end, start);
      ranges.add((start, end));
      start = end;
      if (start < text.length && text[start] == '\n') start++;
      if (end == text.length) break;
    }
    return ranges;
  }

  String _ellipsize(String text, GlyphStyle style, double maxWidth) {
    var chars = text.trimRight().characters;
    while (chars.isNotEmpty) {
      final candidate = '${chars.toString().trimRight()}$ellipsis';
      if (measure(candidate, style) <= maxWidth + 1e-6) return candidate;
      chars = chars.skipLast(1);
    }
    return ellipsis;
  }

  /// Hazır (bölünmüş, büyük harfe çevrilmiş) tek satırı [box] içine hizalar.
  TextLineOp line(
    String text,
    GlyphStyle style, {
    required Rect2 box,
    required TextAlign2 align,
    required double baseline,
    required bool printable,
  }) {
    final p = lineParagraph(text, style);
    final width = _visualWidth(p, style);
    final x = switch (align) {
      TextAlign2.left => box.left,
      TextAlign2.center => box.left + (box.width - width) / 2,
      TextAlign2.right => box.right - width,
    };
    final glyphs = <PlacedGlyph>[];
    var i = 0;
    while (i < text.length) {
      final info = p.getGlyphInfoAt(i);
      if (info == null) break;
      final r = info.graphemeClusterCodeUnitRange;
      glyphs.add(
        PlacedGlyph(
          text.substring(r.start, r.end),
          info.graphemeClusterLayoutBounds.left / pxPerUnit,
        ),
      );
      i = math.max(r.end, i + 1);
    }
    return TextLineOp(
      text: text,
      style: style,
      x: x,
      baseline: baseline,
      width: width,
      glyphs: glyphs,
      printable: printable,
    );
  }

  /// Flutter harf aralığını son harften sonra da ekler; hizalama için çıkarılır.
  double _visualWidth(ui.Paragraph p, GlyphStyle s) =>
      p.longestLine / pxPerUnit - s.tracking * s.size;
}
