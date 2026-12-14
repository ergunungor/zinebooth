import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Titreşim. Ekranlar yalnızca bunu çağırır.
///
/// iOS'ta native kanal (`ios/Runner/AppHapticsChannel.swift`); diğer platformlarda Flutter'ın
/// `HapticFeedback`'ine düşer. Hiçbir koşulda hata fırlatmaz.
abstract final class AppHaptics {
  @visibleForTesting
  static const MethodChannel channel = MethodChannel('zine/haptics');

  /// Seçenek, segment, toggle, şablon seçimi.
  static void selection() => _fire('selection', HapticFeedback.selectionClick);

  /// Fotoğrafın yuvaya oturması, sayfa ekleme.
  static void light() => _fire('light', HapticFeedback.lightImpact);

  /// Sürüklenen sayfanın yerine bırakılması.
  static void medium() => _fire('medium', HapticFeedback.mediumImpact);

  /// Dergi PDF olarak hazır. Android'de mediumImpact.
  static void success() => _fire('success', HapticFeedback.mediumImpact);

  /// Eksik alanla aksiyon. Android'de heavyImpact.
  static void error() => _fire('error', HapticFeedback.heavyImpact);

  static void _fire(String method, Future<void> Function() fallback) {
    final Future<void> call;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      call = channel.invokeMethod<void>(method);
    } else {
      call = fallback();
    }
    call.catchError((Object _) {});
  }
}
