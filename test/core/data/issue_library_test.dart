import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/issue_library.dart';
import 'package:zine/core/data/issue_store.dart';
import 'package:zine/core/domain/issue/issue.dart';

import '../../helpers/test_library.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Açılış: boş depo, şablonlar yüklü', () async {
    final library = await openTestLibrary();
    expect(library.status, LibraryStatus.ready);
    expect(library.issues, isEmpty);
    expect(library.catalog['cover'], isNotNull);
  });

  test(
    'Yeni dergi kapak ve arka kapakla başlar, numara artar, kaydedilir',
    () async {
      final library = await openTestLibrary();
      final first = await library.create(
        title: '  Lizbon ',
        languageCode: 'tr',
      );
      final second = await library.create(title: 'Porto', languageCode: 'tr');

      expect(first.title, 'Lizbon');
      expect(first.number, 1);
      expect(second.number, 2);
      expect(first.pages.map((p) => p.templateId), ['cover', 'back_simple']);
      expect(library.issues.map((i) => i.title), ['Porto', 'Lizbon']);
      expect(await library.store.load(first.id), first);
    },
  );

  test('Değişiklik hemen listede, kısa gecikmeyle diskte', () async {
    final library = await openTestLibrary(
      saveDelay: const Duration(milliseconds: 50),
    );
    final issue = await library.create(title: 'Lizbon', languageCode: 'tr');
    await library.create(title: 'Porto', languageCode: 'tr');

    library.update(issue.copyWith(title: 'Lisboa'));
    expect(library.issues.first.title, 'Lisboa', reason: 'en üste çıkar');
    expect((await library.store.load(issue.id)).title, 'Lizbon');

    await library.flush();
    final saved = await library.store.load(issue.id);
    expect(saved.title, 'Lisboa');
    expect(saved.updatedAt.isAfter(issue.updatedAt), isTrue);
  });

  test('Art arda değişikliklerde son hâl yazılır', () async {
    final library = await openTestLibrary();
    final issue = await library.create(title: 'A', languageCode: 'tr');
    for (final t in ['B', 'C', 'D']) {
      library.update(library.byId(issue.id)!.copyWith(title: t));
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await library.flush();
    expect((await library.store.load(issue.id)).title, 'D');
  });

  test(
    'Silme listeden ve diskten kaldırır; bekleyen kayıt geri getirmez',
    () async {
      final library = await openTestLibrary(
        saveDelay: const Duration(milliseconds: 30),
      );
      final issue = await library.create(title: 'Lizbon', languageCode: 'tr');
      library.update(issue.copyWith(title: 'Lisboa'));
      await library.delete(issue.id);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(library.issues, isEmpty);
      expect(library.byId(issue.id), isNull);
      expect((await library.store.list()).issues, isEmpty);
    },
  );

  test(
    'Hava Postası albümü temanın 8 sayfasıyla açılır ve teması saklanır',
    () async {
      final library = await openTestLibrary();
      final issue = await library.create(
        title: 'Lizbon',
        languageCode: 'tr',
        themeId: 'airmail',
      );
      expect(issue.themeId, 'airmail');
      expect(
        issue.pages.map((p) => p.templateId),
        library.catalog.theme('airmail')!.startPages,
      );
      expect((await library.store.load(issue.id)).themeId, 'airmail');

      final classic = await library.create(title: 'B', languageCode: 'tr');
      expect(classic.themeId, 'classic');
      expect(classic.pages.map((p) => p.templateId), ['cover', 'back_simple']);
    },
  );

  test('Sıradaki sayı numarası bellekteki listeden gelir', () async {
    final library = await openTestLibrary();
    expect(library.nextIssueNumber, 1);
    await library.create(title: 'A', languageCode: 'tr');
    await library.create(title: 'B', languageCode: 'tr');
    expect(library.nextIssueNumber, 3);
  });

  test('Açılamayan kütüphane tekrar denenebilir', () async {
    final temp = await Directory.systemTemp.createTemp('library_test');
    addTearDown(() => temp.delete(recursive: true));
    var attempts = 0;
    final library = IssueLibrary(
      openStore: () async {
        attempts++;
        if (attempts == 1) throw const FileSystemException('kapalı');
        return IssueStore(Directory('${temp.path}/issues'));
      },
    );
    final statuses = <LibraryStatus>[];
    library.addListener(() => statuses.add(library.status));

    await library.init();
    expect(library.status, LibraryStatus.failed);

    await library.init();
    expect(library.status, LibraryStatus.ready);
    expect(statuses, [
      LibraryStatus.failed,
      LibraryStatus.loading,
      LibraryStatus.ready,
    ]);
  });

  test(
    'Kaydedilemeyen değişiklik bildirilir, tekrar denenince yazılır',
    () async {
      final library = await openTestLibrary();
      final issue = await library.create(title: 'Lizbon', languageCode: 'tr');

      // Derginin klasörünü bir dosyayla değiştir: yazma başarısız olur.
      final dir = library.store.issueDir(issue.id);
      await dir.delete(recursive: true);
      final blocker = await File(dir.path).create();

      library.update(issue.copyWith(title: 'Lisboa'));
      await library.flush();
      expect(library.saveError, isNotNull);

      await blocker.delete();
      await library.retrySaves();
      expect(library.saveError, isNull);
      expect((await library.store.load(issue.id)).title, 'Lisboa');
    },
  );

  test('Oluşturulamayan dergi listeye girmez, hata bildirilir', () async {
    final library = await openTestLibrary();
    final root = library.store.root;
    if (root.existsSync()) await root.delete(recursive: true);
    final blocker = await File(root.path).create(recursive: true);

    await expectLater(
      library.create(title: 'Porto', languageCode: 'tr'),
      throwsA(anything),
    );
    expect(library.issues, isEmpty);
    expect(library.saveError, isNotNull);

    // Bekleyen kayıt yok: tekrar dene yalnızca hatayı temizler.
    await blocker.delete();
    await library.retrySaves();
    expect(library.saveError, isNull);
  });

  test('Yeni dergide sayfa kimlikleri benzersiz', () async {
    final library = await openTestLibrary();
    final issue = await library.create(title: 'Lizbon', languageCode: 'en');
    expect(issue.languageCode, 'en');
    expect(issue.pages.map((p) => p.id).toSet(), hasLength(2));
    expect(issue.pages.every((p) => p.photos.isEmpty), isTrue);
    expect(issue.photos, isEmpty);
    expect(issue.pages.first, isA<IssuePage>());
  });
}
