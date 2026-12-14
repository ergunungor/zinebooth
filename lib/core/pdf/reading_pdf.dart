import 'dart:typed_data';

import 'package:pdf/pdf.dart';

import '../data/template_catalog.dart';
import '../domain/issue/issue.dart';
import '../page_engine/draw_list.dart';
import '../page_engine/issue_layout.dart';
import 'pdf_fonts.dart';
import 'pdf_page_painter.dart';
import 'pdf_photos.dart';

/// Okuma PDF'i (karar 27): sayfalar okuma sırasıyla, kesim boyutunda (A5, taşma payı
/// yok). Sayfa düzeni okuma ekranıyla aynı fonksiyondan gelir ([layoutIssuePage]).
abstract final class ReadingPdf {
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
    final pages = <DrawList>[
      for (var i = 0; i < issue.pages.length; i++)
        ?layoutIssuePage(issue, i, catalog),
    ];
    final document = PdfDocument();
    // Belgeye eklenmesi yeter; kaydederken /Info olarak yazılır.
    PdfInfo(document, title: issue.title, creator: creator, producer: creator);
    final images = await PdfPhotos.embed(
      document,
      shortSides: PdfPhotos.shortSides(pages, issue.photos),
      photos: issue.photos,
      pathOf: pathOf,
      read: read,
      shrink: shrink,
    );
    final painter = PdfPagePainter(fonts: fonts.bind(document), images: images);
    for (final page in pages) {
      painter.addPage(document, page);
    }
    return document.save();
  }
}
