import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_scope.dart';
import '../../core/backup/album_backup.dart';
import '../../core/backup/backup_files.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/domain/issue/issue.dart';
import '../../l10n/app_localizations.dart';
import '../album/issue_pdf_export.dart';

/// Albümü `.zinebooth` dosyasına yedekler ve paylaşım sayfasını açar (karar 40).
/// [origin]: iPad'de paylaşım penceresinin bağlanacağı alan.
Future<void> backupAlbum(
  BuildContext context,
  Issue issue, {
  Rect? origin,
}) async {
  final l10n = AppLocalizations.of(context);
  final library = AppScope.read(context);
  final messenger = ScaffoldMessenger.of(context);
  AppHaptics.light();
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.albumBackupPreparing)));
  try {
    final dir = Directory('${(await getTemporaryDirectory()).path}/backup');
    // Önceki yedekler silinir; geçici klasör büyümesin.
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final name = safeFileName(
      l10n.albumPdfFileName(
        issue.title,
        issue.number.toString().padLeft(2, '0'),
      ),
    );
    final file = await library.exportBackup(
      issue.id,
      File('${dir.path}/$name.${AlbumBackup.extension}'),
    );
    messenger.hideCurrentSnackBar();
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/x-zinebooth')],
        sharePositionOrigin: origin,
      ),
    );
  } catch (e) {
    debugPrint('Yedek hazırlanamadı: $e');
    AppHaptics.error();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.albumBackupFailed)));
  }
}

/// Dosya seçtirir ve yedeği yeni albüm olarak açar; açılan albümü döner.
Future<Issue?> pickAndRestore(BuildContext context) async {
  final path = await BackupFiles.pick();
  if (path == null || !context.mounted) return null;
  return restoreBackup(context, path);
}

/// [path]'teki yedeği yeni albüm olarak ekler (her zaman kopya). Geçici dosya silinir.
Future<Issue?> restoreBackup(BuildContext context, String path) async {
  final l10n = AppLocalizations.of(context);
  final library = AppScope.read(context);
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.albumRestoring)));
  final file = File(path);
  try {
    final issue = await library.importBackup(file);
    AppHaptics.success();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.albumRestored(issue.title))));
    return issue;
  } catch (e) {
    debugPrint('Yedek açılamadı: $e');
    AppHaptics.error();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.albumRestoreFailed)));
    return null;
  } finally {
    if (await file.exists()) await file.delete();
  }
}
