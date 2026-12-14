import 'package:flutter_test/flutter_test.dart';
import 'package:zine/features/album/album_screen.dart';

void main() {
  test('Kapak sağda tek, iç sayfalar karşılıklı, arka kapak solda tek', () {
    expect(AlbumScreen.spreads(8), [
      (null, 0),
      (1, 2),
      (3, 4),
      (5, 6),
      (7, null),
    ]);
    expect(AlbumScreen.spreads(2), [(null, 0), (1, null)]);
    expect(AlbumScreen.spreads(3), [(null, 0), (1, 2)]);
    expect(AlbumScreen.spreads(0), isEmpty);
  });
}
