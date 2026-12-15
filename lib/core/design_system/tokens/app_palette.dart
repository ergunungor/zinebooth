import 'package:flutter/painting.dart';

/// Baskı paleti (TEMPLATES_AND_PRINT.md §1). Dergi sayfaları, ekranda ve PDF'te, yalnızca
/// bu renkleri kullanır; temadan etkilenmez.
///
/// Şablon JSON dosyaları renklere [byName] anahtarlarıyla başvurur.
abstract final class AppPalette {
  /// Ana zemin, kağıt.
  static const Color paper = Color(0xFFF5EFE3);

  /// Pul kağıdı, kartlar.
  static const Color card = Color(0xFFFFFDF8);

  /// Ana metin, posta damgası.
  static const Color ink = Color(0xFF2A2420);

  /// İkincil metin.
  static const Color inkMuted = Color(0xFF6B625A);

  /// Çizgiler, çerçeveler, pul konturu.
  static const Color line = Color(0xFFD9CFBF);

  /// Vurgu, birincil aksiyon.
  static const Color postalRed = Color(0xFFC8432B);

  /// İkincil vurgu.
  static const Color postalBlue = Color(0xFF2E5A87);

  /// Alternatif kağıt tonu.
  static const Color kraft = Color(0xFFC9A57A);

  // Yılımız teması (karar 29): gece zemini, tek vurgu kırmızı, ışımalar için mavi.

  /// Gece laciverti, koyu zemin.
  static const Color night = Color(0xFF0C1020);

  /// Koyu zemin üstünde ikincil metin.
  static const Color fog = Color(0xFFA3A8B8);

  /// Parlak kırmızı vurgu (rakamlar, rozetler, ışıma).
  static const Color flare = Color(0xFFFF2A45);

  /// Işımanın koyu kırmızı halkası.
  static const Color ember = Color(0xFFC8102E);

  /// Işımanın açık kırmızı merkezi.
  static const Color blush = Color(0xFFFFB3BD);

  /// Parlak mavi ışıma.
  static const Color glow = Color(0xFF4D6BFF);

  /// Işımanın koyu mavi halkası.
  static const Color deepBlue = Color(0xFF2236B8);

  /// Işımanın açık mavi merkezi.
  static const Color mist = Color(0xFFC9D3FF);

  /// Pul tabakasının zemini: çıktıda kağıt rengi, mürekkep harcanmaz.
  static const Color white = Color(0xFFFFFFFF);

  /// Riso pul: sarı kağıt ve mavi baskı.
  static const Color risoYellow = Color(0xFFFFD23F);
  static const Color risoBlue = Color(0xFF2D5BFF);

  /// Kullanıcının metin için seçebileceği renkler (baskıda güvenli tonlar), sırayla.
  static const List<String> textChoices = [
    'ink',
    'card',
    'postalRed',
    'postalBlue',
    'kraft',
    'inkMuted',
  ];

  /// Şablon verisindeki renk adları.
  static const Map<String, Color> byName = {
    'paper': paper,
    'card': card,
    'ink': ink,
    'inkMuted': inkMuted,
    'line': line,
    'postalRed': postalRed,
    'postalBlue': postalBlue,
    'kraft': kraft,
    'night': night,
    'fog': fog,
    'flare': flare,
    'ember': ember,
    'blush': blush,
    'glow': glow,
    'deepBlue': deepBlue,
    'mist': mist,
    'white': white,
    'risoYellow': risoYellow,
    'risoBlue': risoBlue,
  };
}
