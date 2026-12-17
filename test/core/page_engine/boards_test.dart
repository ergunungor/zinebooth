import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/domain/canvas_format.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/domain/template/template.dart';
import 'package:zine/core/page_engine/draw_list.dart';
import 'package:zine/core/page_engine/issue_layout.dart';
import 'package:zine/core/page_engine/sticker_geometry.dart';

import '../../helpers/test_library.dart';

/// Karar 42: serbest sayfa, değişken kareli şerit.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Şerit seçilen fotoğraf kadar kare; her eksik kare bir adım kısalır',
    () {
      PageSticker strip(int frames) => PageSticker(
        id: 'st1',
        kind: StickerKind.booth,
        x: 54,
        y: 96,
        frames: frames,
      );
      final sizes = [
        for (var n = 1; n <= 4; n++) StickerGeometry.sizeOf(strip(n)),
      ];
      final widths = {for (final (w, _) in sizes) w};
      expect(widths, hasLength(1));
      final step = sizes[3].$2 - sizes[2].$2;
      expect(step, greaterThan(0));
      for (var n = 1; n < 4; n++) {
        expect(sizes[n].$2 - sizes[n - 1].$2, closeTo(step, 1e-9));
      }
      // 4 kare, tabakadaki şeridin oranı.
      expect(sizes[3].$1 / sizes[3].$2, closeTo(44 / 172, 1e-9));

      final e = StickerGeometry.elementOf(strip(2), CanvasFormat.story);
      expect(e, isA<BoothElement>());
      expect((e as BoothElement).frameKeys, ['st1.1', 'st1.2']);
    },
  );

  test('Kare sayısı JSON ile gidip gelir; eski şerit 4 kare okunur', () {
    const short = PageSticker(
      id: 'st1',
      kind: StickerKind.booth,
      x: 1,
      y: 2,
      frames: 3,
    );
    expect(PageSticker.fromJson(short.toJson(), 's'), short);
    final legacy = {...short.toJson()}..remove('frames');
    expect(PageSticker.fromJson(legacy, 's').frames, 4);
  });

  test('Her biçimde 6 arka plan; sayfa oluşur, arka plan değişir', () async {
    final library = await openTestLibrary();
    final story = library.catalog.boardBackgrounds(CanvasFormat.story);
    final post = library.catalog.boardBackgrounds(CanvasFormat.post);
    expect(story, hasLength(6));
    expect(post, hasLength(6));
    expect(
      [...story, ...post].every((t) => t.kind == TemplateKind.social),
      isTrue,
    );

    final board = await library.createBoard(
      title: ' Kapadokya ',
      languageCode: 'tr',
      backgroundId: story.first.id,
    );
    expect(board.kind, IssueKind.board);
    expect(board.title, 'Kapadokya');
    expect(library.boards.map((b) => b.id), [board.id]);
    expect(library.albums, isEmpty);
    expect(await library.store.load(board.id), board);

    library.setBoardBackground(board.id, story.last.id);
    expect(library.byId(board.id)!.pages.single.templateId, story.last.id);
  });

  test('Bilet etiketi kare sayısını söyler', () async {
    final library = await openTestLibrary();
    final bg = library.catalog.boardBackgrounds(CanvasFormat.story).first;
    final board = Issue(
      id: 'b',
      title: 'b',
      number: 1,
      languageCode: 'tr',
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
      kind: IssueKind.board,
      pages: [
        IssuePage(
          id: 'p',
          templateId: bg.id,
          boothStyles: const {'st1': 'ticket'},
          stickers: const [
            PageSticker(
              id: 'st1',
              kind: StickerKind.booth,
              x: 54,
              y: 96,
              frames: 2,
            ),
          ],
          photos: const {'st1.1': PhotoFill(photoId: 'x')},
        ),
      ],
    );
    final list = layoutIssuePage(board, 0, library.catalog)!;
    final texts = [
      for (final op in list.flattened)
        if (op is TextLineOp) op.text,
    ].join(' ');
    expect(texts.toLowerCase(), contains('2 poz'));
  });
}
