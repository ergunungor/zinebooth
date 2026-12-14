import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'app_palette.dart';

/// Tek bir elevation seviyesi: gölgeler ve isteğe bağlı kenar.
@immutable
class AppElevationLevel {
  const AppElevationLevel({
    this.shadows = const [],
    this.side = BorderSide.none,
  });

  final List<BoxShadow> shadows;
  final BorderSide side;
}

/// Arayüz gölgeleri. Gölge rengi mürekkep tonu, spread her zaman 0.
///
/// Yalnızca arayüz içindir: dergi sayfaları gölge kullanmaz, çünkü PDF'te karşılığı yok
/// (DECISIONS.md, karar 2).
@immutable
class AppElevation {
  const AppElevation({required this.e1, required this.e2, required this.e3});

  /// Kart, ekrandaki dergi sayfası.
  final AppElevationLevel e1;

  /// Yüzen buton, sürüklenen sayfa, toast.
  final AppElevationLevel e2;

  /// Sheet, modal (scrim ile birlikte).
  final AppElevationLevel e3;

  static const Color _ink = AppPalette.ink;

  static final AppElevation light = AppElevation(
    e1: AppElevationLevel(
      shadows: [
        BoxShadow(
          color: _ink.withAlpha(0x0F),
          offset: const Offset(0, 1),
          blurRadius: 3,
        ),
        BoxShadow(
          color: _ink.withAlpha(0x0F),
          offset: const Offset(0, 6),
          blurRadius: 16,
        ),
      ],
    ),
    e2: AppElevationLevel(
      shadows: [
        BoxShadow(
          color: _ink.withAlpha(0x1F),
          offset: const Offset(0, 10),
          blurRadius: 28,
        ),
        BoxShadow(
          color: _ink.withAlpha(0x0D),
          offset: const Offset(0, 2),
          blurRadius: 6,
        ),
      ],
    ),
    e3: AppElevationLevel(
      shadows: [
        BoxShadow(
          color: _ink.withAlpha(0x1A),
          offset: const Offset(0, -4),
          blurRadius: 32,
        ),
      ],
    ),
  );
}
