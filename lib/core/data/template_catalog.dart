import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/canvas_format.dart';
import '../domain/json_reader.dart';
import '../domain/template/album_theme.dart';
import '../domain/template/page_style.dart';
import '../domain/template/template.dart';

/// Uygulamayla gelen şablonlar ve sayfa stilleri.
///
/// `assets/templates/index.json` stil dosyasını ve şablon dosyalarını listeler; yeni
/// şablon eklemek bu listeye bir satır eklemektir.
class TemplateCatalog {
  TemplateCatalog({
    required this.styles,
    required List<Template> templates,
    List<AlbumTheme> themes = const [],
  }) : _templates = {for (final t in templates) t.id: t},
       _order = [for (final t in templates) t.id],
       themes = List.unmodifiable(themes) {
    if (_templates.length != templates.length) {
      final seen = <String>{};
      final dup = templates.firstWhere((t) => !seen.add(t.id)).id;
      throw JsonFormatException(
        'index.json',
        'şablon kimliği tekrar ediyor: $dup',
      );
    }
    // Sosyal şablonların albüm kaynakları bilinen bir sayfanın bilinen anahtarı.
    for (final t in templates) {
      for (final e in t.elements) {
        final source = switch (e) {
          PhotoSlotElement() => e.source,
          TextFieldElement() => e.source,
          _ => null,
        };
        if (source == null) continue;
        final from = _templates[source.templateId];
        if (from == null || !from.contentKeys.contains(source.key)) {
          throw JsonFormatException(
            '${t.id}.${e.id}',
            'bilinmeyen kaynak: ${source.templateId}.${source.key}',
          );
        }
      }
    }
    final themeIds = <String>{};
    for (final theme in themes) {
      if (!themeIds.add(theme.id)) {
        throw JsonFormatException(
          'index.json',
          'tema kimliği tekrar ediyor: ${theme.id}',
        );
      }
      if (theme.available && theme.startPages.isEmpty) {
        throw JsonFormatException(
          'tema ${theme.id}',
          'seçilebilir temanın açılış sayfası olmalı',
        );
      }
      for (final id in {...theme.startPages, ...theme.pages}) {
        if (!_templates.containsKey(id)) {
          throw JsonFormatException(
            'tema ${theme.id}',
            'bilinmeyen sayfa şablonu: $id',
          );
        }
      }
      if (theme.notes case final notes?) {
        final t = _templates[notes];
        if (t == null || t.kind != TemplateKind.inner) {
          throw JsonFormatException(
            'tema ${theme.id}',
            'notlar sayfası bilinen bir iç sayfa olmalı: $notes',
          );
        }
      }
      for (final id in theme.socials) {
        if (_templates[id]?.kind != TemplateKind.social) {
          throw JsonFormatException(
            'tema ${theme.id}',
            'sosyal şablon bilinen bir sosyal şablon olmalı: $id',
          );
        }
      }
      for (final id in theme.startPages) {
        if (!theme.pages.contains(id)) {
          throw JsonFormatException(
            'tema ${theme.id}',
            'başlangıç sayfası "$id" eklenebilir sayfalarda yok',
          );
        }
      }
    }
  }

  static const String root = 'assets/templates/';

  final PageStyleSheet styles;

  /// Albüm şablonları, index.json sırasıyla (karar 22).
  final List<AlbumTheme> themes;
  final Map<String, Template> _templates;
  final List<String> _order;

  /// index.json sırasıyla.
  List<Template> get all => [for (final id in _order) _templates[id]!];

  Template? operator [](String id) => _templates[id];

  AlbumTheme? theme(String id) {
    for (final t in themes) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Temasız ya da notlar sayfası belirtmeyen temalar için kitapçık notlar sayfası.
  static const String commonNotesId = 'notes';

  /// Albümün kitapçık notlar sayfası: temanınki, yoksa ortak olan.
  Template? notesFor(String? themeId) =>
      _templates[theme(themeId ?? AlbumTheme.classicId)?.notes ??
          commonNotesId];

  List<Template> ofKind(TemplateKind kind) =>
      all.where((t) => t.kind == kind).toList();

  /// Serbest sayfaların arka planları (karar 42), [format] biçiminde, index sırasıyla.
  List<Template> boardBackgrounds(CanvasFormat format) => [
    for (final t in all)
      if (t.family == boardFamily && t.format == format) t,
  ];

  /// Serbest sayfa arka planlarının şablon ailesi.
  static const String boardFamily = 'board';

  /// [readFile] dosya adı → içerik (JSON metni). Testlerde diskten, uygulamada
  /// asset bundle'dan okunur.
  static Future<TemplateCatalog> parse(
    Future<String> Function(String fileName) readFile,
  ) async {
    final index = JsonReader(
      jsonDecode(await readFile('index.json')),
      'index.json',
    );
    final stylesFile = index.string('styles');
    final styles = PageStyleSheet.fromJson(
      jsonDecode(await readFile(stylesFile)),
      stylesFile,
    );
    final files = index.list('templates', (v, p) {
      if (v is String) return v;
      throw JsonFormatException(p, 'dosya adı bekleniyordu');
    });
    final templates = <Template>[];
    for (final file in files) {
      final Object? json;
      try {
        json = jsonDecode(await readFile(file));
      } on FormatException catch (e) {
        throw JsonFormatException(file, 'geçersiz JSON: ${e.message}');
      }
      templates.add(Template.fromJson(json, file));
    }
    final themeFiles = index.has('themes')
        ? index.list('themes', (v, p) {
            if (v is String) return v;
            throw JsonFormatException(p, 'dosya adı bekleniyordu');
          })
        : const <String>[];
    final themes = <AlbumTheme>[];
    for (final file in themeFiles) {
      final Object? json;
      try {
        json = jsonDecode(await readFile(file));
      } on FormatException catch (e) {
        throw JsonFormatException(file, 'geçersiz JSON: ${e.message}');
      }
      themes.add(AlbumTheme.fromJson(json, file));
    }
    return TemplateCatalog(
      styles: styles,
      templates: templates,
      themes: themes,
    );
  }

  static Future<TemplateCatalog> load([AssetBundle? bundle]) {
    final b = bundle ?? rootBundle;
    return parse((name) => b.loadString('$root$name'));
  }
}
