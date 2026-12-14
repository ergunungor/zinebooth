import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Her font dosyası Türkçe harflerin glifini içeriyor mu (cmap tablosu).
///
/// Ekran ve PDF aynı dosyaları kullandığı için bu test ikisini birden güvenceye alır.
void main() {
  const fonts = [
    'InstrumentSerif-Regular.ttf',
    'InstrumentSerif-Italic.ttf',
    'Inter-Regular.ttf',
    'Inter-Medium.ttf',
    'Inter-SemiBold.ttf',
    'Caveat-Regular.ttf',
  ];
  // Türkçe harfler, posta damgası ayırıcısı ve numara işareti.
  const required = 'çğıiöşüÇĞIİÖŞÜ·№';

  for (final font in fonts) {
    test('$font Türkçe karakterleri içerir', () {
      final bytes = File('assets/fonts/$font').readAsBytesSync();
      final codes = _cmapCodePoints(ByteData.sublistView(bytes));
      final missing = required.runes
          .where((r) => r != 0x2116) // № isteğe bağlı: "No." kullanılabilir.
          .where((r) => !codes.contains(r))
          .map(String.fromCharCode)
          .toList();
      expect(missing, isEmpty, reason: '$font eksik glifler: $missing');
    });
  }
}

/// cmap tablosundaki (format 4 ve 12) kod noktaları.
Set<int> _cmapCodePoints(ByteData d) {
  final numTables = d.getUint16(4);
  int? cmap;
  for (var i = 0; i < numTables; i++) {
    final rec = 12 + i * 16;
    final tag = String.fromCharCodes([
      for (var k = 0; k < 4; k++) d.getUint8(rec + k),
    ]);
    if (tag == 'cmap') cmap = d.getUint32(rec + 8);
  }
  if (cmap == null) throw StateError('cmap yok');

  final result = <int>{};
  final subtables = d.getUint16(cmap + 2);
  for (var i = 0; i < subtables; i++) {
    final offset = cmap + d.getUint32(cmap + 4 + i * 8 + 4);
    final format = d.getUint16(offset);
    if (format == 4) {
      final segX2 = d.getUint16(offset + 6);
      final ends = offset + 14;
      final starts = ends + segX2 + 2;
      for (var s = 0; s < segX2 ~/ 2; s++) {
        final end = d.getUint16(ends + s * 2);
        final start = d.getUint16(starts + s * 2);
        for (var c = start; c <= end && c != 0xFFFF; c++) {
          result.add(c);
        }
      }
    } else if (format == 12) {
      final groups = d.getUint32(offset + 12);
      for (var g = 0; g < groups; g++) {
        final base = offset + 16 + g * 12;
        final start = d.getUint32(base);
        final end = d.getUint32(base + 4);
        for (var c = start; c <= end; c++) {
          result.add(c);
        }
      }
    }
  }
  return result;
}
