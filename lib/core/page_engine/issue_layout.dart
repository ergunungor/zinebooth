import '../data/template_catalog.dart';
import '../domain/issue/issue.dart';
import '../domain/template/template.dart';
import 'draw_list.dart';
import 'page_content.dart';
import 'page_layout.dart';

/// Derginin [index]. sayfasının çizim listesi: okuma ekranı ve PDF aynı fonksiyonu
/// kullanır (WYSIWYG). Şablonu bulunamayan sayfa için null.
DrawList? layoutIssuePage(Issue issue, int index, TemplateCatalog catalog) {
  final page = issue.pages[index];
  final template = catalog[page.templateId];
  if (template == null) return null;
  Template? templateOf(String id) => catalog[id];
  final content = PageContent.resolve(
    issue: issue,
    page: page,
    template: template,
    strings: PageStrings(issue.languageCode),
    firstStampNumber: firstStampNumber(issue, index, templateOf),
    pageNumber: index + 1,
    templateOf: templateOf,
  );
  return PageLayoutEngine(styles: catalog.styles).layout(template, content);
}
