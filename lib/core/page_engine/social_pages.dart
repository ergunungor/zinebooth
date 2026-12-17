import '../data/template_catalog.dart';
import '../domain/issue/issue.dart';
import '../domain/template/template.dart';

/// Albümden çıkan sosyal sayfalar (karar 41).
///
/// Bir sosyal şablon kullanıcı düzenleyene kadar saklanmaz: her seferinde albümün o anki
/// hâlinden kurulur, albüm değişince story de değişir. Kullanıcı düzenleyince sayfa
/// [Issue.socials]'a yazılır ve o andan sonra kendi içeriğini korur.
abstract final class SocialPages {
  /// Temanın sosyal şablonları, istenen biçimde ve tema sırasıyla.
  static List<Template> templatesFor(
    Issue issue,
    TemplateCatalog catalog, {
    bool Function(Template t)? where,
  }) {
    final theme = catalog.theme(issue.themeId);
    if (theme == null) return const [];
    return [
      for (final id in theme.socials)
        if (catalog[id] case final t? when where == null || where(t)) t,
    ];
  }

  /// [templateId] için saklanmış sayfa ya da albümden kurulan ilk hâli.
  static IssuePage pageFor(Issue issue, Template template) =>
      saved(issue, template.id) ?? initial(issue, template);

  static IssuePage? saved(Issue issue, String templateId) =>
      issue.socials.where((p) => p.templateId == templateId).firstOrNull;

  /// Sosyal sayfanın albümden kurulan ilk hâli.
  ///
  /// Kaynağı olan yuva albümdeki o yuvanın fotoğrafını ve kadrajını alır. Kaynağı boş
  /// ya da hiç olmayan yuvalar albümün henüz kullanılmamış fotoğraflarıyla, albümdeki
  /// sırayla dolar; story'de boş kutu kalmasın. Kaynağı olan metin, kullanıcı albümde
  /// yazdıysa o metni alır; yazmadıysa şablonun otomatik değeri kullanılır.
  static IssuePage initial(Issue issue, Template template) {
    IssuePage? albumPage(String templateId) =>
        issue.pages.where((p) => p.templateId == templateId).firstOrNull;

    final photos = <String, PhotoFill>{};
    final texts = <String, String>{};
    final used = <String>{};
    for (final e in template.elements) {
      switch (e) {
        case PhotoSlotElement(source: final source?):
          final fill = albumPage(source.templateId)?.photos[source.key];
          if (fill != null &&
              issue.photos.containsKey(fill.photoId) &&
              used.add(fill.photoId)) {
            photos[e.id] = fill;
          }
        case TextFieldElement(source: final source?):
          if (albumPage(source.templateId)?.texts[source.key] case final t?) {
            texts[e.id] = t;
          }
        default:
          break;
      }
    }

    final spare = [
      for (final id in albumOrder(issue))
        if (!used.contains(id)) id,
    ].iterator;
    for (final e in template.elements) {
      if (e is! PhotoSlotElement || photos.containsKey(e.id)) continue;
      if (!spare.moveNext()) break;
      photos[e.id] = PhotoFill(photoId: spare.current, crop: Crop.centered);
    }

    return IssuePage(
      id: 'social-${template.id}',
      templateId: template.id,
      photos: photos,
      texts: texts,
    );
  }

  /// Albümün fotoğrafları, sayfalarda ilk göründükleri sırayla; sayfada olmayanlar
  /// sonda, çekim tarihine göre.
  static List<String> albumOrder(Issue issue) {
    final order = <String>{
      for (final page in issue.pages)
        for (final fill in page.photos.values)
          if (issue.photos.containsKey(fill.photoId)) fill.photoId,
    };
    final rest =
        [
          for (final p in issue.photos.values)
            if (!order.contains(p.id)) p,
        ]..sort((a, b) {
          final ta = a.takenAt, tb = b.takenAt;
          if (ta == null || tb == null) return ta == null ? 1 : -1;
          return ta.compareTo(tb);
        });
    return [...order, for (final p in rest) p.id];
  }

  /// Sosyal sayfaları düzenleyiciye ve çiziciye "sayfa" olarak veren görünüm: aynı
  /// albüm, sayfaları temanın sosyal şablonları. Dergi sayfası olmadığı için sayfa
  /// numarası ve pul sırası anlamsızdır; şablonlar bunları kullanmaz.
  static Issue view(Issue issue, List<Template> templates) =>
      issue.copyWith(pages: [for (final t in templates) pageFor(issue, t)]);

  /// Görünümde düzenlenen sayfaları albüme yazar. [before] düzenlemeden önceki
  /// görünüm: ondan farklı olan sayfa [Issue.socials]'a girer (ya da oradakini
  /// günceller); değişmeyen ilk hâller saklanmaz, albümü izlemeye devam eder.
  /// Fotoğraflar (yeni seçilenler dahil) görünümden alınır.
  static Issue write(Issue issue, Issue before, Issue after) {
    final socials = [...issue.socials];
    for (final page in after.pages) {
      final old = before.pages
          .where((p) => p.templateId == page.templateId)
          .firstOrNull;
      if (old == page) continue;
      final i = socials.indexWhere((p) => p.templateId == page.templateId);
      if (i >= 0) {
        socials[i] = page;
      } else {
        socials.add(page);
      }
    }
    return issue.copyWith(socials: socials, photos: after.photos);
  }
}
