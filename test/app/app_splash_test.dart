import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zine/app/app_splash.dart';

import '../helpers/test_library.dart';

/// Karar 37: açılış animasyonu kütüphane hazır olunca biter ve uygulamayı bırakır.
void main() {
  Future<void> pumpSplash(WidgetTester tester, {required bool reduce}) async {
    final library = await tester.runAsync(openTestLibrary);
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: AppSplash(library: library!, child: const Text('app')),
        ),
      ),
    );
  }

  bool covered(WidgetTester tester) => find
      .ancestor(of: find.text('app'), matching: find.byType(AbsorbPointer))
      .evaluate()
      .any((e) => (e.widget as AbsorbPointer).absorbing);

  testWidgets('Animasyon bitince uygulama açılır', (tester) async {
    await pumpSplash(tester, reduce: false);
    expect(covered(tester), isTrue);
    await tester.pump(const Duration(milliseconds: 1500));
    expect(covered(tester), isTrue);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(covered(tester), isFalse);
  });

  testWidgets('Reduce Motion: logo kısa süre kalır, animasyon yok', (
    tester,
  ) async {
    await pumpSplash(tester, reduce: true);
    expect(covered(tester), isTrue);
    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(covered(tester), isFalse);
  });
}
