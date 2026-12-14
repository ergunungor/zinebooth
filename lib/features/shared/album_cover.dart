import '../../core/data/template_catalog.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/domain/template/template.dart';

/// Albümün kapak sayfasının sırası; kapak yoksa ilk sayfa.
int coverPageIndex(Issue issue, TemplateCatalog catalog) {
  final index = issue.pages.indexWhere(
    (p) => catalog[p.templateId]?.kind == TemplateKind.cover,
  );
  return index < 0 ? 0 : index;
}
