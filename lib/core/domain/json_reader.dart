/// Şablon ve dergi JSON'unu okurken yolu gösteren hata.
///
/// Örnek: `stamps_4.json: elements[2].box.w: sayı bekleniyordu, "abc" geldi`.
class JsonFormatException implements Exception {
  const JsonFormatException(this.path, this.message);

  final String path;
  final String message;

  @override
  String toString() => '$path: $message';
}

/// Bir JSON nesnesini yol bilgisiyle okur. Yanlış tip ya da eksik alan
/// [JsonFormatException] fırlatır; hata mesajı hangi alanın bozuk olduğunu söyler.
class JsonReader {
  JsonReader(Object? value, this.path) : _map = _asMap(value, path);

  final Map<String, Object?> _map;
  final String path;

  static Map<String, Object?> _asMap(Object? value, String path) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return value.cast<String, Object?>();
    throw JsonFormatException(
      path,
      'nesne bekleniyordu, ${_describe(value)} geldi',
    );
  }

  static String _describe(Object? v) => v == null ? 'boş değer' : '"$v"';

  bool has(String key) => _map.containsKey(key) && _map[key] != null;

  Iterable<String> get keys => _map.keys;

  String _p(String key) => '$path.$key';

  Object? raw(String key) => _map[key];

  T _required<T>(String key, String expected) {
    final v = _map[key];
    if (v is T) return v;
    if (v == null) throw JsonFormatException(_p(key), 'zorunlu alan eksik');
    throw JsonFormatException(
      _p(key),
      '$expected bekleniyordu, ${_describe(v)} geldi',
    );
  }

  String string(String key) => _required<String>(key, 'metin');

  String? optString(String key) => has(key) ? string(key) : null;

  double number(String key) => _required<num>(key, 'sayı').toDouble();

  double optNumber(String key, double fallback) =>
      has(key) ? number(key) : fallback;

  int integer(String key) {
    final v = number(key);
    if (v != v.roundToDouble()) {
      throw JsonFormatException(_p(key), 'tam sayı bekleniyordu, $v geldi');
    }
    return v.toInt();
  }

  bool optBool(String key, bool fallback) =>
      has(key) ? _required<bool>(key, 'true/false') : fallback;

  JsonReader object(String key) =>
      JsonReader(_map[key] ?? _missing(key), _p(key));

  JsonReader? optObject(String key) => has(key) ? object(key) : null;

  Never _missing(String key) =>
      throw JsonFormatException(_p(key), 'zorunlu alan eksik');

  /// Liste; her öğe [read] ile, kendi yoluyla (`key[i]`) okunur.
  List<T> list<T>(String key, T Function(Object? item, String path) read) {
    final v = _map[key];
    if (v == null) throw JsonFormatException(_p(key), 'zorunlu alan eksik');
    if (v is! List) {
      throw JsonFormatException(
        _p(key),
        'liste bekleniyordu, ${_describe(v)} geldi',
      );
    }
    return [for (var i = 0; i < v.length; i++) read(v[i], '${_p(key)}[$i]')];
  }

  /// Anahtarları metin olan nesne; her değer [read] ile okunur.
  Map<String, T> map<T>(
    String key,
    T Function(Object? item, String path) read,
  ) {
    if (!has(key)) return const {};
    final m = object(key);
    return {for (final k in m._map.keys) k: read(m._map[k], m._p(k))};
  }

  /// [values] içinden adı eşleşen enum değeri.
  T enumValue<T extends Enum>(String key, List<T> values) {
    final name = string(key);
    for (final v in values) {
      if (v.name == name) return v;
    }
    throw JsonFormatException(
      _p(key),
      '"$name" geçersiz; şunlardan biri olmalı: ${values.map((v) => v.name).join(', ')}',
    );
  }

  T optEnum<T extends Enum>(String key, List<T> values, T fallback) =>
      has(key) ? enumValue(key, values) : fallback;
}
