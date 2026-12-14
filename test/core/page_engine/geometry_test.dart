import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/domain/geometry.dart';
import 'package:zine/core/page_engine/draw_list.dart';
import 'package:zine/core/page_engine/postmark_layout.dart';
import 'package:zine/core/page_engine/stamp_geometry.dart';

void main() {
  group('Tırtıklı kenar', () {
    // Şablonlardaki üç pul boyutu.
    for (final (w, h) in [(72.0, 88.0), (58.0, 72.0), (52.0, 58.0)]) {
      final r = Rect2(10, 20, 10 + w, 20 + h);

      test('$w×$h: delik aralığı hedefe yakın ve her kenarda tam sayı', () {
        for (final length in [w, h]) {
          final n = StampGeometry.intervals(length);
          final pitch = length / n;
          expect(
            (pitch - StampGeometry.targetPitch).abs(),
            lessThanOrEqualTo(StampGeometry.targetPitch / 2),
          );
          // Delikler birbirine değmez.
          expect(pitch, greaterThan(2 * StampGeometry.holeRadius));
        }
      });

      test('$w×$h: yol kapalı, kutunun dışına çıkmıyor, kenarlara değiyor', () {
        final path = StampGeometry.perforatedOutline(r);
        expect(path.commands.first, isA<MoveTo>());
        expect(path.commands.last, isA<ClosePath>());
        final b = path.controlBounds;
        expect(r.contains(b), isTrue, reason: '$b ⊄ $r');
        // Deliklerin arasındaki dişler kağıdın kenarına kadar uzanır.
        expect(b.left, closeTo(r.left, 1e-9));
        expect(b.top, closeTo(r.top, 1e-9));
        expect(b.right, closeTo(r.right, 1e-9));
        expect(b.bottom, closeTo(r.bottom, 1e-9));
      });

      test('$w×$h: her delik yarım, her köşe çeyrek daire', () {
        final cubics = StampGeometry.perforatedOutline(r).commands
            .whereType<CubicTo>()
            .length;
        final holes =
            2 * (StampGeometry.intervals(w) - 1) +
            2 * (StampGeometry.intervals(h) - 1);
        // Yarım daire iki, çeyrek daire bir kübik eğri.
        expect(cubics, holes * 2 + 4);
      });

      test('$w×$h: iç yerleşim pulun içinde, damga fotoğrafın içinde', () {
        final l = StampGeometry.layout(r);
        expect(r.contains(l.photo), isTrue);
        expect(l.photo.contains(l.postmark), isTrue);
        expect(l.captionBand.top, l.photo.bottom);
        expect(r.contains(l.captionBand), isTrue);
      });
    }
  });

  group('Posta damgası', () {
    const box = Rect2(0, 0, 36, 22);

    test('Halkalar ve dalgalar kutunun içinde', () {
      final s = PostmarkGeometry.shape(box);
      for (final p in [s.outerRing, s.innerRing, s.waves]) {
        expect(
          box.contains(p.controlBounds),
          isTrue,
          reason: '${p.controlBounds}',
        );
      }
    });

    test('Halkanın kenarına yaklaştıkça satıra kalan genişlik azalır', () {
      final s = PostmarkGeometry.shape(box);
      final size = 2.0;
      final middle = PostmarkGeometry.chordWidth(
        s,
        s.centerY + size * 0.35,
        size,
      );
      final high = PostmarkGeometry.chordWidth(s, s.centerY - size * 2, size);
      expect(middle, lessThan(2 * s.innerRadius));
      expect(high, lessThan(middle));
      expect(PostmarkGeometry.chordWidth(s, s.centerY - 100, size), 0);
    });
  });

  group('Sığdırma (karar 2A)', () {
    // Sahte ölçü: harf başına punto kadar genişlik.
    double measure(String t, double pt) => t.runes.length * pt;

    test('Sığan metin olduğu gibi kalır', () {
      final f = fitToWidth(
        'LİZBON',
        maxWidth: 40,
        startPt: 5.5,
        minPt: 4.5,
        measure: measure,
      );
      expect(f.text, 'LİZBON');
      expect(f.sizePt, 5.5);
    });

    test('Biraz uzun metin küçülür, kesilmez', () {
      final f = fitToWidth(
        'İSTANBUL',
        maxWidth: 40,
        startPt: 5.5,
        minPt: 4.5,
        measure: measure,
      );
      expect(f.text, 'İSTANBUL');
      expect(f.sizePt, 5.0);
      expect(measure(f.text, f.sizePt), lessThanOrEqualTo(40));
    });

    test('Çok uzun metin en küçük boyutta "…" ile kesilir', () {
      final f = fitToWidth(
        'KAHRAMANMARAŞ',
        maxWidth: 40,
        startPt: 5.5,
        minPt: 4.5,
        measure: measure,
      );
      expect(f.sizePt, 4.5);
      expect(f.text, 'KAHRAMA…');
      expect(measure(f.text, f.sizePt), lessThanOrEqualTo(40));
    });
  });

  test('Yay Bezier yaklaşımı: çeyrek dairenin orta noktası daire üzerinde', () {
    final b = PathBuilder()..arc(0, 0, 10, 0, 3.141592653589793 / 2);
    final c = b.build().commands.whereType<CubicTo>().single;
    // t = 0.5'teki nokta.
    final x = (0 + 3 * c.x1 + 3 * c.x2 + c.x) / 8 + 10 / 8;
    final y = (0 + 3 * c.y1 + 3 * c.y2 + c.y) / 8;
    expect(x * x + y * y, closeTo(100, 0.05));
  });
}
