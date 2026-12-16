import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';

import '../domain/issue/issue.dart';
import '../data/issue_store.dart';

/// Yedek dosyası okunamadı: biçim tanınmıyor, bozuk ya da daha yeni bir sürümden.
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);

  final String message;

  @override
  String toString() => 'BackupFormatException: $message';
}

/// Albüm yedeği (karar 40): tek albüm, `.zinebooth` uzantılı bir zip.
///
/// İçinde `backup.json` (biçim sürümü), `issue.json` (albüm, depodakiyle aynı) ve
/// `photos/` altında tam çözünürlüklü fotoğraflar ile önizlemeleri vardır. Fotoğraflar
/// yeniden sıkıştırılmaz (zip "store"): baskı kalitesi korunur. Paketleme ve açma ayrı
/// bir isolate'te yapılır; büyük albümde arayüz donmaz.
abstract final class AlbumBackup {
  static const String extension = 'zinebooth';

  /// Bu sürümün yazdığı ve okuyabildiği en yeni biçim.
  static const int formatVersion = 1;

  static const String _manifest = 'backup.json';
  static const String _issue = 'issue.json';
  static const String _photos = 'photos';

  /// Fotoğraf dosya adı: yalnızca güvenli karakterler (zip içinden klasör dışına yazılmasın).
  static final RegExp _safeFile = RegExp(r'^[A-Za-z0-9_-]+(\.[A-Za-z0-9]+)?$');

  /// Albümü [target] dosyasına yedekler.
  static Future<File> export({
    required IssueStore store,
    required Issue issue,
    required File target,
  }) async {
    final files = <(String, String)>[];
    for (final photo in issue.photos.values) {
      for (final name in [photo.fileName, ?photo.previewFileName]) {
        final file = File('${store.issueDir(issue.id).path}/$_photos/$name');
        if (await file.exists()) files.add((file.path, '$_photos/$name'));
      }
    }
    final manifest = jsonEncode({'format': formatVersion});
    final json = jsonEncode(issue.toJson());
    final path = target.path;
    await Isolate.run(() {
      final encoder = ZipFileEncoder()
        ..create(path, level: ZipFileEncoder.store);
      try {
        encoder.addArchiveFile(
          ArchiveFile.bytes(_manifest, utf8.encode(manifest)),
        );
        encoder.addArchiveFile(ArchiveFile.bytes(_issue, utf8.encode(json)));
        for (final (source, name) in files) {
          encoder.addFileSync(File(source), name, ZipFileEncoder.store);
        }
      } finally {
        encoder.closeSync();
      }
    });
    return target;
  }

  /// Yedeği yeni bir albüm olarak depoya ekler ve döndürür. Albüm her zaman yeni bir
  /// kimlikle gelir (mevcut albümlere dokunulmaz); sayı numarası ve tarihleri korunur.
  /// Dosya okunamazsa [BackupFormatException]; depoda hiçbir şey kalmaz.
  static Future<Issue> import({
    required IssueStore store,
    required File source,
  }) async {
    final id = LocalId.next();
    final finalDir = store.issueDir(id);
    // Önce geçici klasöre açılır; issue.json olmadığı için liste onu görmez.
    final temp = Directory('${finalDir.path}.tmp');
    try {
      await temp.create(recursive: true);
      final sourcePath = source.path;
      final tempPath = temp.path;
      final json = await Isolate.run(() => _extract(sourcePath, tempPath));
      final map = jsonDecode(json);
      if (map is! Map<String, Object?>) {
        throw const BackupFormatException('albüm bilgisi okunamadı');
      }
      final Issue parsed;
      try {
        parsed = Issue.fromJson({...map, 'id': id}, _issue);
      } on Object catch (e) {
        throw BackupFormatException('albüm bilgisi okunamadı: $e');
      }
      for (final photo in parsed.photos.values) {
        if (!await File('$tempPath/$_photos/${photo.fileName}').exists()) {
          throw BackupFormatException('fotoğraf eksik: ${photo.fileName}');
        }
      }
      await temp.rename(finalDir.path);
      await store.save(parsed);
      return parsed;
    } catch (_) {
      if (await temp.exists()) await temp.delete(recursive: true);
      if (await finalDir.exists()) await finalDir.delete(recursive: true);
      rethrow;
    }
  }

  /// Zip'i [dir] altına açar ve `issue.json` metnini döndürür (isolate içinde çalışır).
  static String _extract(String source, String dir) {
    final input = InputFileStream(source);
    try {
      final Archive archive;
      try {
        archive = ZipDecoder().decodeStream(input);
      } on Object {
        throw const BackupFormatException('yedek dosyası değil');
      }
      final manifest = archive.findFile(_manifest)?.readBytes();
      final issue = archive.findFile(_issue)?.readBytes();
      if (manifest == null || issue == null) {
        throw const BackupFormatException('yedek dosyası değil');
      }
      final info = jsonDecode(utf8.decode(manifest));
      final version = info is Map ? info['format'] : null;
      if (version is! int || version < 1) {
        throw const BackupFormatException('yedek dosyası değil');
      }
      if (version > formatVersion) {
        throw const BackupFormatException('daha yeni bir sürümün yedeği');
      }
      Directory('$dir/$_photos').createSync(recursive: true);
      for (final file in archive.files) {
        if (!file.isFile || !file.name.startsWith('$_photos/')) continue;
        final name = file.name.substring(_photos.length + 1);
        if (!_safeFile.hasMatch(name)) continue;
        final output = OutputFileStream('$dir/$_photos/$name');
        try {
          file.writeContent(output);
        } finally {
          output.closeSync();
        }
      }
      return utf8.decode(issue);
    } finally {
      input.closeSync();
    }
  }
}
