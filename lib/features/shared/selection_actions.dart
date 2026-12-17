import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_scope.dart';
import '../../core/design_system/components/feedback/app_swipe_to_delete.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/domain/issue/issue.dart';
import '../../l10n/app_localizations.dart';
import '../album/issue_pdf_export.dart';
import 'delete_with_undo.dart';
import 'selection_mode.dart';

/// Seçme modundaki toplu eylemler (karar 42 ekleri).
abstract final class SelectionActions {
  /// Seçilen kayıtlar (liste sırasıyla).
  static List<Issue> picked(List<Issue> all, Set<String> ids) => [
    for (final i in all)
      if (ids.contains(i.id)) i,
  ];

  /// Onay sorulur; onaylanınca seçilenler silinir, geri alma çubuğu çıkar.
  static Future<void> delete(BuildContext context, List<Issue> issues) async {
    if (issues.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final selection = SelectionHost.of(context);
    final ok = await AppSwipeToDelete.confirmSheet(
      context,
      title: l10n.selectionDeleteTitle(issues.length),
      body: l10n.selectionDeleteBody(issues.length),
      cancelLabel: l10n.commonCancel,
    );
    if (!ok || !context.mounted) return;
    deleteManyWithUndo(context, issues);
    selection.clear();
  }

  /// Seçilen tabakalar tek okuma PDF'inde (hepsi bir seferde basılır).
  static Future<void> shareSheets(
    BuildContext context,
    List<Issue> sheets,
  ) async {
    if (sheets.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final origin = _origin(context);
    AppHaptics.light();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.socialPreparing)));
    try {
      final file = sheets.length == 1
          ? await exportIssuePdf(
              library: library,
              issue: sheets.single,
              kind: PdfKind.reading,
              creator: l10n.appTitle,
              fileName: l10n.sheetPdfFileName(sheets.single.title),
            )
          : await exportSheetsPdf(
              library: library,
              sheets: sheets,
              creator: l10n.appTitle,
              fileName: l10n.sheetsPdfFileName,
            );
      messenger.hideCurrentSnackBar();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/pdf')],
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      debugPrint('Tabaka PDF hazırlanamadı: $e');
      AppHaptics.error();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.albumPdfFailed)));
    }
  }

  /// iPad'de paylaşım penceresi düğmeye bağlanır.
  static Rect? _origin(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    return box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  }
}
