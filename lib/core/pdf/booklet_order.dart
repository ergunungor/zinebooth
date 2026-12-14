/// Kitapçık dizilimi (TEMPLATES_AND_PRINT.md §3, karar 3): saf fonksiyonlar, arayüzden
/// bağımsız.
///
/// Albüm sayfaları okuma sırasıyla 0'dan numaralıdır. Kitapçıkta toplam sayfa 4'ün katı
/// olmalı; eksikler notlar sayfasıyla tamamlanır.
abstract final class BookletOrder {
  /// Kitapçığın okuma sırası: albüm sayfalarının indeksleri, `null` notlar sayfası.
  ///
  /// Notlar sayfaları arka kapaktan hemen önce girer (karar 30, 1A); son sayfa arka
  /// kapak değilse sona eklenir. Boş albüm boş kalır.
  static List<int?> padded(int count, {required bool endsWithBack}) {
    final missing = (4 - count % 4) % 4;
    final pages = <int?>[for (var i = 0; i < count; i++) i];
    if (missing == 0 || count == 0) return pages;
    final at = endsWithBack && count > 1 ? count - 1 : count;
    pages.insertAll(at, List<int?>.filled(missing, null));
    return pages;
  }

  /// Notlar sayfası sayısı.
  static int notesNeeded(int count) => count == 0 ? 0 : (4 - count % 4) % 4;

  /// Yaprakların yüzleri, basılış sırasıyla: her yaprak için önce ön, sonra arka yüz.
  /// Her yüz (sol, sağ), okuma sırasındaki 0 tabanlı konum.
  ///
  /// `n` toplam sayfa (4'ün katı), `k` yaprak: ön `n − 2k | 1 + 2k`, arka
  /// `2 + 2k | n − 1 − 2k` (1 tabanlı).
  static List<(int, int)> faces(int n) {
    if (n % 4 != 0) {
      throw ArgumentError.value(n, 'n', '4\'ün katı olmalı');
    }
    return [
      for (var k = 0; k < n ~/ 4; k++) ...[
        (n - 2 * k - 1, 2 * k),
        (2 * k + 1, n - 2 * k - 2),
      ],
    ];
  }
}
