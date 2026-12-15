import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/issue/issue.dart';

/// Fotoğraftaki yüzleri cihazın kendi aracıyla bulur (iOS Vision, Android
/// `FaceDetector`) ve ilk kırpmanın merkezini verir (karar 31). Fotoğraf hiçbir yere
/// gönderilmez. Yüz yoksa ya da algılama çalışmazsa sonuç ortadır.
abstract final class FocusFinder {
  static const MethodChannel channel = MethodChannel('zine/focus');

  static final Map<String, Crop> _cache = {};

  /// [path]: fotoğrafın dosyası. Sonuç, yönü uygulanmış görselde 0–1 arası merkezdir.
  static Future<Crop> cropFor(String path) async {
    final cached = _cache[path];
    if (cached != null) return cached;
    var crop = Crop.centered;
    try {
      final point = await channel.invokeListMethod<double>('faces', path);
      if (point != null && point.length == 2) {
        crop = Crop(
          centerX: point[0].clamp(0.0, 1.0),
          centerY: point[1].clamp(0.0, 1.0),
        );
      }
    } on MissingPluginException {
      // Testlerde ve desteklenmeyen platformlarda kanal yok: ortadan kırp.
    } on PlatformException catch (e) {
      debugPrint('Yüz algılanamadı: ${e.message}');
    }
    return _cache[path] = crop;
  }
}
