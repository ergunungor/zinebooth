import 'package:flutter/widgets.dart';

/// İkon boyutları.
abstract final class AppIconSize {
  /// Caption içinde.
  static const double s16 = 16;

  /// Buton, metin alanı, liste satırı.
  static const double s20 = 20;

  /// Gezinme çubuğu.
  static const double s24 = 24;

  /// Boş durum, uyarı.
  static const double s32 = 32;
}

/// Semantik ikon adları. Ekranlar bu sınıf dışında ikon tanımlamaz.
///
/// Phosphor Regular font dosyası projeye kopyalandı (`assets/fonts/Phosphor-Regular.ttf`,
/// MIT); `phosphor_flutter` paketi eklenmedi. Kod noktaları phosphor_flutter 2.1.0
/// kaynağından alındı; yorumdaki ad Phosphor'daki adıdır. Yeni ikon eklerken kod noktasını
/// aynı kaynaktan doğrula.
///
/// Renk yanındaki metinden miras alınır (`IconTheme`).
abstract final class AppIcons {
  static const String _f = 'PhosphorRegular';

  /// gear
  static const IconData settings = IconData(0xe270, fontFamily: _f);

  /// caretLeft
  static const IconData back = IconData(0xe138, fontFamily: _f);

  /// caretRight
  static const IconData chevronRight = IconData(0xe13a, fontFamily: _f);

  /// x
  static const IconData close = IconData(0xe4f6, fontFamily: _f);

  /// check
  static const IconData check = IconData(0xe182, fontFamily: _f);

  /// plus
  static const IconData plus = IconData(0xe3d4, fontFamily: _f);

  /// minus
  static const IconData minus = IconData(0xe32a, fontFamily: _f);

  /// dotsThree
  static const IconData more = IconData(0xe1fe, fontFamily: _f);

  /// magnifyingGlass
  static const IconData search = IconData(0xe30c, fontFamily: _f);

  /// export
  static const IconData share = IconData(0xeaf0, fontFamily: _f);

  /// pencilSimple
  static const IconData edit = IconData(0xe3b4, fontFamily: _f);

  /// copy
  static const IconData copy = IconData(0xe1ca, fontFamily: _f);

  /// trash
  static const IconData trash = IconData(0xe4a6, fontFamily: _f);

  /// camera
  static const IconData camera = IconData(0xe10e, fontFamily: _f);

  /// image
  static const IconData image = IconData(0xe2ca, fontFamily: _f);

  /// images
  static const IconData images = IconData(0xe836, fontFamily: _f);

  /// textT
  static const IconData text = IconData(0xe48a, fontFamily: _f);

  /// filePdf
  static const IconData pdf = IconData(0xe702, fontFamily: _f);

  /// printer
  static const IconData printer = IconData(0xe3dc, fontFamily: _f);

  /// bookOpen
  static const IconData issue = IconData(0xe0e6, fontFamily: _f);

  /// warning
  static const IconData warning = IconData(0xe4e0, fontFamily: _f);

  /// info
  static const IconData info = IconData(0xe2ce, fontFamily: _f);

  /// Ana sayfa sekmesi.
  static const IconData home = IconData(0xe2c2, fontFamily: _f);

  /// Albümler sekmesi (açık kitap).
  static const IconData albums = IconData(0xe0e6, fontFamily: _f);

  /// Özelleştir sekmesi.
  static const IconData customize = IconData(0xe6c8, fontFamily: _f);

  /// Tekrar dene.
  static const IconData retry = IconData(0xe036, fontFamily: _f);
}
