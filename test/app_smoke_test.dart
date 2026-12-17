import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:zine/app/app.dart';
import 'package:zine/core/data/issue_library.dart';
import 'package:zine/core/data/issue_store.dart';
import 'package:zine/core/design_system/foundations/app_icons.dart';
import 'package:zine/features/shared/issue_page_view.dart';

import 'helpers/test_library.dart';

void main() {
  void setUpDevice(WidgetTester tester, String locale) {
    tester.platformDispatcher.localesTestValue = [Locale(locale)];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    // iPhone boyutunda ekran (393 × 852 pt).
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<IssueLibrary> pumpApp(WidgetTester tester, String locale) async {
    setUpDevice(tester, locale);
    final library = (await tester.runAsync(openTestLibrary))!;
    await tester.pumpWidget(ZineApp(library: library));
    await tester.pumpAndSettle();
    return library;
  }

  /// Gerçek dosya işlemlerinin bitmesini bekler (testin sahte saati IO'yu ilerletmez).
  Future<void> waitFor(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(done(), isTrue, reason: 'zaman aşımı');
    await tester.pumpAndSettle();
  }

  Future<void> createIn(
    WidgetTester tester,
    IssueLibrary library,
    String title,
  ) async {
    await tester.runAsync(
      () => library.create(title: title, languageCode: 'tr'),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Türkçe cihazda boş ana sayfa ve sekmeler açılır', (
    tester,
  ) async {
    await pumpApp(tester, 'tr');
    expect(find.text('İlk albümünü oluştur'), findsOneWidget);
    expect(find.text('Yeni albüm'), findsOneWidget);
    for (final tab in ['Ana sayfa', 'Albümler', 'Özelleştir']) {
      expect(find.text(tab), findsWidgets);
    }
  });

  testWidgets('İngilizce cihazda boş ana sayfa açılır', (tester) async {
    await pumpApp(tester, 'en');
    expect(find.text('Start your first album'), findsOneWidget);
    expect(find.text('Custom'), findsWidgets);
  });

  testWidgets('Albümler sekmesi boşken boş durumu gösterir', (tester) async {
    await pumpApp(tester, 'tr');
    await tester.tap(find.text('Albümler').first);
    await tester.pumpAndSettle();
    expect(find.text('Henüz bir albümün yok'), findsOneWidget);
  });

  testWidgets('Ana sayfadan albüm oluşturulur, Devam et kartı görünür', (
    tester,
  ) async {
    final library = await pumpApp(tester, 'tr');

    await tester.tap(find.text('Yeni albüm'));
    await waitFor(tester, () => find.text('Albüm adı').evaluate().isNotEmpty);
    expect(find.text('Sayı numarası otomatik verilir: 01.'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'Lizbon');
    await tester.pump();
    await tester.tap(find.text('Oluştur'));
    await waitFor(tester, () => library.issues.isNotEmpty);

    // Varsayılan tema Hava Postası: albüm 8 sayfayla açılır ve hemen gösterilir.
    await tester.pumpAndSettle();
    expect(library.issues.single.languageCode, 'tr');
    expect(library.issues.single.themeId, 'airmail');
    expect(find.text('Sayı 01 · 8 sayfa'), findsOneWidget);
    expect(find.text('Kapak'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Arka kapak'), 200);

    await tester.tap(find.byIcon(AppIcons.back));
    await tester.pumpAndSettle();
    expect(find.text('DEVAM ET'), findsOneWidget);
    expect(find.text('Lizbon'), findsWidgets);

    // Devam et kartı albümü yeniden açar.
    await tester.tap(find.text('DEVAM ET'));
    await tester.pumpAndSettle();
    expect(find.text('Kapak'), findsOneWidget);
    await tester.tap(find.byIcon(AppIcons.back));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Albümler').first);
    await tester.pumpAndSettle();
    expect(find.text('Sayı 01 · 8 sayfa'), findsOneWidget);
  });

  testWidgets(
    '"+" düğmesi Özelleştir sekmesinden albüm oluşturup Albümler\'e geçer',
    (tester) async {
      final library = await pumpApp(tester, 'tr');
      await createIn(tester, library, 'Porto');

      await tester.tap(find.text('Özelleştir').first);
      await tester.pumpAndSettle();
      // Ana sayfa artık dolu ve Albümler listesi düğmesiz: tek "+" sekme çubuğundaki.
      await tester.tap(find.byIcon(AppIcons.plus));
      await waitFor(tester, () => find.text('Albüm adı').evaluate().isNotEmpty);
      expect(find.text('Sayı numarası otomatik verilir: 02.'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'Lizbon');
      await tester.pump();
      await tester.tap(find.text('Oluştur'));
      await waitFor(tester, () => library.issues.length == 2);
      await tester.pumpAndSettle();

      // Albümler'e geçilir, yeni albüm açılır; geri dönünce ikisi de listede.
      expect(find.text('Sayı 02 · 8 sayfa'), findsOneWidget);
      await tester.tap(find.byIcon(AppIcons.back));
      await tester.pumpAndSettle();
      expect(find.text('Sayı 02 · 8 sayfa'), findsOneWidget);
      expect(find.text('Sayı 01 · 2 sayfa'), findsOneWidget);
    },
  );

  testWidgets('Sekme değişince kaydırma konumu korunur', (tester) async {
    final library = await pumpApp(tester, 'tr');
    for (final t in ['A', 'B', 'C', 'D', 'E', 'F']) {
      await createIn(tester, library, t);
    }
    await tester.tap(find.text('Albümler').first);
    await tester.pumpAndSettle();

    ScrollPosition position() =>
        tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    final offset = position().pixels;
    expect(offset, greaterThan(0));

    await tester.tap(find.text('Ana sayfa').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Albümler').first);
    await tester.pumpAndSettle();
    expect(position().pixels, offset);
  });

  testWidgets('Albüm onayla silinir', (tester) async {
    final library = await pumpApp(tester, 'tr');
    await createIn(tester, library, 'Porto');
    await tester.tap(find.text('Albümler').first);
    await tester.pumpAndSettle();

    expect(find.text('Porto'), findsWidgets);
    await tester.ensureVisible(find.byIcon(AppIcons.more));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(AppIcons.more));
    await tester.pumpAndSettle();
    // Seçenekler: yedekle ya da sil; silme ayrıca onay ister.
    expect(find.text('Yedekle'), findsOneWidget);
    await tester.tap(find.text('Albümü sil'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bu işlem geri alınamaz'), findsOneWidget);

    await tester.tap(find.text('Albümü sil').last);
    await waitFor(tester, () => library.issues.isEmpty);
    expect(find.text('Henüz bir albümün yok'), findsOneWidget);
  });

  testWidgets('Kontrastı artır açıkken cam yerine opak yüzey çizilir', (
    tester,
  ) async {
    await pumpApp(tester, 'tr');
    expect(find.byType(LiquidGlass), findsWidgets);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(highContrast: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpAndSettle();
    expect(find.byType(LiquidGlass), findsNothing);
    expect(find.byType(LiquidGlassLayer), findsNothing);
    expect(find.text('Albümler'), findsOneWidget);
  });

  testWidgets('Kütüphane açılamazsa hata ve "Tekrar dene" gösterilir', (
    tester,
  ) async {
    setUpDevice(tester, 'tr');
    final temp = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('library_test'),
    ))!;
    addTearDown(() => temp.delete(recursive: true));
    var attempts = 0;
    final library = IssueLibrary(
      openStore: () async {
        attempts++;
        if (attempts == 1) throw const FileSystemException('kapalı');
        return IssueStore(Directory('${temp.path}/issues'));
      },
    );
    await tester.runAsync(library.init);
    await tester.pumpWidget(ZineApp(library: library));
    await tester.pumpAndSettle();

    expect(find.text('Albümlerin açılamadı'), findsOneWidget);
    await tester.tap(find.text('Tekrar dene'));
    await waitFor(tester, () => library.status == LibraryStatus.ready);
    expect(find.text('İlk albümünü oluştur'), findsOneWidget);
  });

  testWidgets(
    'Tema seçici: hazır olmayan temalar seçilemez, Sade seçilebilir',
    (tester) async {
      final library = await pumpApp(tester, 'tr');
      await tester.tap(find.text('Yeni albüm'));
      await waitFor(tester, () => find.text('Albüm adı').evaluate().isNotEmpty);
      expect(find.text('Hava Postası'), findsOneWidget);
      expect(find.text('Yakında'), findsOneWidget);

      await tester.tap(find.text('Yaşam'));
      await tester.pump();
      await tester.ensureVisible(find.text('Sade'));
      await tester.tap(find.text('Sade'));
      await tester.pump();
      await tester.enterText(find.byType(EditableText), 'Ev');
      await tester.pump();
      await tester.tap(find.text('Oluştur'));
      await waitFor(tester, () => library.issues.isNotEmpty);
      await tester.pumpAndSettle();
      expect(library.issues.single.themeId, 'classic');
      expect(find.text('Sayı 01 · 2 sayfa'), findsOneWidget);
    },
  );

  testWidgets('Büyük sayfa: kaydırılır, metin düzenlenir, bilet kapatılır', (
    tester,
  ) async {
    final library = await pumpApp(tester, 'tr');
    await tester.runAsync(
      () => library.create(
        title: 'Lizbon',
        languageCode: 'tr',
        themeId: 'airmail',
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('DEVAM ET'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sayfa 2'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 8'), findsOneWidget);

    // Bilet rotası düzenlenir.
    await tester.tap(find.bySemanticsLabel('Metni düzenle, IST → LIS'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'ESB → OPO');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(library.issues.single.pages[1].texts['route'], 'ESB → OPO');

    // Bilet kapatılınca toggles saklanır.
    await tester.tap(find.bySemanticsLabel('Sayfa ayarları'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Yolculuk bileti'));
    await tester.pumpAndSettle();
    expect(library.issues.single.pages[1].toggles['ticket'], isFalse);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 2000);
    await tester.pumpAndSettle();
    expect(find.text('3 / 8'), findsOneWidget);
  });

  testWidgets(
    'Albüme sayfa eklenir; basılı tutup bırakınca silinir, geri alınır',
    (tester) async {
      final library = await pumpApp(tester, 'tr');
      await tester.runAsync(
        () => library.create(
          title: 'Lizbon',
          languageCode: 'tr',
          themeId: 'airmail',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('DEVAM ET'));
      await tester.pumpAndSettle();
      expect(find.text('Sayı 01 · 8 sayfa'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.bySemanticsLabel('Sayfa ekle'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.bySemanticsLabel('Sayfa ekle'));
      await tester.pumpAndSettle();
      expect(find.text('Yeni sayfa boş eklenir'), findsOneWidget);
      await tester.tap(
        find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(IssuePageView),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(library.issues.first.pages.length, 9);

      final page2 = library.issues.first.pages[1].id;
      await tester.fling(
        find.byType(Scrollable).first,
        const Offset(0, 2000),
        3000,
      );
      await tester.pumpAndSettle();
      await tester.longPress(find.text('Sayfa 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
      expect(library.issues.first.pages.length, 8);
      expect(library.issues.first.pages.any((p) => p.id == page2), isFalse);

      await tester.tap(find.text('İptal et'));
      await tester.pumpAndSettle();
      expect(library.issues.first.pages[1].id, page2);
    },
  );
}
