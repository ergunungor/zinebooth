import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/pdf/booklet_order.dart';

/// 1 tabanlı yüzler: dokümandaki tabloyla karşılaştırmak için.
List<(int, int)> oneBased(int n) => [
  for (final (l, r) in BookletOrder.faces(n)) (l + 1, r + 1),
];

void main() {
  test('Dokümandaki örnek: 8 sayfa', () {
    expect(oneBased(8), [(8, 1), (2, 7), (6, 3), (4, 5)]);
  });

  test('4, 12 ve 16 sayfa', () {
    expect(oneBased(4), [(4, 1), (2, 3)]);
    expect(oneBased(12), [
      (12, 1), (2, 11), //
      (10, 3), (4, 9),
      (8, 5), (6, 7),
    ]);
    expect(oneBased(16).first, (16, 1));
    expect(oneBased(16).last, (8, 9));
  });

  test('40 sayfa: dış yaprak 40|1 ve 2|39, orta yaprak 22|19 ve 20|21', () {
    final f = oneBased(40);
    expect(f, hasLength(20));
    expect(f.take(4), [(40, 1), (2, 39), (38, 3), (4, 37)]);
    expect(f.skip(18), [(22, 19), (20, 21)]);
  });

  test('Her sayfa tam bir kez basılır; katlayınca sıra doğru', () {
    for (final n in [4, 8, 12, 16, 40]) {
      final faces = BookletOrder.faces(n);
      expect(faces, hasLength(n ~/ 2));
      final all = [
        for (final (l, r) in faces) ...[l, r],
      ]..sort();
      expect(all, List.generate(n, (i) => i), reason: '$n');
      // Her yüzde iki sayfanın toplamı n − 1 (karşılıklı sayfalar).
      for (final (l, r) in faces) {
        expect(l + r, n - 1);
      }
    }
  });

  test('4\'ün katı olmayan sayı reddedilir', () {
    expect(() => BookletOrder.faces(6), throwsArgumentError);
  });

  test('Notlar sayfaları arka kapaktan önce girer', () {
    expect(BookletOrder.padded(8, endsWithBack: true), [
      0,
      1,
      2,
      3,
      4,
      5,
      6,
      7,
    ]);
    expect(BookletOrder.padded(9, endsWithBack: true), [
      0, 1, 2, 3, 4, 5, 6, 7, null, null, null, 8, //
    ]);
    expect(BookletOrder.padded(6, endsWithBack: true), [
      0, 1, 2, 3, 4, null, null, 5, //
    ]);
    expect(BookletOrder.notesNeeded(9), 3);
    expect(BookletOrder.notesNeeded(8), 0);
  });

  test('Arka kapak yoksa sona, boş albüm boş, tek kapak önde kalır', () {
    expect(BookletOrder.padded(3, endsWithBack: false), [0, 1, 2, null]);
    expect(BookletOrder.padded(0, endsWithBack: true), isEmpty);
    expect(BookletOrder.notesNeeded(0), 0);
    expect(BookletOrder.padded(1, endsWithBack: true), [0, null, null, null]);
  });
}
