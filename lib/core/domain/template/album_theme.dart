import 'package:flutter/foundation.dart';

import '../json_reader.dart';
import '../localized_text.dart';

/// Albüm şablonu (karar 22): bir albümün karakteri. Hangi sayfalarla açıldığını ve hangi
/// sayfa şablonlarının eklenebileceğini tanımlar. Yeni tema yeni bir JSON dosyasıdır.
@immutable
class AlbumTheme {
  const AlbumTheme({
    required this.id,
    required this.name,
    required this.description,
    required this.startPages,
    required this.pages,
    this.notes,
    this.socials = const [],
    this.available = true,
  });

  factory AlbumTheme.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    List<String> ids(String key) => r.list(key, (v, p) {
      if (v is String) return v;
      throw JsonFormatException(p, 'şablon kimliği bekleniyordu');
    });
    return AlbumTheme(
      id: r.string('id'),
      name: LocalizedText.fromJson(r.raw('name'), '$path.name'),
      description: LocalizedText.fromJson(
        r.raw('description'),
        '$path.description',
      ),
      startPages: ids('startPages'),
      pages: ids('pages'),
      notes: r.optString('notes'),
      socials: r.has('socials') ? ids('socials') : const [],
      available: r.optBool('available', true),
    );
  }

  /// Albüm bu kimlikle saklanır; değişmez.
  final String id;
  final LocalizedText name;

  /// Tema seçicide adın altında görünen kısa tarif.
  final LocalizedText description;

  /// Yeni albüm bu sayfa şablonlarıyla, bu sırayla açılır (4'ün katı önerilir).
  final List<String> startPages;

  /// Bu albüme eklenebilecek sayfa şablonları ([startPages] dahil).
  final List<String> pages;

  /// Kitapçıkta sayfa sayısını 4'e tamamlayan notlar sayfası (karar 30). Verilmezse
  /// ortak notlar sayfası ([TemplateCatalog.commonNotesId]).
  final String? notes;

  /// Albümden çıkan sosyal şablonlar (karar 41), gösterim sırasıyla. Biçim
  /// (story, gönderi) şablondan gelir.
  final List<String> socials;

  /// Yanlışsa seçicide "Yakında" görünür, seçilemez.
  final bool available;

  /// Teması olmayan (karar 22'den önce açılmış) albümler.
  static const String classicId = 'classic';
}
