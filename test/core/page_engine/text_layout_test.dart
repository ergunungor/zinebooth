import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/domain/geometry.dart';
import 'package:zine/core/domain/template/page_style.dart';
import 'package:zine/core/domain/template/template.dart';
import 'package:zine/core/page_engine/text_layout.dart';

import '../../helpers/page_test_setup.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(setUpPageEngine);

  const engine = TextLayoutEngine();
  const caption = PageTextStyle(
    font: 'sans',
    sizePt: 8,
    color: 'inkMuted',
    lineHeight: 1.35,
  );
  const box = Rect2(10, 100, 70, 130);

  test('Harf konumları soldan sağa ve satır genişliğinin içinde', () {
    final lines = engine.layout(
      text: 'Alfama, sabah yedi',
      style: caption,
      box: box,
      language: 'tr',
    );
    expect(lines, hasLength(1));
    final line = lines.single;
    expect(line.x, box.left);
    expect(line.glyphs.map((g) => g.text).join(), line.text);
    for (var i = 1; i < line.glyphs.length; i++) {
      expect(line.glyphs[i].x, greaterThan(line.glyphs[i - 1].x));
    }
    expect(line.glyphs.last.x, lessThan(line.width));
    expect(line.width, lessThanOrEqualTo(box.width));
  });

  test('Kerning açık (karar 1A): "AV" iki harfin toplamından dar', () {
    final style = engine.glyphStyle(
      const PageTextStyle(font: 'serif', sizePt: 60, color: 'ink'),
      language: 'tr',
    );
    final pair = engine.measure('AV', style);
    final separate = engine.measure('A', style) + engine.measure('V', style);
    expect(pair, lessThan(separate - 0.1));
  });

  test('Uzun metin kutuya sığacak şekilde satırlara bölünür', () {
    final lines = engine.layout(
      text: 'Alfama, sabah yedi. Tramvay henüz gelmemişti; sokaklar ıslaktı.',
      style: caption,
      box: box,
      language: 'tr',
    );
    expect(lines.length, greaterThan(1));
    final lineHeight = caption.sizeUnits * caption.lineHeight;
    for (var i = 0; i < lines.length; i++) {
      expect(lines[i].width, lessThanOrEqualTo(box.width + 1e-6));
      if (i > 0) {
        expect(
          lines[i].baseline - lines[i - 1].baseline,
          closeTo(lineHeight, 0.01),
        );
      }
    }
    expect(lines.last.baseline, lessThan(box.bottom));
  });

  test('Satır sınırı aşılırsa son satır "…" ile biter ve sığar', () {
    final lines = engine.layout(
      text: 'Alfama, sabah yedi. Tramvay henüz gelmemişti; sokaklar ıslaktı.',
      style: caption,
      box: box,
      language: 'tr',
      maxLines: 1,
    );
    expect(lines, hasLength(1));
    expect(lines.single.text, endsWith(TextLayoutEngine.ellipsis));
    expect(lines.single.width, lessThanOrEqualTo(box.width + 1e-6));
  });

  test('Büyük harf stili Türkçe kurala uyar', () {
    const upper = PageTextStyle(
      font: 'sans',
      sizePt: 8,
      color: 'ink',
      textCase: TextCaseMode.upper,
    );
    String first(String lang) => engine
        .layout(text: 'istanbul', style: upper, box: box, language: lang)
        .single
        .text;
    expect(first('tr'), 'İSTANBUL');
    expect(first('en'), 'ISTANBUL');
  });

  test('Ortalanmış ve sağa hizalı satır', () {
    final centered = engine
        .layout(
          text: 'Lizbon',
          style: caption,
          box: box,
          language: 'tr',
          align: TextAlign2.center,
        )
        .single;
    expect(
      centered.x + centered.width / 2,
      closeTo(box.left + box.width / 2, 1e-6),
    );
    final right = engine
        .layout(
          text: 'Lizbon',
          style: caption,
          box: box,
          language: 'tr',
          align: TextAlign2.right,
        )
        .single;
    expect(right.x + right.width, closeTo(box.right, 1e-6));
  });

  test('Boş metin satır üretmez', () {
    expect(
      engine.layout(text: '  ', style: caption, box: box, language: 'tr'),
      isEmpty,
    );
  });

  test('Ekran çizicisinin kurduğu satır aynı harf konumlarını verir', () {
    final line = engine
        .layout(
          text: 'Moda gün batımı',
          style: caption,
          box: box,
          language: 'tr',
        )
        .single;
    final p = engine.lineParagraph(line.text, line.style);
    for (final (i, g) in line.glyphs.indexed) {
      final offset = line.glyphs.take(i).fold(0, (n, g) => n + g.text.length);
      final info = p.getGlyphInfoAt(offset)!;
      expect(
        info.graphemeClusterLayoutBounds.left / TextLayoutEngine.pxPerUnit,
        g.x,
      );
    }
  });
}
