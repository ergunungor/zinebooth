import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:zine/core/data/issue_library.dart';
import 'package:zine/core/domain/canvas_format.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/page_engine/issue_layout.dart';
import 'package:zine/core/page_engine/social_pages.dart';

import '../../helpers/test_library.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initializeDateFormatting);

  PhotoAsset photo(String id, int day) => PhotoAsset(
    id: id,
    fileName: '$id.jpg',
    widthPx: 1200,
    heightPx: 900,
    takenAt: DateTime(2026, 4, day),
  );

  /// Yılımız albümü: "Yılın fotoğrafı" sayfasında p9, kapakta p1; dört fotoğraf
  /// hiçbir sayfada değil.
  Future<(IssueLibrary, Issue)> album() async {
    final library = await openTestLibrary();
    final created = await library.create(
      title: 'Biz',
      languageCode: 'tr',
      themeId: 'year',
    );
    final photos = {for (var i = 1; i <= 12; i++) 'p$i': photo('p$i', i)};
    final pages = [
      for (final p in created.pages)
        switch (p.templateId) {
          'year_cover' => p.copyWith(
            photos: {
              'photo': const PhotoFill(photoId: 'p1', crop: Crop.centered),
            },
            texts: {'title': 'Bizim 2026'},
          ),
          'year_photo' => p.copyWith(
            photos: {
              'photo': const PhotoFill(
                photoId: 'p9',
                crop: Crop(centerX: 0.3, centerY: 0.6, zoom: 1.5),
              ),
            },
            texts: {'quote': 'Milan hatırası'},
          ),
          'year_top6' => p.copyWith(
            photos: {
              for (var i = 1; i <= 3; i++)
                'p$i': PhotoFill(photoId: 'p${i + 1}', crop: Crop.centered),
            },
          ),
          _ => p,
        },
    ];
    final issue = created.copyWith(pages: pages, photos: photos);
    library.update(issue);
    return (library, library.byId(issue.id)!);
  }

  test('Yılımız temasının story ve gönderi şablonları var', () async {
    final (library, issue) = await album();
    final stories = SocialPages.templatesFor(
      issue,
      library.catalog,
      where: (t) => t.format == CanvasFormat.story,
    );
    final posts = SocialPages.templatesFor(
      issue,
      library.catalog,
      where: (t) => t.format == CanvasFormat.post,
    );
    expect(stories, hasLength(6));
    expect(posts, hasLength(4));
  });

  test('Kaynaklı yuva albümdeki fotoğrafı, kadrajı ve metni alır', () async {
    final (library, issue) = await album();
    final page = SocialPages.initial(
      issue,
      library.catalog['year_story_photo']!,
    );
    expect(page.photos['photo']!.photoId, 'p9');
    expect(page.photos['photo']!.crop.zoom, 1.5);
    expect(page.texts['quote'], 'Milan hatırası');

    final open = SocialPages.initial(
      issue,
      library.catalog['year_story_open']!,
    );
    expect(open.texts['title'], 'Bizim 2026');
  });

  test(
    'Kaynağı boş yuvalar albümün kullanılmamış fotoğraflarıyla dolar',
    () async {
      final (library, issue) = await album();
      final page = SocialPages.initial(
        issue,
        library.catalog['year_story_top6']!,
      );
      final ids = [for (var i = 1; i <= 6; i++) page.photos['p$i']!.photoId];
      // İlk üçü albümün top 6 sayfasından; kalanlar tekrar etmez.
      expect(ids.take(3), ['p2', 'p3', 'p4']);
      expect(ids.toSet(), hasLength(6));
    },
  );

  test(
    'Düzenlenmeyen story saklanmaz; düzenlenen saklanır ve korunur',
    () async {
      final (library, issue) = await album();
      final templates = SocialPages.templatesFor(issue, library.catalog);
      final before = SocialPages.view(issue, templates);

      // Değişiklik yok: albüme bir şey yazılmaz.
      expect(SocialPages.write(issue, before, before).socials, isEmpty);

      final pages = [...before.pages];
      final i = pages.indexWhere((p) => p.templateId == 'year_story_photo');
      pages[i] = pages[i].copyWith(texts: {...pages[i].texts, 'quote': 'Yeni'});
      final saved = SocialPages.write(
        issue,
        before,
        before.copyWith(pages: pages),
      );
      expect(saved.socials, hasLength(1));
      expect(saved.socials.single.texts['quote'], 'Yeni');
      // Albümün sayfaları değişmez.
      expect(saved.pages, issue.pages);

      // Albüm değişse de saklanan story kendi içeriğini korur.
      final later = SocialPages.view(saved, templates);
      final story = later.pages.firstWhere(
        (p) => p.templateId == 'year_story_photo',
      );
      expect(story.texts['quote'], 'Yeni');
    },
  );

  test('Sosyal sayfalar JSON\'a yazılır; eski kayıtlarda alan yok', () async {
    final (library, issue) = await album();
    final withSocial = issue.copyWith(
      socials: [
        SocialPages.initial(issue, library.catalog['year_post_photo']!),
      ],
    );
    final back = Issue.fromJson(withSocial.toJson(), 'issue');
    expect(back.socials, withSocial.socials);
    expect(issue.toJson().containsKey('socials'), isFalse);
    expect(Issue.fromJson(issue.toJson(), 'issue').socials, isEmpty);
  });

  test('Sosyal sayfa çizilir; story 1080 × 1920 piksel', () async {
    final (library, issue) = await album();
    final view = SocialPages.view(
      issue,
      SocialPages.templatesFor(issue, library.catalog),
    );
    for (var i = 0; i < view.pages.length; i++) {
      expect(layoutIssuePage(view, i, library.catalog), isNotNull);
    }
    expect(CanvasFormat.story.pixelSize, (1080, 1920));
    expect(CanvasFormat.post.pixelSize, (1080, 1350));
  });

  test(
    'Yalnızca sosyal sayfada kullanılan fotoğraf temizlikte silinmez',
    () async {
      final (library, issue) = await album();
      final story =
          SocialPages.initial(
            issue,
            library.catalog['year_story_photo']!,
          ).copyWith(
            photos: {
              'photo': const PhotoFill(photoId: 'p12', crop: Crop.centered),
            },
          );
      final cleaned = await library.store.removeUnusedPhotos(
        issue.copyWith(socials: [story]),
      );
      expect(cleaned.photos.containsKey('p12'), isTrue);
      // Hiçbir yerde olmayan fotoğraf silinir.
      expect(cleaned.photos.containsKey('p11'), isFalse);
    },
  );
}
