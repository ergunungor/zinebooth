import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/template_catalog.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/domain/template/template.dart';
import 'package:zine/core/domain/template/template_validator.dart';
import 'package:zine/core/page_engine/draw_list.dart';
import 'package:zine/core/page_engine/page_content.dart';
import 'package:zine/core/page_engine/page_layout.dart';

Template _t(String id, List<Map<String, Object?>> elements) =>
    Template.fromJson(
      jsonDecode(
        jsonEncode({
          'id': id,
          'name': {'tr': id, 'en': id},
          'kind': 'inner',
          'format': 'a5',
          'elements': elements,
        }),
      ),
      '$id.json',
    );

final _toc = _t('toc', [
  {
    'id': 'list',
    'type': 'contents',
    'numberStyle': 'backTitle',
    'titleStyle': 'caption',
    'subtitleStyle': 'smallNote',
    'rowHeight': 14,
    // Testte her glif tam kare (Ahem); iki hane 30 pt'de ~21 mm.
    'numberWidth': 26,
    'ruleColor': 'line',
    'placeholder': {'tr': 'Başlıklar burada listelenir', 'en': 'Headings'},
    // İki satır sığar.
    'box': {'x': 14, 'y': 40, 'w': 120, 'h': 30},
  },
]);

final _article = _t('article', [
  {
    'id': 'heading',
    'type': 'text',
    'style': 'caption',
    'toc': 'title',
    'box': {'x': 14, 'y': 20, 'w': 120, 'h': 10},
  },
  {
    'id': 'sub',
    'type': 'text',
    'style': 'smallNote',
    'toc': 'subtitle',
    'box': {'x': 14, 'y': 32, 'w': 120, 'h': 5},
  },
]);

Issue _issue(List<IssuePage> pages) => Issue(
  id: 'i',
  title: 'Lizbon',
  number: 3,
  languageCode: 'tr',
  createdAt: DateTime.utc(2026, 9, 20),
  updatedAt: DateTime.utc(2026, 9, 20),
  pages: pages,
);

void main() {
  late TemplateCatalog catalog;
  final templates = {'toc': _toc, 'article': _article};

  setUpAll(() async {
    catalog = await TemplateCatalog.parse(
      (f) => File('${TemplateCatalog.root}$f').readAsString(),
    );
  });

  final issue = _issue(const [
    IssuePage(id: 'a', templateId: 'toc'),
    IssuePage(
      id: 'b',
      templateId: 'article',
      texts: {'heading': ' Alfama’da kaybolmak ', 'sub': 'Merdivenler'},
    ),
    IssuePage(id: 'c', templateId: 'article'), // başlıksız: listelenmez
    IssuePage(id: 'd', templateId: 'article', texts: {'heading': 'Sintra'}),
    IssuePage(id: 'e', templateId: 'article', texts: {'heading': 'Tatlılar'}),
  ]);

  test('Başlıklı sayfalar sırayla, sayfa numarasıyla listelenir', () {
    expect(contentsOf(issue, (id) => templates[id]), const [
      ContentsEntry(
        pageNumber: 2,
        title: 'Alfama’da kaybolmak',
        subtitle: 'Merdivenler',
      ),
      ContentsEntry(pageNumber: 4, title: 'Sintra'),
      ContentsEntry(pageNumber: 5, title: 'Tatlılar'),
    ]);
  });

  test('Sığmayan satır basılmaz; boşken yalnızca basılmayan ipucu', () {
    List<TextLineOp> lines(Issue i) {
      final content = PageContent.resolve(
        issue: i,
        page: i.pages.first,
        template: _toc,
        strings: PageStrings('tr'),
        templateOf: (id) => templates[id],
      );
      return PageLayoutEngine(styles: catalog.styles)
          .layout(_toc, content)
          .ops
          .whereType<TextLineOp>()
          .toList();
    }

    final full = lines(issue).map((l) => l.text).toList();
    expect(full, containsAll(['02', '04']));
    expect(full, isNot(contains('05')), reason: 'kutuya iki satır sığar');
    expect(
      full.join(' '),
      contains('MERDİVENLER'),
      reason: 'smallNote büyük harf',
    );

    final empty = lines(_issue(const [IssuePage(id: 'a', templateId: 'toc')]));
    expect(empty, isNotEmpty);
    expect(empty.every((l) => !l.printable), isTrue);
  });

  test(
    'Doğrulama: geçerli öğe geçer, roller ve satır yüksekliği denetlenir',
    () {
      expect(TemplateValidator.validate(_toc, catalog.styles), isEmpty);
      expect(TemplateValidator.validate(_article, catalog.styles), isEmpty);
      final bad = _t('bad', [
        {
          'id': 'x',
          'type': 'text',
          'style': 'caption',
          'toc': 'subtitle',
          'box': {'x': 14, 'y': 20, 'w': 120, 'h': 10},
        },
        {
          'id': 'list',
          'type': 'contents',
          'numberStyle': 'backTitle',
          'titleStyle': 'caption',
          'rowHeight': 2,
          'numberWidth': 20,
          'box': {'x': 14, 'y': 40, 'w': 120, 'h': 30},
        },
      ]);
      final errors = TemplateValidator.validate(bad, catalog.styles).join('\n');
      expect(errors, contains('alt satırı var ama başlığı yok'));
      expect(errors, contains('satır yüksekliği'));
    },
  );
}
