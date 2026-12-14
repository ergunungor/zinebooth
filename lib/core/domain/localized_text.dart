import 'package:flutter/foundation.dart';

import 'json_reader.dart';

/// Şablon verisindeki iki dilli metin: `{"tr": "...", "en": "..."}`.
///
/// Arayüz metinleri ARB'den gelir; bu sınıf yalnızca şablon paketleriyle gelen metinler
/// (şablon adı, varsayılan metin) içindir, çünkü paketler kod değişmeden eklenebilmeli.
@immutable
class LocalizedText {
  const LocalizedText(this.values);

  factory LocalizedText.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    final values = {for (final key in r.keys) key: r.string(key)};
    if (!values.containsKey('en')) {
      throw JsonFormatException(path, '"en" zorunlu (yedek dil)');
    }
    return LocalizedText(values);
  }

  /// Dil kodu → metin. `en` her zaman vardır.
  final Map<String, String> values;

  /// [languageCode] yoksa İngilizce.
  String resolve(String languageCode) => values[languageCode] ?? values['en']!;

  @override
  bool operator ==(Object other) =>
      other is LocalizedText && mapEquals(other.values, values);

  @override
  int get hashCode => Object.hashAllUnordered(
    values.entries.map((e) => Object.hash(e.key, e.value)),
  );
}
