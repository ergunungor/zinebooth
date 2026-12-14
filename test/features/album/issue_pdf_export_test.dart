import 'package:flutter_test/flutter_test.dart';
import 'package:zine/features/album/issue_pdf_export.dart';

void main() {
  test('Dosya adı: yasak karakterler temizlenir, Türkçe harfler kalır', () {
    expect(safeFileName('Lizbon · Sayı 03'), 'Lizbon · Sayı 03');
    expect(safeFileName('İstanbul/Kadıköy: 2026?'), 'İstanbul Kadıköy 2026');
    expect(safeFileName('  /// '), 'zine');
  });
}
