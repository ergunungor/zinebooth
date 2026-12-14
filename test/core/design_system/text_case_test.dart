import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/design_system/foundations/text_case.dart';

void main() {
  const tr = Locale('tr');
  const en = Locale('en');

  group('AppTextCase.upper', () {
    test('Türkçede i → İ, ı → I', () {
      expect(AppTextCase.upper('istanbul', tr), 'İSTANBUL');
      expect(AppTextCase.upper('lizbon', tr), 'LİZBON');
      expect(AppTextCase.upper('ılgaz', tr), 'ILGAZ');
      expect(AppTextCase.upper('çğıiöşü', tr), 'ÇĞIİÖŞÜ');
    });

    test('İngilizcede i → I', () {
      expect(AppTextCase.upper('istanbul', en), 'ISTANBUL');
      expect(AppTextCase.upper('lisbon', en), 'LISBON');
    });

    test('Bölge kodu dili değiştirmez', () {
      expect(AppTextCase.upper('izmir', const Locale('tr', 'TR')), 'İZMİR');
      expect(AppTextCase.upper('izmir', const Locale('en', 'TR')), 'IZMIR');
    });
  });

  group('AppTextCase.lower', () {
    test('Türkçede I → ı, İ → i', () {
      expect(AppTextCase.lower('ISPARTA', tr), 'ısparta');
      expect(AppTextCase.lower('İSTANBUL', tr), 'istanbul');
    });

    test('İngilizcede I → i', () {
      expect(AppTextCase.lower('ISPARTA', en), 'isparta');
    });
  });
}
