import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:zine/core/design_system/tokens/app_palette.dart';
import 'package:zine/core/domain/template/page_style.dart';
import 'package:zine/core/domain/template/template.dart';
import 'package:zine/core/domain/template/template_validator.dart';
import 'package:zine/core/page_engine/draw_list.dart';
import 'package:zine/core/page_engine/page_content.dart';
import 'package:zine/core/page_engine/page_layout.dart';
import 'package:zine/core/pdf/pdf_fonts.dart';
import 'package:zine/core/pdf/pdf_page_painter.dart';

Template _template(List<Map<String, Object?>> elements) => Template.fromJson({
  'id': 't',
  'name': {'tr': 'T', 'en': 'T'},
  'kind': 'inner',
  'format': 'a5',
  'family': 'test',
  'background': 'card',
  'elements': elements,
}, 't');

/// Alt yarıyı kaplayan karartma: altta %85 mürekkep, ortada saydam. Kenara kadar.
const _scrim = {
  'id': 'scrim',
  'type': 'gradient',
  'from': 'bottom',
  'box': {'x': -3, 'y': 105, 'w': 154, 'h': 108},
  'stops': [
    {'color': 'ink', 'opacity': 0.85, 'at': 0},
    {'color': 'ink', 'opacity': 0, 'at': 1},
  ],
};

/// Dairesel ışıma: ortası kırmızı, kenarı saydam.
const _glow = {
  'id': 'glow',
  'type': 'gradient',
  'shape': 'radial',
  'box': {'x': 20, 'y': 20, 'w': 100, 'h': 100},
  'stops': [
    {'color': 'postalRed', 'at': 0},
    {'color': 'postalRed', 'opacity': 0, 'at': 0.7},
  ],
};

void main() {
  const styles = PageStyleSheet({});

  test('Okuma ve doğrulama', () {
    final t = _template([_scrim, _glow]);
    expect(TemplateValidator.validate(t, styles), isEmpty);
    final g = t.elements.first as GradientElement;
    expect(g.shape, GradientShape.linear);
    expect(g.from, GradientEdge.bottom);
    expect(g.stops.map((s) => s.opacity), [0.85, 0]);

    List<String> issuesFor(List<Object> stops) => TemplateValidator.validate(
      _template([
        {..._glow, 'stops': stops},
      ]),
      styles,
    );
    expect(
      issuesFor([
        {'color': 'ink', 'at': 0},
      ]),
      contains(contains('iki durak')),
    );
    expect(
      issuesFor([
        {'color': 'ink', 'at': 0.6},
        {'color': 'ink', 'at': 0.2},
      ]),
      contains(contains('artan')),
    );
    expect(
      issuesFor([
        {'color': 'ink', 'opacity': 2, 'at': 0},
        {'color': 'mor', 'at': 1},
      ]),
      allOf(contains(contains('saydamlık')), contains(contains('"mor"'))),
    );
  });

  test('Dairesel geçişin merkezi kutunun dışında olabilir', () {
    final t = _template([
      {
        ..._glow,
        'center': {'x': -3, 'y': -3},
        'radius': 90,
      },
    ]);
    expect(TemplateValidator.validate(t, styles), isEmpty);
    final op =
        const PageLayoutEngine(styles: styles)
                .layout(t, const PageContent(languageCode: 'tr'))
                .ops
                .single
            as GradientOp;
    expect((op.x0, op.y0, op.radius), (-3.0, -3.0, 90.0));
    expect(
      TemplateValidator.validate(
        _template([
          {..._scrim, 'radius': 0},
        ]),
        styles,
      ),
      allOf(
        contains(contains('yalnızca dairesel')),
        contains(contains('yarıçap')),
      ),
    );
  });

  test('Kenara yakın biten karartma reddedilir (baskıda kusur)', () {
    final issues = TemplateValidator.validate(
      _template([
        {
          ..._scrim,
          'box': {'x': 2, 'y': 105, 'w': 144, 'h': 105},
        },
      ]),
      styles,
    );
    expect(issues, isNotEmpty);
  });

  test(
    'Düzen: doğrusal alttan üste, dairesel ortadan; renkler saydamlıklı',
    () {
      final list = const PageLayoutEngine(styles: styles).layout(
        _template([_scrim, _glow]),
        const PageContent(languageCode: 'tr'),
      );
      final [scrim, glow] = list.ops.cast<GradientOp>();
      expect(scrim.radial, isFalse);
      expect(
        (scrim.x0, scrim.y0, scrim.x1, scrim.y1),
        (74.0, 213.0, 74.0, 105.0),
      );
      expect(scrim.colors, [
        AppPalette.ink.withValues(alpha: 0.85).toARGB32(),
        AppPalette.ink.withValues(alpha: 0).toARGB32(),
      ]);
      expect(scrim.stops, [0, 1]);
      expect(glow.radial, isTrue);
      expect((glow.x0, glow.y0, glow.radius), (70.0, 70.0, 50.0));
      expect(glow.colors.first >>> 24, 0xFF);
    },
  );

  test('PDF: renk gölgelendirmesi ve saydamlık için yumuşak maske', () async {
    final fonts = await PdfFontSet.load(
      (p) async => ByteData.sublistView(File(p).readAsBytesSync()),
    );
    var n = 0;
    Future<String> render(List<Map<String, Object?>> elements) async {
      final list = const PageLayoutEngine(styles: styles)
          .layout(_template(elements), const PageContent(languageCode: 'tr'));
      final doc = PdfDocument(compress: false);
      PdfPagePainter(
        fonts: fonts.bind(doc),
        images: const {},
      ).addPage(doc, list);
      final bytes = await doc.save();
      // İsteğe bağlı görsel kontrol: GRADIENT_PDF=yol ile dosyaya yazılır.
      if (Platform.environment['GRADIENT_PDF'] case final path?) {
        File(path.replaceFirst('.pdf', '_${n++}.pdf')).writeAsBytesSync(bytes);
      }
      return latin1.decode(bytes);
    }

    final both = await render([_scrim, _glow]);
    expect(both, contains('/ShadingType 2'));
    expect(both, contains('/ShadingType 3'));
    expect(both, contains('/SMask'));
    expect(both, contains('/Luminosity'));

    // Saydamlığı olmayan geçişte maske gerekmez.
    final opaque = await render([
      {
        ..._glow,
        'stops': [
          {'color': 'postalRed', 'at': 0},
          {'color': 'ink', 'at': 1},
        ],
      },
    ]);
    expect(opaque, contains('/ShadingType 3'));
    expect(opaque, isNot(contains('/SMask')));
  });
}
