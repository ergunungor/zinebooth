import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/page_engine/draw_list.dart';
import 'package:zine/core/photos/photo_treatment.dart';

Uint8List _solid(int w, int h, int r, int g, int b) {
  final out = Uint8List(w * h * 4);
  for (var i = 0; i < out.length; i += 4) {
    out
      ..[i] = r
      ..[i + 1] = g
      ..[i + 2] = b
      ..[i + 3] = 255;
  }
  return out;
}

void main() {
  test('none kaynağı aynen döndürür', () {
    final src = _solid(4, 4, 10, 20, 30);
    expect(
      identical(PhotoTreatments.apply(src, 4, 4, PhotoTreatment.none), src),
      isTrue,
    );
  });

  test('mono gri yapar ve kaynağı değiştirmez', () {
    final src = _solid(4, 4, 200, 40, 40);
    final out = PhotoTreatments.apply(src, 4, 4, PhotoTreatment.mono);
    expect(out[0], out[1]);
    expect(out[1], out[2]);
    expect(src[0], 200);
  });

  test('halftone: beyaz kâğıt, siyah mürekkep kaplı', () {
    final white = PhotoTreatments.apply(
      _solid(90, 90, 255, 255, 255),
      90,
      90,
      PhotoTreatment.halftone,
    );
    final black = PhotoTreatments.apply(
      _solid(90, 90, 0, 0, 0),
      90,
      90,
      PhotoTreatment.halftone,
    );
    double mean(Uint8List p) {
      var s = 0;
      for (var i = 0; i < p.length; i += 4) {
        s += p[i];
      }
      return s / (p.length / 4);
    }

    expect(mean(white), greaterThan(200));
    expect(mean(black), lessThan(60));
  });

  test('riso: koyu piksel mavi ağırlıklı, açık piksel kâğıt', () {
    final dark = PhotoTreatments.apply(
      _solid(20, 20, 0, 0, 0),
      20,
      20,
      PhotoTreatment.riso,
    );
    final light = PhotoTreatments.apply(
      _solid(20, 20, 255, 255, 255),
      20,
      20,
      PhotoTreatment.riso,
    );
    expect(dark[2], greaterThan(dark[1]));
    expect(light[0], greaterThan(240));
    expect(light.length, 20 * 20 * 4);
  });

  test('imageKey işlemi anahtara katar', () {
    expect(ImageOp.imageKeyFor('p1', PhotoTreatment.none), 'p1');
    expect(ImageOp.imageKeyFor('p1', PhotoTreatment.mono), 'p1@mono');
  });
}
