import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/design_system/components/buttons/app_button.dart';
import 'package:zine/core/design_system/components/buttons/app_icon_button.dart';
import 'package:zine/core/design_system/components/feedback/app_swipe_to_delete.dart';
import 'package:zine/core/design_system/foundations/app_icons.dart';
import 'package:zine/core/design_system/foundations/app_theme.dart';
import 'package:zine/l10n/app_localizations.dart';

Widget _host(Widget child, {double textScale = 1}) {
  return MaterialApp(
    theme: AppTheme.light,
    locale: const Locale('tr'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('Küçük buton ve ikon buton en az 44×44 dokunma alanı verir', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton.primary(
              key: const Key('small'),
              label: 'Ekle',
              size: AppButtonSize.small,
              onPressed: () {},
            ),
            AppIconButton.plain(
              key: const Key('icon'),
              icon: AppIcons.plus,
              semanticLabel: 'Ekle',
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    for (final key in ['small', 'icon']) {
      final size = tester.getSize(find.byKey(Key(key)));
      expect(size.height, greaterThanOrEqualTo(44), reason: key);
      expect(size.width, greaterThanOrEqualTo(44), reason: key);
    }
  });

  testWidgets('Buton etiketini VoiceOver\'a verir', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(AppButton.primary(label: 'Albüme ekle', onPressed: () {})),
    );
    expect(
      tester.getSemantics(find.byType(AppButton)),
      matchesSemantics(
        label: 'Albüme ekle',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  for (final accept in [true, false]) {
    testWidgets(
      'Kaydırarak silme: ${accept ? 'onaylanınca satır hemen kalkar' : 'vazgeçilince yerine döner'}',
      (tester) async {
        final items = ['a', 'b'];
        await tester.pumpWidget(
          _host(
            StatefulBuilder(
              builder: (context, setState) => ListView(
                children: [
                  for (final id in items)
                    AppSwipeToDelete(
                      key: ValueKey('swipe-$id'),
                      label: 'Sil',
                      confirm: () => AppSwipeToDelete.confirmSheet(
                        context,
                        title: 'Sil',
                        body: 'Emin misin?',
                        cancelLabel: 'Vazgeç',
                      ),
                      onDelete: () => setState(() => items.remove(id)),
                      child: SizedBox(height: 60, child: Text('satır $id')),
                    ),
                ],
              ),
            ),
          ),
        );
        await tester.drag(find.text('satır a'), const Offset(-600, 0));
        await tester.pumpAndSettle();
        expect(find.text('Emin misin?'), findsOneWidget);
        await tester.tap(find.text(accept ? 'Sil' : 'Vazgeç').last);
        await tester.pumpAndSettle();
        expect(find.text('satır a'), accept ? findsNothing : findsOneWidget);
        expect(items, accept ? ['b'] : ['a', 'b']);
      },
    );
  }
}
