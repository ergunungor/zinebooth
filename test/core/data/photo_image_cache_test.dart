import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/photo_image_cache.dart';

void main() {
  const path = 'test/fixtures/exif_lisbon.jpg'; // 64×48

  testWidgets('önizleme çözülür ve uzun kenar sınıra küçülür', (tester) async {
    final cache = PhotoImageCache(maxLongSide: 32);
    final image = await tester.runAsync(
      () => cache.load('a', File(path)).timeout(const Duration(seconds: 5)),
    );
    expect(image!.width, 32);
    expect(image.height, 24);
    expect(cache.peek('a'), same(image));
  });

  testWidgets('küçük görsel büyütülmez', (tester) async {
    final image = await tester.runAsync(
      () => PhotoImageCache()
          .load('b', File(path))
          .timeout(const Duration(seconds: 5)),
    );
    expect(image!.width, 64);
    expect(image.height, 48);
  });
}
