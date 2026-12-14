import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/domain/geometry.dart';
import 'package:zine/core/domain/template/page_style.dart';
import 'package:zine/core/page_engine/text_layout.dart';

import '../../helpers/page_test_setup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(setUpPageEngine);

  const engine = TextLayoutEngine();
  const body = PageTextStyle(
    font: 'serif',
    sizePt: 9,
    color: 'ink',
    lineHeight: 1.35,
  );
  const words =
      'İlk akşam otelden çıkıp haritaya bakmadan yürüdük. Sokak lambaları '
      'turuncuydu ve her yerden müzik geliyordu. Bir meyhanede fado dinledik; '
      'şarkıcı kimseye bakmadan söyledi. Dönüşte tramvay çoktan bitmişti.';
  // 120 × 30 mm: iki sütun, her biri ~57 mm.
  const box = Rect2(14, 100, 134, 130);

  String joined(List<dynamic> ops) => ops
      .map((o) => o.text as String)
      .join(' ')
      .replaceAll(RegExp(r'\s+'), ' ');

  test('Tek sütun, büyük harf yok: layout ile aynı satırlar', () {
    final flow = engine.layoutFlow(
      text: words,
      style: body,
      box: box,
      language: 'tr',
    );
    final plain = engine.layout(
      text: words,
      style: body,
      box: box,
      language: 'tr',
    );
    expect(flow.map((l) => l.text), plain.map((l) => l.text));
  });

  test('İki sütun: metin ilk sütundan ikinciye akar, kaybolmaz', () {
    // Instrument Serif dar: ilk sütunu taşırmak için metin iki kez.
    const text = '$words $words';
    final lines = engine.layoutFlow(
      text: text,
      style: body,
      box: box,
      language: 'tr',
      columns: 2,
      columnGap: 6,
    );
    const colWidth = (120 - 6) / 2;
    final second = lines.where((l) => l.x >= box.left + colWidth + 6 - 1e-6);
    expect(second, isNotEmpty);
    for (final l in lines) {
      final inFirst = l.x < box.left + colWidth;
      final right = inFirst ? box.left + colWidth : box.right;
      expect(l.x + l.width, lessThanOrEqualTo(right + 0.01), reason: l.text);
    }
    expect(joined(lines), text);
  });

  test('Büyük ilk harf: üç satır boyunca girinti, sonra tam genişlik', () {
    final ops = engine.layoutFlow(
      text: words,
      style: body,
      box: const Rect2(14, 100, 64, 160),
      language: 'tr',
      dropCapLines: 3,
    );
    final cap = ops.first;
    expect(cap.text, 'İ');
    expect(cap.style.size, greaterThan(ops[1].style.size * 2.5));
    final lines = ops.skip(1).toList();
    for (final l in lines.take(3)) {
      expect(l.x, greaterThan(14 + 1), reason: 'girintili: ${l.text}');
    }
    expect(lines[3].x, closeTo(14, 0.01));
    expect(lines.length, greaterThan(4));
    // Büyük harfin tabanı üçüncü satırın tabanında.
    expect(cap.baseline, closeTo(lines[2].baseline, 0.01));
    expect('${cap.text}${joined(lines)}', words);
  });

  test('Sığmayan metin son satırda "…" ile biter', () {
    final lines = engine.layoutFlow(
      text: '$words $words $words $words',
      style: body,
      box: box,
      language: 'tr',
      columns: 2,
      columnGap: 6,
    );
    expect(lines.last.text, endsWith(TextLayoutEngine.ellipsis));
  });
}
