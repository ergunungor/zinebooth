import 'dart:io';

import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:zine/core/pdf/pdf_fonts.dart';

/// Sayfa motoru testleri için: uygulamanın gerçek fontlarını ve tarih verisini yükler.
/// Testler varsayılan olarak "Ahem" fontuyla çalışır; ölçümler uygulamadakiyle aynı olsun
/// diye gerçek dosyalar yüklenir.
Future<void> setUpPageEngine() async {
  // Aile → dosyalar, PDF'in font listesinden: yeni font eklenince burası da güncel kalır.
  final families = <String, Set<String>>{};
  for (final (family, weight, italic) in PdfFontSet.faces) {
    (families[family] ??= {}).add(PdfFontSet.assetFor(family, weight, italic));
  }
  for (final e in families.entries) {
    final loader = FontLoader(e.key);
    for (final path in e.value) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
  await initializeDateFormatting();
}
