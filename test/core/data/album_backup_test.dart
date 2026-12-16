import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/backup/album_backup.dart';
import 'package:zine/core/domain/issue/issue.dart';

import '../../helpers/test_library.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Yedek geri yüklenince albüm aynı içerikle, yeni kimlikle gelir',
    () async {
      final library = await openTestLibrary();
      final original = await library.create(
        title: 'Lizbon',
        languageCode: 'tr',
        themeId: 'seasons',
      );
      // Albüme bir fotoğraf ve önizleme dosyası koy.
      final photos = Directory(
        '${library.store.issueDir(original.id).path}/photos',
      )..createSync(recursive: true);
      final bytes = List<int>.generate(5000, (i) => i % 251);
      File('${photos.path}/p1.jpg').writeAsBytesSync(bytes);
      File('${photos.path}/p1_s.jpg').writeAsBytesSync([1, 2, 3]);
      const asset = PhotoAsset(
        id: 'p1',
        fileName: 'p1.jpg',
        previewFileName: 'p1_s.jpg',
        widthPx: 4000,
        heightPx: 3000,
      );
      final pages = [...original.pages];
      pages[2] = pages[2].copyWith(
        photos: {'a': const PhotoFill(photoId: 'p1')},
        texts: {'title': 'Merhaba'},
      );
      library.update(original.copyWith(pages: pages, photos: {'p1': asset}));

      final temp = await Directory.systemTemp.createTemp('backup_test');
      addTearDown(() => temp.delete(recursive: true));
      final file = await library.exportBackup(
        original.id,
        File('${temp.path}/Lizbon.${AlbumBackup.extension}'),
      );
      expect(file.existsSync(), isTrue);

      final restored = await library.importBackup(file);
      final saved = library.byId(original.id)!;
      expect(restored.id, isNot(saved.id));
      expect(restored.title, saved.title);
      expect(restored.number, saved.number);
      expect(
        restored.pages.map((p) => p.toJson()),
        saved.pages.map((p) => p.toJson()),
      );
      expect(restored.photos, saved.photos);
      expect(library.issues.where((i) => i.title == 'Lizbon'), hasLength(2));
      expect(await library.store.load(restored.id), restored);

      final copied = Directory(
        '${library.store.issueDir(restored.id).path}/photos',
      );
      expect(File('${copied.path}/p1.jpg').readAsBytesSync(), bytes);
      expect(File('${copied.path}/p1_s.jpg').existsSync(), isTrue);
    },
  );

  test('Yedek olmayan dosya reddedilir, depoda iz kalmaz', () async {
    final library = await openTestLibrary();
    await library.create(title: 'A', languageCode: 'tr');
    final temp = await Directory.systemTemp.createTemp('backup_test');
    addTearDown(() => temp.delete(recursive: true));
    final bogus = File('${temp.path}/x.${AlbumBackup.extension}')
      ..writeAsStringSync('zip değil');

    await expectLater(
      library.importBackup(bogus),
      throwsA(isA<BackupFormatException>()),
    );
    expect(library.issues, hasLength(1));
    final folders = library.store.root
        .listSync()
        .whereType<Directory>()
        .toList();
    expect(folders, hasLength(1), reason: 'geçici klasör silinir');
  });
}
