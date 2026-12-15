import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

/// Ekran önizlemeleri: orijinal JPEG, uzun kenarı [maxLongSide] piksele küçültülerek
/// çözülür ve bellekte tutulur (DECISIONS.md, karar 17). PDF her zaman orijinali kullanır.
///
/// Son kullanılanlar tutulur; toplam [maxBytes]'ı aşınca en eski görsel bırakılır. Bırakılan
/// görsel `dispose` edilmez (hâlâ çiziliyor olabilir), referansı kalmayınca serbest kalır.
class PhotoImageCache {
  PhotoImageCache({this.maxLongSide = 1200, this.maxBytes = 160 << 20});

  /// Tam sayfa fotoğraf ekranda ~1000 piksel genişliğinde; biraz pay bırakılır.
  final int maxLongSide;
  final int maxBytes;

  final LinkedHashMap<String, ui.Image> _images = LinkedHashMap();
  final Map<String, Future<ui.Image>> _pending = {};
  int _bytes = 0;

  /// Bellekteyse hemen döner.
  ui.Image? peek(String key) {
    final image = _images.remove(key);
    if (image != null) _images[key] = image; // son kullanılan sona
    return image;
  }

  /// [file]'ı çözer; aynı anahtar için süren çözümü paylaşır.
  Future<ui.Image> load(String key, File file) {
    final cached = peek(key);
    if (cached != null) return Future.value(cached);
    return _pending[key] ??= _decode(file.path)
        .then((image) {
          _images[key] = image;
          _bytes += _size(image);
          _trim();
          return image;
        })
        // Gövde blok olmalı: `=> _pending.remove(key)` bu future'ın kendisini döndürür,
        // whenComplete de onu bekler ve future hiç tamamlanmaz.
        .whenComplete(() {
          _pending.remove(key);
        });
  }

  /// Başka bir görselden türetilen görsel (ör. işlenmiş fotoğraf); aynı anahtar için
  /// süren üretimi paylaşır.
  Future<ui.Image> derive(String key, Future<ui.Image> Function() make) {
    final cached = peek(key);
    if (cached != null) return Future.value(cached);
    return _pending[key] ??= make()
        .then((image) {
          _images[key] = image;
          _bytes += _size(image);
          _trim();
          return image;
        })
        .whenComplete(() {
          _pending.remove(key);
        });
  }

  /// Fotoğraf silinince ya da değişince.
  void evict(String key) {
    final image = _images.remove(key);
    if (image != null) _bytes -= _size(image);
  }

  /// Bir derginin bütün görselleri (dergi silinince).
  void evictPrefix(String prefix) {
    for (final key
        in _images.keys.where((k) => k.startsWith(prefix)).toList()) {
      evict(key);
    }
  }

  void _trim() {
    while (_bytes > maxBytes && _images.length > 1) {
      evict(_images.keys.first);
    }
  }

  static int _size(ui.Image i) => i.width * i.height * 4;

  Future<ui.Image> _decode(String path) async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(path);
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      final w = descriptor.width, h = descriptor.height;
      final scale = math.min(1.0, maxLongSide / math.max(w, h));
      // Yalnızca bir kenar verilir; oran korunur. JPEG küçültülerek çözülür.
      final codec = await descriptor.instantiateCodec(
        targetWidth: w >= h ? (w * scale).round() : null,
        targetHeight: h > w ? (h * scale).round() : null,
      );
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor.dispose();
      buffer.dispose();
    }
  }
}
