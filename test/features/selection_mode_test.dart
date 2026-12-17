import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/design_system/foundations/app_theme.dart';
import 'package:zine/features/shared/selection_mode.dart';
import 'package:zine/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'Basılı tutunca seçme modu açılır; dokunmak seçer, kapat temizler',
    (tester) async {
      Set<String>? deleted;
      var opened = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SelectionHost(
              child: Column(
                children: [
                  SelectionHeader(
                    normal: const Text('başlık'),
                    onShare: (_, _) {},
                    onDelete: (_, ids) => deleted = ids,
                  ),
                  for (final id in ['a', 'b', 'c'])
                    SelectableRow(
                      id: id,
                      label: id,
                      child: GestureDetector(
                        onTap: () => opened++,
                        child: SizedBox(height: 60, child: Text('satır $id')),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('satır a'));
      expect(opened, 1);

      await tester.longPress(find.text('satır a'));
      await tester.pumpAndSettle();
      expect(find.text('1 seçili'), findsOneWidget);
      expect(find.text('başlık'), findsNothing);

      // Moddayken dokunmak açmaz, seçer.
      await tester.tap(find.text('satır c'));
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(find.text('2 seçili'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Seçilenleri sil'));
      expect(deleted, {'a', 'c'});

      await tester.tap(find.bySemanticsLabel('Seçimi kapat'));
      await tester.pumpAndSettle();
      expect(find.text('başlık'), findsOneWidget);
    },
  );
}
