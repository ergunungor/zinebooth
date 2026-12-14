import 'dart:typed_data';

import 'package:pdf/pdf.dart';

import '../data/template_catalog.dart';
import '../domain/issue/issue.dart';
import '../domain/print_spec.dart';
import '../domain/template/template.dart';
import '../page_engine/draw_list.dart';
import '../page_engine/issue_layout.dart';
import '../page_engine/page_content.dart';
import '../page_engine/page_layout.dart';
import 'booklet_order.dart';
import 'pdf_fonts.dart';
import 'pdf_page_painter.dart';
import 'pdf_photos.dart';

/// Kitapçık PDF'i (TEMPLATES_AND_PRINT.md §3, karar 30): her PDF sayfası yatay bir
/// A4'ün bir yüzü, üzerinde baskı sırasıyla yan yana iki A5 sayfa. Çift taraflı, kısa
/// kenardan çevirerek basılıp ortadan katlanınca sayfalar okuma sırasına gelir.
///
/// Sayfa sayısı 4'ün katı değilse temanın notlar sayfası arka kapaktan önce eklenir.
/// Sayfalar okuma PDF'iyle ve ekranla aynı fonksiyondan çizilir.
abstract final class BookletPdf {
  /// Kitapçığın okuma sırasındaki sayfaları (notlar dahil).
  static List<DrawList> pages(Issue issue, TemplateCatalog catalog) {
    final laid = <(int, DrawList)>[
      for (var i = 0; i < issue.pages.length; i++)
        if (layoutIssuePage(issue, i, catalog) case final list?) (i, list),
    ];
    final endsWithBack =
        laid.isNotEmpty &&
        catalog[issue.pages[laid.last.$1].templateId]?.kind ==
            TemplateKind.back;
    final order = BookletOrder.padded(laid.length, endsWithBack: endsWithBack);
    final notes = catalog.notesFor(issue.themeId);
    return [
      for (final (position, slot) in order.indexed)
        if (slot != null)
          laid[slot].$2
        else if (notes != null)
          _notes(issue, notes, catalog, position + 1),
    ];
  }

  static DrawList _notes(
    Issue issue,
    Template template,
    TemplateCatalog catalog,
    int pageNumber,
  ) {
    final page = IssuePage(id: 'notes-$pageNumber', templateId: template.id);
    final content = PageContent.resolve(
      issue: issue,
      page: page,
      template: template,
      strings: PageStrings(issue.languageCode),
      pageNumber: pageNumber,
      templateOf: (id) => catalog[id],
    );
    return PageLayoutEngine(styles: catalog.styles).layout(template, content);
  }

  /// [pathOf] fotoğrafın tam çözünürlüklü dosyası; [read] dosyayı okur (yoksa null).
  static Future<Uint8List> build({
    required Issue issue,
    required TemplateCatalog catalog,
    required PdfFontSet fonts,
    required String Function(PhotoAsset) pathOf,
    required Future<Uint8List?> Function(String path) read,
    required String creator,
    JpegShrinker shrink = PdfPhotos.shrinkJpeg,
  }) async {
    final list = pages(issue, catalog);
    final document = PdfDocument();
    PdfInfo(document, title: issue.title, creator: creator, producer: creator);
    final images = await PdfPhotos.embed(
      document,
      shortSides: PdfPhotos.shortSides(list, issue.photos),
      photos: issue.photos,
      pathOf: pathOf,
      read: read,
      shrink: shrink,
    );
    final painter = PdfPagePainter(fonts: fonts.bind(document), images: images);
    // İki sayfa kâğıdın ortasında yan yana; katlama çizgisi tam ortada.
    const w = PrintSpec.pageWidthMm, h = PrintSpec.pageHeightMm;
    const left = (PrintSpec.sheetWidthMm - 2 * w) / 2;
    const top = (PrintSpec.sheetHeightMm - h) / 2;
    if (list.length % 4 == 0) {
      for (final (l, r) in BookletOrder.faces(list.length)) {
        painter.addSheet(
          document,
          PrintSpec.sheetWidthMm,
          PrintSpec.sheetHeightMm,
          [(list[l], left, top), (list[r], left + w, top)],
        );
      }
    }
    return document.save();
  }
}
