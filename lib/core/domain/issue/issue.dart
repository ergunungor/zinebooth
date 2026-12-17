import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../geo_point.dart';
import '../json_reader.dart';
import '../template/album_theme.dart';

/// Dergi verisinin şema sürümü. Yapı değişirse artar ve okuyucu eski sürümü taşır.
const int issueSchemaVersion = 1;

/// Yerel kimlik üretici (paket eklemeden). 12 onaltılık karakter; bir cihazdaki
/// dergi/sayfa/fotoğraf sayısı için çakışma olasılığı ihmal edilebilir.
abstract final class LocalId {
  static final math.Random _random = math.Random.secure();

  static String next() =>
      List.generate(12, (_) => _random.nextInt(16).toRadixString(16)).join();
}

/// Fotoğrafın yuva içindeki kırpması (karar 4 ve PRODUCT.md "kaydır, yakınlaştır").
///
/// Yuvanın boyutundan bağımsızdır: fotoğrafın hangi noktası yuvanın merkezine gelir
/// ([centerX], [centerY]; fotoğraf genişliği/yüksekliğinin oranı, 0..1) ve "cover"
/// yerleşime göre ne kadar yakın ([zoom] ≥ 1). Merkezin, yuvayı boş bırakmayacak
/// şekilde sınırlanması sayfa motorunun işidir (yuvanın oranına bağlı).
@immutable
class Crop {
  const Crop({this.centerX = 0.5, this.centerY = 0.5, this.zoom = 1})
    : assert(zoom >= 1);

  factory Crop.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    final cx = r.number('cx');
    final cy = r.number('cy');
    final zoom = r.number('zoom');
    if (zoom < 1) {
      throw JsonFormatException('$path.zoom', '1 ya da daha büyük olmalı');
    }
    if (cx < 0 || cx > 1 || cy < 0 || cy > 1) {
      throw JsonFormatException(path, 'cx ve cy 0 ile 1 arasında olmalı');
    }
    return Crop(centerX: cx, centerY: cy, zoom: zoom);
  }

  static const Crop centered = Crop();

  final double centerX;
  final double centerY;
  final double zoom;

  Map<String, Object?> toJson() => {'cx': centerX, 'cy': centerY, 'zoom': zoom};

  @override
  bool operator ==(Object other) =>
      other is Crop &&
      other.centerX == centerX &&
      other.centerY == centerY &&
      other.zoom == zoom;

  @override
  int get hashCode => Object.hash(centerX, centerY, zoom);
}

/// Bir yuvaya yerleşmiş fotoğraf.
@immutable
class PhotoFill {
  const PhotoFill({required this.photoId, this.crop = Crop.centered});

  factory PhotoFill.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    return PhotoFill(
      photoId: r.string('photo'),
      crop: r.has('crop')
          ? Crop.fromJson(r.raw('crop'), '$path.crop')
          : Crop.centered,
    );
  }

  final String photoId;
  final Crop crop;

  Map<String, Object?> toJson() => {'photo': photoId, 'crop': crop.toJson()};

  @override
  bool operator ==(Object other) =>
      other is PhotoFill && other.photoId == photoId && other.crop == crop;

  @override
  int get hashCode => Object.hash(photoId, crop);
}

/// Derginin bir sayfası: hangi şablon ve kullanıcının içeriği.
@immutable
class IssuePage {
  const IssuePage({
    required this.id,
    required this.templateId,
    this.photos = const {},
    this.texts = const {},
    this.toggles = const {},
    this.textColors = const {},
    this.stampStyles = const {},
    this.boothStyles = const {},
    this.stickers = const [],
  });

  factory IssuePage.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    return IssuePage(
      id: r.string('id'),
      templateId: r.string('template'),
      photos: r.map('photos', PhotoFill.fromJson),
      texts: r.map('texts', (v, p) {
        if (v is String) return v;
        throw JsonFormatException(p, 'metin bekleniyordu');
      }),
      toggles: r.map('toggles', (v, p) {
        if (v is bool) return v;
        throw JsonFormatException(p, 'true/false bekleniyordu');
      }),
      textColors: r.map('colors', (v, p) {
        if (v is String) return v;
        throw JsonFormatException(p, 'renk adı bekleniyordu');
      }),
      stampStyles: r.map('stampStyles', (v, p) {
        if (v is String) return v;
        throw JsonFormatException(p, 'pul tipi adı bekleniyordu');
      }),
      boothStyles: r.map('boothStyles', (v, p) {
        if (v is String) return v;
        throw JsonFormatException(p, 'photobooth stili adı bekleniyordu');
      }),
      // Eski albümlerde alan yok (karar 38).
      stickers: r.has('stickers')
          ? r.list('stickers', PageSticker.fromJson)
          : const [],
    );
  }

  final String id;
  final String templateId;

  /// Yuva kimliği → fotoğraf.
  final Map<String, PhotoFill> photos;

  /// Metin anahtarı → kullanıcının yazdığı metin. Anahtar yoksa otomatik/varsayılan
  /// metin kullanılır; boş metin "bilerek boş bırakıldı" demektir.
  final Map<String, String> texts;

  /// Aç/kapa seçenekleri, ör. `s1.postmark` → false.
  final Map<String, bool> toggles;

  /// Metin alanı kimliği → kullanıcının seçtiği palet rengi. Yoksa stilin rengi.
  final Map<String, String> textColors;

  /// Pul kimliği → kullanıcının seçtiği pul tipi (`StampStyle` adı, karar 32). Yoksa
  /// şablondaki tip. Bilinmeyen ad çizimde şablondaki tipe düşer.
  final Map<String, String> stampStyles;

  /// Şerit kimliği → kullanıcının seçtiği photobooth stili (karar 34).
  final Map<String, String> boothStyles;

  /// Kullanıcının sayfaya serbestçe eklediği pul ve şeritler (karar 38). Şablonun
  /// üstüne, eklenme sırasıyla çizilir. Fotoğrafları, başlıkları ve stilleri şablon
  /// öğeleriyle aynı yerde ([photos], [texts], [stampStyles], [boothStyles]) öğe
  /// kimliğiyle saklanır.
  final List<PageSticker> stickers;

  IssuePage copyWith({
    String? id,
    String? templateId,
    Map<String, PhotoFill>? photos,
    Map<String, String>? texts,
    Map<String, bool>? toggles,
    Map<String, String>? textColors,
    Map<String, String>? stampStyles,
    Map<String, String>? boothStyles,
    List<PageSticker>? stickers,
  }) {
    return IssuePage(
      id: id ?? this.id,
      templateId: templateId ?? this.templateId,
      photos: photos ?? this.photos,
      texts: texts ?? this.texts,
      toggles: toggles ?? this.toggles,
      textColors: textColors ?? this.textColors,
      stampStyles: stampStyles ?? this.stampStyles,
      boothStyles: boothStyles ?? this.boothStyles,
      stickers: stickers ?? this.stickers,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'template': templateId,
    if (photos.isNotEmpty)
      'photos': {for (final e in photos.entries) e.key: e.value.toJson()},
    if (texts.isNotEmpty) 'texts': texts,
    if (toggles.isNotEmpty) 'toggles': toggles,
    if (textColors.isNotEmpty) 'colors': textColors,
    if (stampStyles.isNotEmpty) 'stampStyles': stampStyles,
    if (boothStyles.isNotEmpty) 'boothStyles': boothStyles,
    if (stickers.isNotEmpty) 'stickers': [for (final s in stickers) s.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      other is IssuePage &&
      other.id == id &&
      other.templateId == templateId &&
      mapEquals(other.photos, photos) &&
      mapEquals(other.texts, texts) &&
      mapEquals(other.toggles, toggles) &&
      mapEquals(other.textColors, textColors) &&
      mapEquals(other.stampStyles, stampStyles) &&
      mapEquals(other.boothStyles, boothStyles) &&
      listEquals(other.stickers, stickers);

  @override
  int get hashCode => Object.hash(id, templateId, photos.length, texts.length);
}

/// Sayfaya eklenen öğenin türü (karar 38).
enum StickerKind { stamp, booth }

/// Eklenen öğenin hazır boyutu; ölçüler motordadır (`StickerGeometry`).
enum StickerSize { small, medium, large }

/// Sayfaya serbestçe eklenen bir pul ya da photobooth şeridi (karar 38). Konum,
/// öğenin merkezidir (mm, sayfanın sol üstünden); motor sayfanın içine sıkıştırır.
@immutable
class PageSticker {
  const PageSticker({
    required this.id,
    required this.kind,
    required this.x,
    required this.y,
    this.size = StickerSize.medium,
    this.rotation = 0,
    this.frames = 4,
  });

  /// İlk sürümün hazır eğimleri (sola/düz/sağa), derece olarak.
  static const Map<String, double> _legacyTilt = {'left': -3, 'right': 3};

  factory PageSticker.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    T pick<T extends Enum>(List<T> values, String key, T fallback) {
      final name = r.optString(key);
      return values.where((v) => v.name == name).firstOrNull ?? fallback;
    }

    return PageSticker(
      id: r.string('id'),
      kind: pick(StickerKind.values, 'kind', StickerKind.stamp),
      x: r.number('x'),
      y: r.number('y'),
      size: pick(StickerSize.values, 'size', StickerSize.medium),
      rotation: r.has('rotation')
          ? r.number('rotation')
          : _legacyTilt[r.optString('tilt')] ?? 0,
      frames: r.has('frames') ? r.number('frames').round().clamp(1, 4) : 4,
    );
  }

  /// Sayfa içinde benzersiz; şablon öğe kimlikleriyle çakışmaz (`st` öneki).
  final String id;
  final StickerKind kind;
  final double x;
  final double y;
  final StickerSize size;

  /// Saat yönünde derece; kullanıcı iki parmakla serbestçe döndürür.
  final double rotation;

  /// Şeridin kare sayısı (1–4, karar 42); pulda kullanılmaz.
  final int frames;

  /// Yeni öğe kimliklerinin öneki.
  static const String idPrefix = 'st';

  PageSticker copyWith({
    double? x,
    double? y,
    StickerSize? size,
    double? rotation,
  }) => PageSticker(
    id: id,
    kind: kind,
    x: x ?? this.x,
    y: y ?? this.y,
    size: size ?? this.size,
    rotation: rotation ?? this.rotation,
    frames: frames,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'x': x,
    'y': y,
    'size': size.name,
    'rotation': rotation,
    if (kind == StickerKind.booth && frames != 4) 'frames': frames,
  };

  @override
  bool operator ==(Object other) =>
      other is PageSticker &&
      other.id == id &&
      other.kind == kind &&
      other.x == x &&
      other.y == y &&
      other.size == size &&
      other.rotation == rotation &&
      other.frames == frames;

  @override
  int get hashCode => Object.hash(id, kind, x, y, size, rotation, frames);
}

/// Dergiye kopyalanmış bir fotoğraf (karar 4). Dosyalar derginin `photos/` klasöründe.
@immutable
class PhotoAsset {
  const PhotoAsset({
    required this.id,
    required this.fileName,
    this.previewFileName,
    required this.widthPx,
    required this.heightPx,
    this.takenAt,
    this.location,
    this.city,
  });

  factory PhotoAsset.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    final loc = r.optObject('location');
    return PhotoAsset(
      id: r.string('id'),
      fileName: r.string('file'),
      previewFileName: r.optString('preview'),
      widthPx: r.integer('w'),
      heightPx: r.integer('h'),
      takenAt: r.has('takenAt') ? _parseWallClock(r, 'takenAt') : null,
      location: loc == null
          ? null
          : GeoPoint(loc.number('lat'), loc.number('lon')),
      city: r.optString('city'),
    );
  }

  static DateTime _parseWallClock(JsonReader r, String key) {
    final raw = r.string(key);
    final value = DateTime.tryParse(raw);
    if (value == null || value.isUtc) {
      throw JsonFormatException(
        '${r.path}.$key',
        'saat dilimsiz tarih bekleniyordu, "$raw" geldi',
      );
    }
    return value;
  }

  final String id;

  /// Tam çözünürlük (PDF için).
  final String fileName;

  /// Küçük önizleme dosyası. Şimdilik üretilmiyor: ekran orijinali küçülterek çözer
  /// (DECISIONS.md, karar 17). Cihazda yavaş kalırsa doldurulacak.
  final String? previewFileName;
  final int widthPx;
  final int heightPx;

  /// Çekildiği yerin duvar saati (saat dilimsiz).
  final DateTime? takenAt;
  final GeoPoint? location;

  /// Konumdan bulunan şehir; bulunamadıysa null.
  final String? city;

  PhotoAsset copyWith({String? city}) => PhotoAsset(
    id: id,
    fileName: fileName,
    previewFileName: previewFileName,
    widthPx: widthPx,
    heightPx: heightPx,
    takenAt: takenAt,
    location: location,
    city: city ?? this.city,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'file': fileName,
    if (previewFileName != null) 'preview': previewFileName,
    'w': widthPx,
    'h': heightPx,
    // Saat dilimsiz (yerel) DateTime ISO'su 'Z' içermez: duvar saati korunur.
    if (takenAt != null) 'takenAt': takenAt!.toIso8601String(),
    if (location != null)
      'location': {'lat': location!.latitude, 'lon': location!.longitude},
    if (city != null) 'city': city,
  };

  @override
  bool operator ==(Object other) =>
      other is PhotoAsset &&
      other.id == id &&
      other.fileName == fileName &&
      other.previewFileName == previewFileName &&
      other.widthPx == widthPx &&
      other.heightPx == heightPx &&
      other.takenAt == takenAt &&
      other.location == location &&
      other.city == city;

  @override
  int get hashCode => Object.hash(id, fileName, widthPx, heightPx, takenAt);
}

/// Kaydın türü: albüm ya da çıkartma kağıdına basılan pul tabakası (karar 33).
enum IssueKind {
  album,
  stampSheet,
  boothSheet,

  /// Serbest sosyal sayfa (karar 42): story ya da gönderi boyutunda tek sayfa, üstünde
  /// kullanıcının yerleştirdiği pul ve şeritler.
  board,
}

/// Bir dergi (PRODUCT.md §3).
@immutable
class Issue {
  const Issue({
    required this.id,
    required this.title,
    required this.number,
    required this.languageCode,
    required this.createdAt,
    required this.updatedAt,
    this.themeId = AlbumTheme.classicId,
    this.pages = const [],
    this.socials = const [],
    this.photos = const {},
    this.kind = IssueKind.album,
  });

  /// Okunan veri daha yeni bir uygulama sürümünden geliyorsa (bilinmeyen şema) hata.
  factory Issue.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    final version = r.integer('schemaVersion');
    if (version > issueSchemaVersion) {
      throw JsonFormatException(
        '$path.schemaVersion',
        'sürüm $version bu uygulamadan yeni (en fazla $issueSchemaVersion)',
      );
    }
    final photos = r.list('photos', PhotoAsset.fromJson);
    return Issue(
      id: r.string('id'),
      title: r.string('title'),
      number: r.integer('number'),
      languageCode: r.string('language'),
      createdAt: _parseUtc(r, 'createdAt'),
      updatedAt: _parseUtc(r, 'updatedAt'),
      // Karar 22'den önce açılmış albümlerde alan yok: klasik tema.
      themeId: r.optString('theme') ?? AlbumTheme.classicId,
      pages: r.list('pages', IssuePage.fromJson),
      // Karar 41'den önceki kayıtlarda alan yok.
      socials: r.has('socials')
          ? r.list('socials', IssuePage.fromJson)
          : const [],
      photos: {for (final p in photos) p.id: p},
      // Karar 33'ten önceki kayıtlarda alan yok: albüm.
      kind: r.optEnum('kind', IssueKind.values, IssueKind.album),
    );
  }

  static DateTime _parseUtc(JsonReader r, String key) {
    final raw = r.string(key);
    final value = DateTime.tryParse(raw);
    if (value == null) {
      throw JsonFormatException(
        '${r.path}.$key',
        'tarih bekleniyordu, "$raw" geldi',
      );
    }
    return value.toUtc();
  }

  final String id;
  final String title;

  /// Sayı numarası; her yeni dergi bir öncekinin bir fazlası.
  final int number;

  /// Dergi içeriğinin dili (damga ay kısaltmaları, büyük harf kuralı). Arayüz dilinden
  /// bağımsız olabilir.
  final String languageCode;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Albüm şablonu (karar 22); eklenebilecek sayfaları belirler.
  final String themeId;
  final List<IssuePage> pages;

  /// Sosyal sayfalar (karar 41): story ve gönderiler. Dergiye ve baskıya girmez;
  /// kullanıcı bir sosyal şablonu ilk düzenlediğinde buraya eklenir.
  final List<IssuePage> socials;
  final Map<String, PhotoAsset> photos;
  final IssueKind kind;

  /// Albüm değil: kesip yapıştırmalık tabaka ya da serbest sayfa.
  bool get isSheet => kind != IssueKind.album;

  Issue copyWith({
    String? title,
    List<IssuePage>? pages,
    List<IssuePage>? socials,
    Map<String, PhotoAsset>? photos,
    DateTime? updatedAt,
  }) {
    return Issue(
      id: id,
      title: title ?? this.title,
      number: number,
      languageCode: languageCode,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      themeId: themeId,
      pages: pages ?? this.pages,
      socials: socials ?? this.socials,
      photos: photos ?? this.photos,
      kind: kind,
    );
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': issueSchemaVersion,
    'id': id,
    'title': title,
    'number': number,
    'language': languageCode,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'theme': themeId,
    'pages': [for (final p in pages) p.toJson()],
    if (socials.isNotEmpty) 'socials': [for (final p in socials) p.toJson()],
    'photos': [for (final p in photos.values) p.toJson()],
    if (kind != IssueKind.album) 'kind': kind.name,
  };

  @override
  bool operator ==(Object other) =>
      other is Issue &&
      other.id == id &&
      other.title == title &&
      other.number == number &&
      other.languageCode == languageCode &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.themeId == themeId &&
      listEquals(other.pages, pages) &&
      listEquals(other.socials, socials) &&
      mapEquals(other.photos, photos) &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(id, title, number, pages.length);
}
