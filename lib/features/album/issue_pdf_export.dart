import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/data/issue_library.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/pdf/pdf_fonts.dart';
import '../../core/pdf/booklet_pdf.dart';
import '../../core/pdf/reading_pdf.dart';

/// PDF türü (karar 30): okuma sırasıyla A5 sayfalar ya da baskı kitapçığı.
enum PdfKind { reading, booklet }

/// Derginin PDF'ini geçici klasöre yazar. Fotoğraflar cihazdan çıkmaz; dosyayı
/// nereye göndereceğine kullanıcı paylaşım sayfasında karar verir.
Future<File> exportIssuePdf({
  required IssueLibrary library,
  required Issue issue,
  required PdfKind kind,
  required String fileName,
  required String creator,
}) async {
  final fonts = await PdfFontSet.load(rootBundle.load);
  final store = library.store;
  String pathOf(PhotoAsset p) => store.photoFile(issue.id, p).path;
  Future<Uint8List?> read(String path) async {
    final f = File(path);
    return await f.exists() ? f.readAsBytes() : null;
  }

  final bytes = switch (kind) {
    PdfKind.reading => await ReadingPdf.build(
      issue: issue,
      catalog: library.catalog,
      fonts: fonts,
      creator: creator,
      pathOf: pathOf,
      read: read,
    ),
    PdfKind.booklet => await BookletPdf.build(
      issue: issue,
      catalog: library.catalog,
      fonts: fonts,
      creator: creator,
      pathOf: pathOf,
      read: read,
    ),
  };
  return _write(bytes, fileName);
}

/// Seçilen tabakaları sırayla tek okuma PDF'inde geçici klasöre yazar.
Future<File> exportSheetsPdf({
  required IssueLibrary library,
  required List<Issue> sheets,
  required String fileName,
  required String creator,
}) async {
  final fonts = await PdfFontSet.load(rootBundle.load);
  final store = library.store;
  // Fotoğraf hangi tabakanınsa dosyası onun klasöründe.
  final owner = {
    for (final s in sheets)
      for (final id in s.photos.keys) id: s.id,
  };
  final bytes = await ReadingPdf.buildMany(
    issues: sheets,
    title: fileName,
    catalog: library.catalog,
    fonts: fonts,
    creator: creator,
    pathOf: (p) => store.photoFile(owner[p.id]!, p).path,
    read: (path) async {
      final f = File(path);
      return await f.exists() ? f.readAsBytes() : null;
    },
  );
  return _write(bytes, fileName);
}

Future<File> _write(List<int> bytes, String fileName) async {
  final dir = Directory('${(await getTemporaryDirectory()).path}/pdf');
  // Önceki dışa aktarmalar silinir; geçici klasör büyümesin.
  if (await dir.exists()) await dir.delete(recursive: true);
  await dir.create(recursive: true);
  final file = File('${dir.path}/${safeFileName(fileName)}.pdf');
  await file.writeAsBytes(bytes, flush: true);
  return file;
}

/// Dosya adında yasak karakterler (/, :, \ vb.) boşluğa çevrilir.
String safeFileName(String name) {
  final cleaned = name
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return cleaned.isEmpty ? 'zine' : cleaned;
}
