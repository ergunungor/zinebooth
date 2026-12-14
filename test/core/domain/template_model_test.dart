import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/domain/canvas_format.dart';
import 'package:zine/core/domain/geometry.dart';
import 'package:zine/core/domain/json_reader.dart';
import 'package:zine/core/domain/localized_text.dart';
import 'package:zine/core/domain/template/page_style.dart';
import 'package:zine/core/domain/template/template.dart';
import 'package:zine/core/domain/template/template_validator.dart';

const _styles = PageStyleSheet({
  'caption': PageTextStyle(font: 'sans', sizePt: 8, color: 'inkMuted'),
});

Template _template(
  List<Map<String, Object?>> elements, {
  String kind = 'inner',
}) => Template.fromJson(
  jsonDecode(
    jsonEncode({
      'id': 't',
      'name': {'tr': 'Deneme', 'en': 'Test'},
      'kind': kind,
      'format': 'a5',
      'elements': elements,
    }),
  ),
  't.json',
);

Map<String, Object?> _photo(String id, Map<String, num> box) => {
  'id': id,
  'type': 'photo',
  'box': box,
};

void main() {
  group('Okuma', () {
    test('Bütün öğe tipleri ve varsayılanlar okunur', () {
      final t = _template([
        _photo('p', {'x': 10, 'y': 10, 'w': 50, 'h': 50}),
        {
          'id': 'c',
          'type': 'text',
          'style': 'caption',
          'autoFill': 'photoDate',
          'defaultText': {'tr': 'Merhaba', 'en': 'Hello'},
          'box': {'x': 10, 'y': 70, 'w': 50, 'h': 5},
        },
        {
          'id': 's',
          'type': 'stamp',
          'box': {'x': 70, 'y': 10, 'w': 50, 'h': 60, 'rotation': 2},
        },
        {
          'id': 'pm',
          'type': 'postmark',
          'box': {'x': 70, 'y': 80, 'w': 30, 'h': 20},
        },
        {
          'id': 'r',
          'type': 'rule',
          'box': {'x': 10, 'y': 100, 'w': 100, 'h': 0},
        },
      ]);
      expect(t.family, 't', reason: 'family yoksa kimlik');
      expect(t.background, 'paper');
      final text = t.elements[1] as TextFieldElement;
      expect(text.autoFill, AutoFill.photoDate);
      expect(text.defaultText!.resolve('tr'), 'Merhaba');
      expect(text.align, TextAlign2.left);
      final stamp = t.elements[2] as StampElement;
      expect(stamp.edge, StampEdge.perforated);
      expect(stamp.paper, 'card');
      expect(stamp.postmark, isTrue);
      expect(stamp.box.rotation, 2);
      final rule = t.elements[4] as RuleElement;
      expect(rule.color, 'line');
      expect(t.contentKeys, [
        'p',
        'c',
        's',
        's.caption',
        's.number',
        's.postmark',
        'pm',
        'r',
      ]);
    });

    test('Hata mesajı bozuk alanın yolunu gösterir', () {
      Object? error;
      try {
        _template([
          _photo('p', {'x': 10, 'y': 10, 'w': 50, 'h': 50}),
          {
            'id': 'q',
            'type': 'photo',
            'box': {'x': 10, 'y': 10, 'w': 'geniş', 'h': 50},
          },
        ]);
      } on JsonFormatException catch (e) {
        error = e;
      }
      expect(
        error.toString(),
        't.json.elements[1].box.w: sayı bekleniyordu, "geniş" geldi',
      );
    });

    test('Bilinmeyen öğe tipi, tür ve biçim reddedilir', () {
      expect(
        () => _template([
          {
            'id': 'x',
            'type': 'sticker',
            'box': {'x': 0, 'y': 0, 'w': 1, 'h': 1},
          },
        ]),
        throwsA(
          isA<JsonFormatException>().having(
            (e) => e.path,
            'path',
            't.json.elements[0].type',
          ),
        ),
      );
      expect(
        () => _template([], kind: 'poster'),
        throwsA(isA<JsonFormatException>()),
      );
    });

    test(
      'İki dilli metinde İngilizce zorunlu, eksik dil İngilizceye düşer',
      () {
        expect(
          () => LocalizedText.fromJson({'tr': 'Kapak'}, 'name'),
          throwsA(isA<JsonFormatException>()),
        );
        const text = LocalizedText({'tr': 'Kapak', 'en': 'Cover'});
        expect(text.resolve('tr'), 'Kapak');
        expect(text.resolve('de'), 'Cover');
      },
    );

    test('Stil: kalınlık 100–900 arası, 100\'ün katı', () {
      for (final w in [650, 1000, 0]) {
        expect(
          () => PageTextStyle.fromJson({
            'font': 'sans',
            'sizePt': 8,
            'color': 'ink',
            'weight': w,
          }, 's'),
          throwsA(isA<JsonFormatException>()),
          reason: '$w',
        );
      }
    });

    test('Stil: ailenin dosyası olmayan kalınlık ya da italik reddedilir', () {
      PageTextStyle style(String font, int weight, {bool italic = false}) =>
          PageTextStyle.fromJson({
            'font': font,
            'sizePt': 8,
            'color': 'ink',
            'weight': weight,
            'italic': italic,
          }, 's');
      final issues = TemplateValidator.validateStyles(
        PageStyleSheet({
          'ok1': style('archivoWide', 900),
          'ok2': style('bodoni', 400, italic: true),
          'bad1': style('sans', 700),
          'bad2': style('hanken', 500, italic: true),
          'bad3': style('caslonDisplay', 600),
        }),
      );
      expect(issues, hasLength(3));
      expect(
        issues.join(),
        allOf(contains('bad1'), contains('bad2'), contains('bad3')),
      );
    });
  });

  group('Doğrulama', () {
    test('Güvenli alan dışına taşan öğe yakalanır', () {
      final t = _template([
        _photo('p', {'x': 5, 'y': 10, 'w': 50, 'h': 50}),
      ]);
      expect(
        TemplateValidator.validate(t, _styles).single,
        contains('güvenli alan'),
      );
    });

    test('Fotoğraf kenara kadar taşabilir; metin taşamaz (karar 25)', () {
      List<String> check(Map<String, Object?> e) =>
          TemplateValidator.validate(_template([e]), _styles);
      // Üç kenarda taşma payının sonuna kadar, altta güvenli alanda: geçer.
      expect(
        check(_photo('p', {'x': -3, 'y': -3, 'w': 154, 'h': 120})),
        isEmpty,
      );
      // Sayfa kenarına kadar ama taşma payı yok: beyaz şerit riski.
      expect(
        check(_photo('p', {'x': 0, 'y': 0, 'w': 148, 'h': 120})).single,
        contains('taşma payına ulaşmıyor'),
      );
      // Taşma payını da aşan.
      expect(
        check(_photo('p', {'x': -5, 'y': -3, 'w': 156, 'h': 120})).single,
        contains('taşma payının dışına'),
      );
      // Metin fotoğrafın üstünde olabilir ama güvenli alanın içinde kalır.
      expect(
        check({
          'id': 'title',
          'type': 'text',
          'style': 'caption',
          'box': {'x': 4, 'y': 20, 'w': 100, 'h': 10},
        }).single,
        contains('güvenli alanın dışına'),
      );
    });

    test('Döndürülünce taşan öğe yakalanır, dönmeden sığan öğe geçer', () {
      // Sağ kenara tam dayalı 60×80 kutu: 0°'de içeride, 3°'de köşesi taşar.
      Map<String, num> box(double r) => {
        'x': 78,
        'y': 60,
        'w': 60,
        'h': 80,
        'rotation': r,
      };
      expect(
        TemplateValidator.validate(_template([_photo('p', box(0))]), _styles),
        isEmpty,
      );
      expect(
        TemplateValidator.validate(_template([_photo('p', box(3))]), _styles),
        hasLength(1),
      );
    });

    test('Tekrar eden kimlik, pul alt anahtarıyla çakışma dahil', () {
      final t = _template([
        {
          'id': 's',
          'type': 'stamp',
          'box': {'x': 20, 'y': 20, 'w': 50, 'h': 60},
        },
        {
          'id': 's.caption',
          'type': 'text',
          'style': 'caption',
          'box': {'x': 20, 'y': 100, 'w': 50, 'h': 5},
        },
      ]);
      expect(
        TemplateValidator.validate(t, _styles),
        contains(contains('tekrar ediyor: s.caption')),
      );
    });

    test('Bilinmeyen stil, renk ve kısa metin kutusu yakalanır', () {
      final t = _template([
        {
          'id': 'a',
          'type': 'text',
          'style': 'yok',
          'box': {'x': 20, 'y': 20, 'w': 50, 'h': 5},
        },
        {
          'id': 'b',
          'type': 'text',
          'style': 'caption',
          'box': {'x': 20, 'y': 30, 'w': 50, 'h': 1},
        },
        {
          'id': 'r',
          'type': 'rule',
          'color': 'mor',
          'box': {'x': 20, 'y': 40, 'w': 50, 'h': 0},
        },
      ]);
      final issues = TemplateValidator.validate(t, _styles);
      expect(issues, contains(contains('bilinmeyen stil "yok"')));
      expect(issues, contains(contains('bir satır için kısa')));
      expect(issues, contains(contains('bilinmeyen renk "mor"')));
    });

    test('Baskı türü sosyal biçimde, sosyal tür baskı biçiminde olamaz', () {
      const t = Template(
        id: 'x',
        name: LocalizedText({'en': 'x'}),
        kind: TemplateKind.inner,
        format: CanvasFormat.story,
        family: 'x',
        background: 'paper',
        elements: [],
      );
      expect(TemplateValidator.validate(t, _styles), hasLength(1));
    });
  });

  group('Geometri ve biçimler', () {
    test('Dönmüş kutunun kapladığı alan', () {
      const b = Box(x: 0, y: 0, w: 10, h: 20, rotation: 90);
      final r = b.rotatedBounds;
      expect(r.width, closeTo(20, 1e-9));
      expect(r.height, closeTo(10, 1e-9));
      expect(r.left, closeTo(-5, 1e-9));
    });

    test('Sosyal biçimlerin piksel ölçüleri', () {
      expect(CanvasFormat.story.pixelSize, (1080, 1920));
      expect(CanvasFormat.post.pixelSize, (1080, 1350));
      expect(CanvasFormat.square.pixelSize, (1080, 1080));
    });

    test('A5 güvenli alanı 10 mm içeride', () {
      expect(CanvasFormat.a5.safeArea, const Rect2(10, 10, 138, 200));
    });
  });
}
