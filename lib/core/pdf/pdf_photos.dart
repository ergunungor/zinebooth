import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:pdf/pdf.dart';

import '../domain/issue/issue.dart';
import '../page_engine/draw_list.dart';
import '../photos/photo_treatment.dart';

/// Fotoğrafın kısa kenarını [shortSide] piksele indirip JPEG döndürür; EXIF yönü
/// uygulanmış olmalı. null: küçültülemedi (orijinal gömülür).
typedef JpegShrinker = Future<Uint8List?> Function(String path, int shortSide);

/// PDF'e gömülecek fotoğraflar (karar 27, 3B): her fotoğraf, basıldığı en büyük boyuta
/// göre 300 dpi'ye küçültülür; zaten küçükse orijinal JPEG yeniden kodlanmadan girer.
abstract final class PdfPhotos {
  /// Baskı çözünürlüğü.
  static const int dpi = 300;

  /// Küçültmede JPEG kalitesi; baskıda fark edilmeyecek kadar yüksek.
  static const int quality = 92;

  static const double _mmPerInch = 25.4;

  /// Her fotoğrafın gereken kısa kenarı (piksel). Bir fotoğraf birden çok yerde basılıyorsa
  /// en büyüğü alınır. Orijinalden büyük çıkan değer orijinalin kısa kenarına iner.
  static Map<String, int> shortSides(
    Iterable<DrawList> pages,
    Map<String, PhotoAsset> photos,
  ) {
    final out = <String, int>{};
    for (final op in pages.expand((p) => p.flattened)) {
      if (op is! ImageOp || !op.printable) continue;
      final a = photos[op.photoId];
      if (a == null || a.widthPx <= 0 || a.heightPx <= 0) continue;
      // Görsel dest alanını doldurur; iki eksenden büyük olanı ölçek belirler.
      final scale = math.max(
        _px(op.dest.width) / a.widthPx,
        _px(op.dest.height) / a.heightPx,
      );
      final short = math.min(a.widthPx, a.heightPx);
      final need = math.min(short, (scale * short).ceil());
      // İşlenmiş fotoğraf ayrı görsel olarak gömülür (karar 34).
      out[op.imageKey] = math.max(out[op.imageKey] ?? 0, need);
    }
    return out;
  }

  static double _px(double mm) => mm / _mmPerInch * dpi;

  /// Fotoğrafları belgeye ekler. Sırayla işlenir: bellekte aynı anda tek fotoğraf.
  /// Dosyası okunamayan fotoğraf atlanır (yuva boş görünür).
  static Future<Map<String, PdfImage>> embed(
    PdfDocument document, {
    required Map<String, int> shortSides,
    required Map<String, PhotoAsset> photos,
    required String Function(PhotoAsset) pathOf,
    required Future<Uint8List?> Function(String path) read,
    JpegShrinker shrink = shrinkJpeg,
  }) async {
    final out = <String, PdfImage>{};
    for (final MapEntry(key: key, value: side) in shortSides.entries) {
      final (id, treatment) = _parse(key);
      final asset = photos[id];
      if (asset == null) continue;
      final path = pathOf(asset);
      final original = math.min(asset.widthPx, asset.heightPx);
      final bytes =
          (side < original ? await shrink(path, side) : null) ??
          await read(path);
      if (bytes == null) continue;
      if (treatment != PhotoTreatment.none) {
        final (rgba, w, h) = await PhotoTreatments.encoded(bytes, treatment);
        // İşlenmiş görsel her zaman opak; saydamlık maskesi gömülmez, RGB gider.
        final rgb = Uint8List(w * h * 3);
        for (var i = 0, j = 0; j < rgb.length; i += 4, j += 3) {
          rgb[j] = rgba[i];
          rgb[j + 1] = rgba[i + 1];
          rgb[j + 2] = rgba[i + 2];
        }
        out[key] = PdfImage(
          document,
          image: rgb,
          width: w,
          height: h,
          alpha: false,
        );
        continue;
      }
      // Orijinalde EXIF yönü pdf paketi tarafından uygulanır; küçültülmüş görselde yön
      // zaten piksellere işlenmiş ve EXIF yok.
      out[key] = PdfImage.jpeg(document, image: bytes);
    }
    return out;
  }

  /// `kimlik@işlem` anahtarını ayırır ([ImageOp.imageKey]).
  static (String, PhotoTreatment) _parse(String key) {
    final at = key.lastIndexOf('@');
    if (at < 0) return (key, PhotoTreatment.none);
    final t = PhotoTreatment.values
        .where((v) => v.name == key.substring(at + 1))
        .firstOrNull;
    return t == null ? (key, PhotoTreatment.none) : (key.substring(0, at), t);
  }

  /// Telefonun JPEG kodlayıcısıyla küçültür. Kare sınır verilince iki platform da kısa
  /// kenarı [shortSide]'a indirir ve büyütmez.
  static Future<Uint8List?> shrinkJpeg(String path, int shortSide) =>
      FlutterImageCompress.compressWithFile(
        path,
        minWidth: shortSide,
        minHeight: shortSide,
        quality: quality,
      );
}
