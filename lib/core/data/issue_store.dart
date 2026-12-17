import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/issue/issue.dart';
import 'photo_metadata.dart';

/// Okunamayan bir dergi klasörü. Diğer dergilerin listelenmesini engellemez.
@immutable
class IssueLoadFailure {
  const IssueLoadFailure(this.folder, this.error);

  final String folder;
  final Object error;

  @override
  String toString() => '$folder: $error';
}

/// Dergi listesi ve okunamayanlar.
@immutable
class IssueListing {
  const IssueListing(this.issues, this.failures);

  /// Son düzenlenen önce.
  final List<Issue> issues;
  final List<IssueLoadFailure> failures;
}

/// Dergilerin cihazdaki deposu (DECISIONS.md, karar 5).
///
/// Her dergi bir klasör: `<root>/<id>/issue.json` ve `<root>/<id>/photos/`. Kaydetme önce
/// geçici dosyaya yazar, sonra yeniden adlandırır: yazma yarıda kesilirse eski
/// `issue.json` sağlam kalır.
///
/// Aynı dergiye aynı anda iki kaydetme yapılmamalı; sırayı çağıran (editör) yönetir.
class IssueStore {
  IssueStore(this.root);

  /// Uygulamanın `Application Support` klasöründeki `issues/` (Dosyalar uygulamasında
  /// görünmez, cihaz yedeğine girer).
  static Future<IssueStore> open() async {
    final base = await getApplicationSupportDirectory();
    return IssueStore(Directory('${base.path}/issues'));
  }

  final Directory root;

  static const String _issueFile = 'issue.json';

  /// Uygulama ayarları (ör. varsayılan pul tipi), dergilerin yanında tek dosya.
  File get _prefsFile => File('${root.path}/prefs.json');

  /// Ayarları okur; dosya yoksa ya da bozuksa boş.
  Future<Map<String, Object?>> readPrefs() async {
    try {
      final json = jsonDecode(await _prefsFile.readAsString());
      return json is Map<String, Object?> ? json : const {};
    } catch (_) {
      return const {};
    }
  }

  Future<void> writePrefs(Map<String, Object?> prefs) async {
    await root.create(recursive: true);
    await _prefsFile.writeAsString(jsonEncode(prefs));
  }

  static const String _tempSuffix = '.tmp';
  static const String _photosDir = 'photos';
  static final RegExp _safeName = RegExp(r'^[A-Za-z0-9_-]+$');

  Directory issueDir(String issueId) {
    if (!_safeName.hasMatch(issueId)) {
      throw ArgumentError.value(issueId, 'issueId', 'geçersiz klasör adı');
    }
    return Directory('${root.path}/$issueId');
  }

  Directory _photos(String issueId) =>
      Directory('${issueDir(issueId).path}/$_photosDir');

  /// Fotoğrafın tam çözünürlüklü dosyası.
  File photoFile(String issueId, PhotoAsset photo) =>
      File('${_photos(issueId).path}/${photo.fileName}');

  Future<IssueListing> list() async {
    if (!await root.exists()) return const IssueListing([], []);
    final issues = <Issue>[];
    final failures = <IssueLoadFailure>[];
    await for (final entity in root.list()) {
      if (entity is! Directory) continue;
      final file = File('${entity.path}/$_issueFile');
      // issue.json'u olmayan klasör: hiç kaydedilmemiş (ör. kayıttan önce kapanmış).
      if (!await file.exists()) continue;
      final folder = entity.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      try {
        issues.add(await _read(file));
      } catch (e) {
        failures.add(IssueLoadFailure(folder, e));
      }
    }
    issues.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return IssueListing(issues, failures);
  }

  Future<Issue> load(String issueId) =>
      _read(File('${issueDir(issueId).path}/$_issueFile'));

  Future<Issue> _read(File file) async {
    final text = await file.readAsString();
    return Issue.fromJson(jsonDecode(text), file.path);
  }

  Future<void> save(Issue issue) async {
    final dir = issueDir(issue.id);
    await dir.create(recursive: true);
    final target = File('${dir.path}/$_issueFile');
    final temp = File('${target.path}$_tempSuffix');
    await temp.writeAsString(jsonEncode(issue.toJson()), flush: true);
    // Aynı klasörde yeniden adlandırma atomiktir: issue.json ya eski ya yeni hâlindedir.
    await temp.rename(target.path);
  }

  /// Dergiyi fotoğraflarıyla birlikte siler. Geri alınamaz; onayı arayüz alır.
  Future<void> delete(String issueId) async {
    final dir = issueDir(issueId);
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  /// Seçicinin verdiği dosyayı dergiye kopyalar (karar 4) ve bilgilerini okur.
  ///
  /// Dönen fotoğraf henüz dergiye eklenmemiştir: çağıran ekleyip [save] eder.
  Future<PhotoAsset> importPhoto(String issueId, String sourcePath) async {
    final id = LocalId.next();
    final dot = sourcePath.lastIndexOf('.');
    final ext = dot > sourcePath.lastIndexOf('/') && dot >= 0
        ? sourcePath.substring(dot).toLowerCase()
        : '.jpg';
    final fileName = '$id$ext';
    final photos = _photos(issueId);
    await photos.create(recursive: true);
    final copy = await File(sourcePath).copy('${photos.path}/$fileName');

    try {
      final bytes = await copy.readAsBytes();
      final (width, height) = await _orientedSize(bytes);
      final meta = await PhotoMetadataReader.read(bytes);
      return PhotoAsset(
        id: id,
        fileName: fileName,
        widthPx: width,
        heightPx: height,
        takenAt: meta.takenAt,
        location: meta.location,
      );
    } catch (_) {
      // Okunamayan dosya dergide yer kaplamasın.
      await copy.delete();
      rethrow;
    }
  }

  /// Görselin ekranda görünen (EXIF yönü uygulanmış) ölçüsü, görseli çözmeden.
  /// Flutter'ın görsel tanımlayıcısı yönü zaten uygular (testle doğrulandı).
  static Future<(int, int)> _orientedSize(Uint8List bytes) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    try {
      final d = await ui.ImageDescriptor.encoded(buffer);
      final size = (d.width, d.height);
      d.dispose();
      return size;
    } finally {
      buffer.dispose();
    }
  }

  /// Hiçbir sayfada kullanılmayan fotoğrafları dergiden ve diskten siler; güncellenmiş
  /// dergiyi kaydedip döndürür. Editörden çıkarken çağrılır (her kayıtta değil: yeni
  /// eklenen ama henüz yerleşmemiş bir fotoğraf silinmesin).
  Future<Issue> removeUnusedPhotos(Issue issue) async {
    final used = {
      // Sosyal sayfalar da albümün fotoğraflarını kullanır (karar 41).
      for (final page in [...issue.pages, ...issue.socials])
        for (final fill in page.photos.values) fill.photoId,
    };
    final kept = {
      for (final e in issue.photos.entries)
        if (used.contains(e.key)) e.key: e.value,
    };
    final updated = kept.length == issue.photos.length
        ? issue
        : issue.copyWith(photos: kept);
    if (!identical(updated, issue)) await save(updated);

    final keepFiles = {
      for (final p in kept.values) ...[p.fileName, ?p.previewFileName],
    };
    final dir = _photos(issue.id);
    if (await dir.exists()) {
      await for (final f in dir.list()) {
        if (f is File && !keepFiles.contains(f.uri.pathSegments.last)) {
          await f.delete();
        }
      }
    }
    return updated;
  }

  /// Yeni derginin sayı numarası: mevcutların en büyüğünün bir fazlası.
  Future<int> nextIssueNumber() async {
    final listing = await list();
    var max = 0;
    for (final i in listing.issues) {
      if (i.number > max) max = i.number;
    }
    return max + 1;
  }
}
