import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/design_system/components/motion/app_stagger_in.dart';
import 'package:zine/core/design_system/components/motion/app_switcher.dart';
import 'package:zine/features/shared/album_cover.dart';

/// Karar 36: Reduce Motion açıkken hareket bileşenleri animasyonsuz çizer.
void main() {
  Widget host(bool reduce, Widget child) => MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Directionality(textDirection: TextDirection.ltr, child: child),
  );

  const box = SizedBox(width: 10, height: 10);

  for (final reduce in [false, true]) {
    final label = reduce ? 'Reduce Motion açık' : 'Reduce Motion kapalı';

    testWidgets('$label: AppStaggerIn', (tester) async {
      await tester.pumpWidget(
        host(reduce, const AppStaggerIn(index: 0, child: box)),
      );
      expect(
        find.descendant(
          of: find.byType(AppStaggerIn),
          matching: find.byType(FadeTransition),
        ),
        reduce ? findsNothing : findsOneWidget,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('$label: AppSwitcher', (tester) async {
      await tester.pumpWidget(host(reduce, const AppSwitcher(child: box)));
      expect(
        find.byType(AnimatedSwitcher),
        reduce ? findsNothing : findsOneWidget,
      );
    });

    testWidgets('$label: AlbumCoverHero', (tester) async {
      await tester.pumpWidget(
        host(reduce, const AlbumCoverHero(issueId: 'a', child: box)),
      );
      expect(find.byType(Hero), reduce ? findsNothing : findsOneWidget);
    });
  }
}
