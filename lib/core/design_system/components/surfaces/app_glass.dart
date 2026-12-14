import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../../foundations/context_extensions.dart';
import '../../tokens/app_radius.dart';

/// Liquid glass'ın tek kaynağı (DECISIONS.md, karar 20).
///
/// Cam yalnızca içeriğin üstünde yüzen öğelerde kullanılır (sekme kapsülü, "+" butonu).
/// Aynı anda görünen bütün cam şekilleri tek bir [AppGlassLayer] altında olmalı: her
/// katman arka planı yeniden örnekler, pahalı olan budur.
///
/// Erişilebilirlik: Flutter, iOS'un "Saydamlığı Azalt" ayarını bildirmiyor. "Kontrastı
/// Artır" açıkken cam yerine opak yüzey çizilir. Flutter GPU olmayan yerlerde paket
/// kendisi bulanıklık tabanlı yedeğe (FakeGlass) geçer.
class AppGlassLayer extends StatelessWidget {
  const AppGlassLayer({super.key, required this.child});

  final Widget child;

  /// "Liquid Glass" kaydırıcısı: 0 berrak, 1 renkli. Krem zeminde etiketler okunsun
  /// diye ortada.
  static const double _tintAmount = 0.5;

  /// Cam yerine opak yüzey çizilecek mi?
  static bool opaqueOf(BuildContext context) =>
      MediaQuery.highContrastOf(context);

  @override
  Widget build(BuildContext context) {
    if (opaqueOf(context)) return child;
    return LiquidGlassLayer(
      settings: LiquidGlassSettings.ios27RegularLight(tintAmount: _tintAmount),
      defaultAppearance: const LiquidGlassAppearance.ios27RegularLight(),
      child: child,
    );
  }
}

/// Yan yana cam şekillerini birbirine yaklaşınca damla gibi birleştirir
/// ([AppGlass.grouped] olanlar). [AppGlassLayer] altında kullanılır.
class AppGlassGroup extends StatelessWidget {
  const AppGlassGroup({super.key, required this.child});

  final Widget child;

  /// Şekiller bu mesafeden (pt) yakınsa birleşir. Dinlenirken aradaki boşluktan küçük:
  /// yalnızca çekilip yaklaştırılınca birleşirler.
  static const double blend = 5;

  @override
  Widget build(BuildContext context) {
    if (AppGlassLayer.opaqueOf(context)) return child;
    return LiquidGlassBlendGroup(blend: blend, child: child);
  }
}

/// Tek bir cam şekli. [AppGlassLayer] altında kullanılır.
class AppGlass extends StatelessWidget {
  /// Yatay kapsül; köşe yarıçapı yüksekliğin yarısı.
  const AppGlass.capsule({
    super.key,
    required this.height,
    required this.child,
    this.tint,
    this.grouped = false,
  }) : _oval = false;

  /// Daire; [height] çaptır.
  const AppGlass.circle({
    super.key,
    required this.height,
    required this.child,
    this.tint,
    this.grouped = false,
  }) : _oval = true;

  final double height;
  final Widget child;

  /// Renkli cam (ör. marka rengi "+" butonu). Null: nötr cam.
  final Color? tint;

  /// [AppGlassGroup] içindeki komşu şekillerle birleşir.
  final bool grouped;

  final bool _oval;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sized = SizedBox(
      height: height,
      width: _oval ? height : null,
      child: child,
    );

    if (AppGlassLayer.opaqueOf(context)) {
      final side = BorderSide(color: c.borderControl);
      return DecoratedBox(
        decoration: _oval
            ? AppRadius.circle(color: tint ?? c.surface, side: side)
            : AppRadius.decoration(
                radius: height / 2,
                color: tint ?? c.surface,
                side: side,
              ),
        child: sized,
      );
    }

    final shape = _oval
        ? const LiquidOval()
        : LiquidRoundedSuperellipse(borderRadius: height / 2);
    final appearance = tint == null
        ? null
        : LiquidGlassAppearance.ios27RegularLight(tint: tint!);
    final shadows = context.elevation.e2.shadows;
    if (grouped) {
      return LiquidGlass.grouped(
        shape: shape,
        appearance: appearance,
        shadows: shadows,
        child: sized,
      );
    }
    return LiquidGlass(
      shape: shape,
      appearance: appearance,
      shadows: shadows,
      child: sized,
    );
  }
}
