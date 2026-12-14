import 'dart:ui' show Locale;

/// Dile duyarlı büyük/küçük harf dönüşümü.
///
/// Dart'ın `toUpperCase()`'i dil bilmez: Türkçede `i` → `I` yapar (doğrusu `İ`). Projede
/// büyük harf dönüşümü yalnızca buradan yapılır; başka yerde `toUpperCase()` yazılmaz.
abstract final class AppTextCase {
  /// Noktalı/noktasız i kuralı olan diller.
  static const Set<String> _dottedILanguages = {'tr', 'az'};

  static bool _usesDottedI(Locale locale) =>
      _dottedILanguages.contains(locale.languageCode);

  /// `istanbul` → `İSTANBUL` (tr), `ISTANBUL` (en).
  static String upper(String text, Locale locale) {
    final source = _usesDottedI(locale) ? text.replaceAll('i', 'İ') : text;
    // Bu projede izin verilen tek toUpperCase çağrısı: i/İ yukarıda ele alındı.
    return source.toUpperCase();
  }

  /// `İSTANBUL` → `istanbul`, `ISPARTA` → `ısparta` (tr).
  static String lower(String text, Locale locale) {
    final source = _usesDottedI(locale)
        ? text.replaceAll('İ', 'i').replaceAll('I', 'ı')
        : text;
    return source.toLowerCase();
  }
}
