import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/issue_library.dart';
import 'package:zine/core/domain/issue/issue.dart';

import '../../helpers/test_library.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(IssueLibrary, String)> album() async {
    final library = await openTestLibrary();
    final issue = await library.create(
      title: 'Lizbon',
      languageCode: 'tr',
      themeId: 'seasons',
    );
    return (library, issue.id);
  }

  List<String> templates(IssueLibrary l, String id) =>
      l.byId(id)!.pages.map((p) => p.templateId).toList();

  test('Yeni sayfa boş olarak arka kapaktan önce eklenir', () async {
    final (library, id) = await album();
    final before = library.byId(id)!.pages.length;
    final index = library.addPage(id, 'seasons_grid6');

    final pages = library.byId(id)!.pages;
    expect(pages.length, before + 1);
    expect(index, before - 1);
    expect(pages[index].templateId, 'seasons_grid6');
    expect(pages[index].photos, isEmpty);
    expect(pages.last.templateId, 'seasons_back');
  });

  test('Kopya içeriğiyle hemen arkaya gelir, kimliği farklıdır', () async {
    final (library, id) = await album();
    final issue = library.byId(id)!;
    final pages = [...issue.pages];
    pages[2] = pages[2].copyWith(texts: {'title': 'Merhaba'});
    library.update(issue.copyWith(pages: pages));

    library.duplicatePage(id, 2);
    final after = library.byId(id)!.pages;
    expect(after.length, pages.length + 1);
    expect(after[3].templateId, after[2].templateId);
    expect(after[3].texts, {'title': 'Merhaba'});
    expect(after[3].id, isNot(after[2].id));
  });

  test('Kapak ve arka kapak kopyalanmaz, silinmez, taşınmaz', () async {
    final (library, id) = await album();
    final before = templates(library, id);
    final last = before.length - 1;

    library.duplicatePage(id, 0);
    expect(library.removePage(id, last), isNull);
    library.movePage(id, 0, 3);
    library.movePage(id, last, 1);
    expect(templates(library, id), before);
  });

  test('Taşıma hedefi kapakların arasına sıkıştırılır', () async {
    final (library, id) = await album();
    final before = templates(library, id);
    final last = before.length - 1;

    library.movePage(id, 2, 0);
    expect(templates(library, id).first, before.first);
    expect(templates(library, id)[1], before[2]);

    library.movePage(id, 1, 99);
    expect(templates(library, id).last, before.last);
    expect(templates(library, id)[last - 1], before[2]);
  });

  test('Silinen sayfa geri alınınca eski yerine döner', () async {
    final (library, id) = await album();
    final before = library.byId(id)!.pages;

    final removed = library.removePage(id, 3);
    expect(library.byId(id)!.pages.length, before.length - 1);
    library.restorePage(id, 3, removed!);
    expect(library.byId(id)!.pages, before);
  });

  test('Kopyalanan sayfanın fotoğrafı silinmez (dosya paylaşılır)', () async {
    final (library, id) = await album();
    final issue = library.byId(id)!;
    const fill = PhotoFill(photoId: 'p1');
    final pages = [...issue.pages];
    pages[2] = pages[2].copyWith(photos: {'a': fill});
    library.update(issue.copyWith(pages: pages));

    library.duplicatePage(id, 2);
    library.removePage(id, 2);
    expect(library.byId(id)!.pages[2].photos['a'], fill);
  });
}
