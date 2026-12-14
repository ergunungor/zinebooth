import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/issue_store.dart';
import 'package:zine/core/domain/issue/issue.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;
  late IssueStore store;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('issue_store_test');
    store = IssueStore(Directory('${temp.path}/issues'));
  });

  tearDown(() => temp.delete(recursive: true));

  Issue issue(String id, int number, {DateTime? updatedAt}) => Issue(
    id: id,
    title: 'Dergi $number',
    number: number,
    languageCode: 'tr',
    createdAt: DateTime.utc(2026, 9, 1),
    updatedAt: updatedAt ?? DateTime.utc(2026, 9, number),
    pages: const [IssuePage(id: 'p1', templateId: 'cover')],
  );

  test('Kaydedilen dergi aynen geri okunur', () async {
    final a = issue('a1', 1);
    await store.save(a);
    expect(await store.load('a1'), a);
  });

  test('İkinci kayıt öncekinin yerine geçer, geçici dosya kalmaz', () async {
    await store.save(issue('a1', 1));
    final updated = issue('a1', 1).copyWith(title: 'Lizbon');
    await store.save(updated);
    expect((await store.load('a1')).title, 'Lizbon');
    final files = store
        .issueDir('a1')
        .listSync()
        .map((e) => e.uri.pathSegments.last);
    expect(files, ['issue.json']);
  });

  test('Yarım kalmış yazma eski veriyi bozmaz', () async {
    await store.save(issue('a1', 1));
    // Kesilen bir kaydın bıraktığı yarım geçici dosya.
    File('${store.issueDir('a1').path}/issue.json.tmp')
        .writeAsStringSync('{"id": "a1", "ti');
    expect((await store.load('a1')).title, 'Dergi 1');
    final listing = await store.list();
    expect(listing.issues, hasLength(1));
    expect(listing.failures, isEmpty);
  });

  test(
    'Liste son düzenlenen önce; bozuk dergi diğerlerini engellemez',
    () async {
      await store.save(issue('a1', 1));
      await store.save(issue('b2', 2));
      await store.save(issue('c3', 3, updatedAt: DateTime.utc(2026, 8, 1)));
      Directory('${store.root.path}/bad').createSync();
      File('${store.root.path}/bad/issue.json').writeAsStringSync('{bozuk');
      // Hiç kaydedilmemiş klasör sessizce atlanır.
      Directory('${store.root.path}/empty/photos').createSync(recursive: true);

      final listing = await store.list();
      expect(listing.issues.map((i) => i.id), ['b2', 'a1', 'c3']);
      expect(listing.failures.single.folder, 'bad');
    },
  );

  test('Klasör yoksa liste boş', () async {
    final listing = await store.list();
    expect(listing.issues, isEmpty);
    expect(await store.nextIssueNumber(), 1);
  });

  test('Sıradaki sayı numarası en büyüğün bir fazlası', () async {
    await store.save(issue('a1', 1));
    await store.save(issue('b2', 7));
    expect(await store.nextIssueNumber(), 8);
  });

  test('Silme klasörü fotoğraflarıyla kaldırır', () async {
    await store.save(issue('a1', 1));
    await store.importPhoto('a1', 'test/fixtures/exif_lisbon.jpg');
    await store.delete('a1');
    expect(store.issueDir('a1').existsSync(), isFalse);
    await store.delete('a1'); // ikinci kez hata vermez
  });

  test('Geçersiz kimlik klasör dışına çıkamaz', () {
    expect(() => store.issueDir('../x'), throwsArgumentError);
  });

  group('Fotoğraf ekleme', () {
    test('Kopyalar; tarih, konum ve ölçü okunur', () async {
      final p = await store.importPhoto('a1', 'test/fixtures/exif_lisbon.jpg');
      expect(p.fileName, '${p.id}.jpg');
      expect(p.previewFileName, isNull);
      expect((p.widthPx, p.heightPx), (64, 48));
      expect(p.takenAt, DateTime(2026, 9, 14, 23, 32, 5));
      expect(p.location!.latitude, closeTo(38.7077, 1e-4));
      expect(
        store.photoFile('a1', p).readAsBytesSync(),
        File('test/fixtures/exif_lisbon.jpg').readAsBytesSync(),
      );
    });

    test('Dik çekilmiş fotoğrafın ölçüsü döndürülmüş hâliyle', () async {
      // 64×48 piksel, EXIF yönü 6 (90° döndür): ekranda 48×64.
      final p = await store.importPhoto('a1', 'test/fixtures/exif_rotated.jpg');
      expect((p.widthPx, p.heightPx), (48, 64));
    });

    test('Görsel olmayan dosya reddedilir ve kopyası kalmaz', () async {
      final bogus = File('${temp.path}/not_image.jpg')..writeAsStringSync('x');
      await expectLater(store.importPhoto('a1', bogus.path), throwsA(anything));
      final dir = Directory('${store.issueDir('a1').path}/photos');
      expect(dir.listSync(), isEmpty);
    });
  });

  test('Kullanılmayan fotoğraflar dergiden ve diskten silinir', () async {
    final used = await store.importPhoto('a1', 'test/fixtures/exif_lisbon.jpg');
    final unused = await store.importPhoto(
      'a1',
      'test/fixtures/exif_lisbon.jpg',
    );
    final base = issue('a1', 1);
    final withPhotos = base.copyWith(
      photos: {used.id: used, unused.id: unused},
      pages: [
        IssuePage(
          id: 'p1',
          templateId: 'cover',
          photos: {'photo': PhotoFill(photoId: used.id)},
        ),
      ],
    );
    await store.save(withPhotos);
    // Dergiye hiç eklenmemiş bir dosya da (ör. yarıda kalmış ekleme) temizlenir.
    File('${store.issueDir('a1').path}/photos/orphan.jpg')
        .writeAsStringSync('x');

    final cleaned = await store.removeUnusedPhotos(withPhotos);
    expect(cleaned.photos.keys, [used.id]);
    expect((await store.load('a1')).photos.keys, [used.id]);
    final files = Directory('${store.issueDir('a1').path}/photos')
        .listSync()
        .map((f) => f.uri.pathSegments.last);
    expect(files, [used.fileName]);
  });
}
