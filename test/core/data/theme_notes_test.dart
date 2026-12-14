import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/template_catalog.dart';
import 'package:zine/core/domain/json_reader.dart';

Map<String, Object?> _template(String id, String kind) => {
  'id': id,
  'name': {'tr': id, 'en': id},
  'kind': kind,
  'format': 'a5',
  'elements': <Object>[],
};

Future<TemplateCatalog> _catalog({Object? notes, bool common = true}) {
  final files = <String, Object?>{
    'index.json': {
      'styles': 'styles.json',
      'templates': ['c.json', 'b.json', 'n.json', if (common) 'notes.json'],
      'themes': ['t.json', 'plain.json'],
    },
    'styles.json': {'styles': <String, Object>{}},
    'c.json': _template('c', 'cover'),
    'b.json': _template('b', 'back'),
    'n.json': _template('n', 'inner'),
    'notes.json': _template('notes', 'inner'),
    't.json': {
      'id': 't',
      'name': {'tr': 'T', 'en': 'T'},
      'description': {'tr': 'T', 'en': 'T'},
      'startPages': ['c', 'b'],
      'pages': ['c', 'b'],
      'notes': ?notes,
    },
    'plain.json': {
      'id': 'plain',
      'name': {'tr': 'P', 'en': 'P'},
      'description': {'tr': 'P', 'en': 'P'},
      'startPages': ['c'],
      'pages': ['c'],
    },
  };
  return TemplateCatalog.parse((f) async => jsonEncode(files[f]));
}

void main() {
  test('Temanın notlar sayfası, yoksa ortak notlar sayfası', () async {
    final catalog = await _catalog(notes: 'n');
    expect(catalog.theme('t')!.notes, 'n');
    expect(catalog.notesFor('t')!.id, 'n');
    expect(catalog.notesFor('plain')!.id, 'notes');
    expect(catalog.notesFor(null)!.id, 'notes');
  });

  test('Notlar sayfası bilinen bir iç sayfa olmalı', () async {
    await expectLater(
      _catalog(notes: 'yok'),
      throwsA(isA<JsonFormatException>()),
    );
    await expectLater(
      _catalog(notes: 'c'),
      throwsA(isA<JsonFormatException>()),
    );
  });
}
