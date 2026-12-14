import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:zine/core/domain/geometry.dart';
import 'package:zine/core/domain/issue/issue.dart';
import 'package:zine/core/domain/template/page_style.dart';
import 'package:zine/core/domain/template/template.dart';
import 'package:zine/core/page_engine/draw_list.dart';
import 'package:zine/core/page_engine/page_content.dart';
import 'package:zine/core/page_engine/page_layout.dart';
import 'package:zine/core/pdf/pdf_fonts.dart';
import 'package:zine/core/pdf/pdf_page_painter.dart';

import '../../helpers/page_test_setup.dart';

final _template = Template.fromJson({
  'id': 't',
  'name': {'tr': 'T', 'en': 'T'},
  'kind': 'inner',
  'format': 'a5',
  'family': 'test',
  'background': 'card',
  'elements': [
    {
      'id': 'photo',
      'type': 'photo',
      'shape': 'circle',
      'box': {'x': 24, 'y': 40, 'w': 100, 'h': 100},
    },
  ],
}, 't');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(setUpPageEngine);
  const engine = PageLayoutEngine(styles: PageStyleSheet({}));

  DrawList layout({required bool withPhoto}) {
    final page = IssuePage(
      id: 'p',
      templateId: 't',
      photos: {if (withPhoto) 'photo': const PhotoFill(photoId: 'a')},
    );
    final issue = Issue(
      id: 'i',
      title: 'Yılımız',
      number: 1,
      languageCode: 'tr',
      createdAt: DateTime.utc(2026, 12, 1),
      updatedAt: DateTime.utc(2026, 12, 1),
      photos: {
        'a': const PhotoAsset(
          id: 'a',
          fileName: 'a.jpg',
          previewFileName: 'a_s.jpg',
          widthPx: 4000,
          heightPx: 3000,
        ),
      },
      pages: [page],
    );
    return engine.layout(
      _template,
      PageContent.resolve(
        issue: issue,
        page: page,
        template: _template,
        strings: PageStrings('tr'),
        pageNumber: 1,
      ),
    );
  }

  test('Şablonda shape: circle okunur', () {
    final slot = _template.elements.single as PhotoSlotElement;
    expect(slot.shape, PhotoShape.circle);
  });

  test('Dolu yuva elips kırpmalı, fotoğraf daireyi kaplar', () {
    final op = layout(withPhoto: true).ops.single as ImageOp;
    expect(op.oval, isTrue);
    expect(op.clip, const Rect2(24, 40, 124, 140));
    // 4:3 fotoğraf kare yuvayı yükseklikten kaplar, yanlardan taşar.
    expect(op.dest.height, 100);
    expect(op.dest.width, closeTo(133.33, 0.01));
  });

  test('Boş yuva editörde daire, baskıda yok', () {
    final op = layout(withPhoto: false).ops.single as PathOp;
    expect(op.printable, isFalse);
    expect(op.path.controlBounds, const Rect2(24, 40, 124, 140));
    expect(op.path.commands.whereType<CubicTo>(), hasLength(4));
  });

  test('PDF: kırpma elipsle (Bezier eğrileri) çizilir', () async {
    final fonts = await PdfFontSet.load(
      (p) async => ByteData.sublistView(File(p).readAsBytesSync()),
    );
    final doc = PdfDocument(compress: false);
    PdfPagePainter(
      fonts: fonts.bind(doc),
      images: const {},
    ).addPage(doc, layout(withPhoto: true));
    final pdf = latin1.decode(await doc.save());
    expect(' c '.allMatches(pdf).length, greaterThanOrEqualTo(4));
  });
}
