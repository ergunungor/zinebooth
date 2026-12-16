import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Yedek dosyası seçme ve "Bununla aç" ile gelen dosyalar (karar 40). Yerel taraf
/// dosyayı uygulamanın geçici klasörüne kopyalar ve yolunu verir.
abstract final class BackupFiles {
  static const MethodChannel _channel = MethodChannel('zine/backup');

  /// Uygulamaya gelen yedek dosyalarının yolları. [listen] bir kez çağrılır.
  static final StreamController<String> _opened = StreamController.broadcast();
  static Stream<String> get opened => _opened.stream;

  static bool _listening = false;

  /// Gelen dosyaları dinlemeye başlar; soğuk açılışta bekleyen dosyayı da alır.
  static Future<void> listen() async {
    if (_listening) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'open') await _takePending();
    });
    await _takePending();
  }

  static Future<void> _takePending() async {
    try {
      final path = await _channel.invokeMethod<String>('pending');
      if (path != null) _opened.add(path);
    } on MissingPluginException {
      // Testlerde ve desteklenmeyen platformlarda kanal yok.
    } on PlatformException catch (e) {
      debugPrint('Yedek dosyası alınamadı: $e');
    }
  }

  /// Dosya seçiciyi açar; seçilen dosyanın yerel kopyasının yolunu, vazgeçilirse null döner.
  static Future<String?> pick() async {
    try {
      return await _channel.invokeMethod<String>('pick');
    } on MissingPluginException {
      return null;
    }
  }
}
