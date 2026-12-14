import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/data/issue_library.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/pdf/pdf_fonts.dart';
import '../../core/pdf/reading_pdf.dart';

/// Derginin okuma PDF'ini geçici klasöre yazar. Fotoğraflar cihazdan çıkmaz; dosyayı
/// nereye göndereceğine kullanıcı paylaşım sayfasında karar verir.
Future<File> exportReadingPdf({
  required IssueLibrary library,
  required Issue issue,
  required String fileName,
  required String creator,
}) async {
  final fonts = await PdfFontSet.load(rootBundle.load);
  final store = library.store;
  final bytes = await ReadingPdf.build(
    issue: issue,
    catalog: library.catalog,
    fonts: fonts,
    creator: creator,
    pathOf: (p) => store.photoFile(issue.id, p).path,
    read: (path) async {
      final f = File(path);
      return await f.exists() ? f.readAsBytes() : null;
    },
  );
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
