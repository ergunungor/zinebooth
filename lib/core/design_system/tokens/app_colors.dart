import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Arayüz renk token'ları. Marka renkleri [AppPalette]'ten, nötrler buradan gelir.
///
/// Şimdilik yalnızca açık tema var (DECISIONS.md). Yapı `ThemeExtension` olarak kaldı;
/// karanlık mod gelirse buraya bir `dark` örneği eklenir. Dergi sayfaları bu sınıfı değil,
/// her zaman [AppPalette]'i kullanır.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.surfacePressed,
    required this.trackOff,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.border,
    required this.borderControl,
    required this.brand,
    required this.brandPressed,
    required this.brandWash,
    required this.glassPlatter,
    required this.brandText,
    required this.onBrand,
    required this.accent,
    required this.inverseSurface,
    required this.onInverse,
    required this.error,
    required this.onError,
    required this.scrim,
  });

  /// Ekran zemini (kağıt).
  final Color canvas;

  /// Kart ve sheet yüzeyi.
  final Color surface;

  /// Metin alanı zemini, seçili seçenek zemini.
  final Color surfaceMuted;

  /// Dolgusuz bileşenin basılı hâli.
  final Color surfacePressed;

  /// Toggle kapalıyken izi.
  final Color trackOff;

  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;

  /// Ayırıcı ve kart kenarı.
  final Color border;

  /// Kontrol kenarı (metin alanı, ikincil buton); yüzeye karşı en az 3:1.
  final Color borderControl;

  /// Birincil aksiyon dolgusu (posta kırmızısı).
  final Color brand;
  final Color brandPressed;

  /// Marka renginin hafif zemini: seçili sekme, seçili çip.
  final Color brandWash;

  /// Cam sekme çubuğunda seçili sekmenin dinlenen zemini (iOS 27: beyaz camda 231).
  final Color glassPlatter;

  /// Kırmızı metin (dolgusuz buton). [brand]'dan koyu: küçük metinde 4.5:1 için.
  final Color brandText;
  final Color onBrand;

  /// İkincil vurgu (posta mavisi).
  final Color accent;

  /// Koyu dolgu (seçili chip, koyu hap buton).
  final Color inverseSurface;
  final Color onInverse;

  final Color error;
  final Color onError;
  final Color scrim;

  /// Klavye/Switch Control odağı: 2px canvas boşluk + 2px halka.
  Color get focusRing => brandText;

  static const AppColors light = AppColors(
    // Arayüz nötr beyazdır; baskı renkleri AppPalette'te kalır (sayfalar krem).
    canvas: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF7F7F7),
    surfacePressed: Color(0xFFEBEBEB),
    trackOff: Color(0xFFDDDDDD),
    textPrimary: Color(0xFF222222),
    textSecondary: Color(0xFF6A6A6A),
    textDisabled: Color(0xFFB0B0B0),
    border: Color(0xFFEBEBEB),
    borderControl: Color(0xFF8A8A8A),
    brand: AppPalette.postalRed,
    brandPressed: Color(0xFFAD3822),
    brandWash: Color(0x1FC8432B),
    glassPlatter: Color(0x14000000),
    brandText: Color(0xFFAD3822),
    onBrand: Color(0xFFFFFFFF),
    accent: AppPalette.postalBlue,
    inverseSurface: Color(0xFF222222),
    onInverse: Color(0xFFFFFFFF),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    scrim: Color(0x66000000),
  );

  /// Increase Contrast: ikincil metin ve kontrol kenarı koyulaşır.
  static final AppColors lightHighContrast = light.copyWith(
    textSecondary: const Color(0xFF484848),
    borderControl: const Color(0xFF6A6A6A),
  );

  @override
  AppColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceMuted,
    Color? surfacePressed,
    Color? trackOff,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? border,
    Color? borderControl,
    Color? brand,
    Color? brandPressed,
    Color? brandWash,
    Color? glassPlatter,
    Color? brandText,
    Color? onBrand,
    Color? accent,
    Color? inverseSurface,
    Color? onInverse,
    Color? error,
    Color? onError,
    Color? scrim,
  }) {
    return AppColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      surfacePressed: surfacePressed ?? this.surfacePressed,
      trackOff: trackOff ?? this.trackOff,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textDisabled: textDisabled ?? this.textDisabled,
      border: border ?? this.border,
      borderControl: borderControl ?? this.borderControl,
      brand: brand ?? this.brand,
      brandPressed: brandPressed ?? this.brandPressed,
      brandWash: brandWash ?? this.brandWash,
      glassPlatter: glassPlatter ?? this.glassPlatter,
      brandText: brandText ?? this.brandText,
      onBrand: onBrand ?? this.onBrand,
      accent: accent ?? this.accent,
      inverseSurface: inverseSurface ?? this.inverseSurface,
      onInverse: onInverse ?? this.onInverse,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      canvas: l(canvas, other.canvas),
      surface: l(surface, other.surface),
      surfaceMuted: l(surfaceMuted, other.surfaceMuted),
      surfacePressed: l(surfacePressed, other.surfacePressed),
      trackOff: l(trackOff, other.trackOff),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textDisabled: l(textDisabled, other.textDisabled),
      border: l(border, other.border),
      borderControl: l(borderControl, other.borderControl),
      brand: l(brand, other.brand),
      brandPressed: l(brandPressed, other.brandPressed),
      brandWash: l(brandWash, other.brandWash),
      glassPlatter: l(glassPlatter, other.glassPlatter),
      brandText: l(brandText, other.brandText),
      onBrand: l(onBrand, other.onBrand),
      accent: l(accent, other.accent),
      inverseSurface: l(inverseSurface, other.inverseSurface),
      onInverse: l(onInverse, other.onInverse),
      error: l(error, other.error),
      onError: l(onError, other.onError),
      scrim: l(scrim, other.scrim),
    );
  }
}
