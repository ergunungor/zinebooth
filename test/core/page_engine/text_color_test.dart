import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/template_catalog.dart';
import 'package:zine/core/design_system/tokens/app_palette.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/domain/template/template.dart';
import 'package:zine/core/page_engine/draw_list.dart';
import 'package:zine/core/page_engine/page_content.dart';
import 'package:zine/core/page_engine/page_layout.dart';

final _template = Template.fromJson(
  jsonDecode(
    jsonEncode({
      'id': 't',
      'name': {'tr': 't', 'en': 't'},
      'kind': 'inner',
      'format': 'a5',
      'elements': [
        {
          'id': 'title',
          'type': 'text',
          'style': 'caption',
          'placeholder': {'tr': 'Başlık', 'en': 'Title'},
          'box': {'x': 14, 'y': 20, 'w': 120, 'h': 10},
        },
      ],
    }),
  ),
  't.json',
);

Issue _issue(IssuePage page) => Issue(
  id: 'i',
  title: 'Lizbon',
  number: 1,
  languageCode: 'tr',
  createdAt: DateTime.utc(2026, 9, 20),
  updatedAt: DateTime.utc(2026, 9, 20),
  pages: [page],
);

void main() {
  late TemplateCatalog catalog;
  setUpAll(() async {
    catalog = await TemplateCatalog.parse(
      (f) => File('${TemplateCatalog.root}$f').readAsString(),
    );
  });

  int colorOf(IssuePage page) {
    final issue = _issue(page);
    final content = PageContent.resolve(
      issue: issue,
      page: page,
      template: _template,
      strings: PageStrings('tr'),
    );
    return PageLayoutEngine(styles: catalog.styles)
        .layout(_template, content)
        .ops
        .whereType<TextLineOp>()
        .single
        .style
        .color;
  }

  const base = IssuePage(id: 'p', templateId: 't', texts: {'title': 'Alfama'});

  test('Seçilen renk stilin renginin yerine basılır', () {
    final styleColor = AppPalette.byName[catalog.styles['caption']!.color]!;
    expect(colorOf(base), styleColor.toARGB32());
    expect(
      colorOf(base.copyWith(textColors: {'title': 'postalRed'})),
      AppPalette.postalRed.toARGB32(),
    );
  });

  test('Listede olmayan renk adı yok sayılır', () {
    final styleColor = AppPalette.byName[catalog.styles['caption']!.color]!;
    expect(
      colorOf(base.copyWith(textColors: {'title': 'neon'})),
      styleColor.toARGB32(),
    );
  });

  test('Renkler kayıt dosyasına yazılır ve geri okunur; boşsa alan yok', () {
    final page = base.copyWith(textColors: {'title': 'card'});
    final json = jsonDecode(jsonEncode(page.toJson()));
    expect(json['colors'], {'title': 'card'});
    expect(IssuePage.fromJson(json, 'p'), page);
    expect(base.toJson().containsKey('colors'), isFalse);
  });
}
