import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/undo_bar.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/domain/issue/issue.dart';
import '../../l10n/app_localizations.dart';

/// Kaydırarak silme (onaydan sonra): kayıt listeden hemen kalkar, geri alma çubuğu
/// çıkar. Çubuk geri alınmadan kapanınca (süre dolunca ya da yenisi gelince) kayıt ve
/// fotoğrafları kalıcı silinir.
void deleteWithUndo(BuildContext context, Issue issue) {
  final l10n = AppLocalizations.of(context);
  final library = AppScope.read(context);
  final hidden = library.hide(issue.id);
  if (hidden == null) return;
  AppHaptics.success();
  UndoBar.show(
    context,
    message: l10n.itemDeleted(hidden.title),
    onUndo: () => library.unhide(hidden),
    onExpire: () => library.delete(hidden.id),
  );
}

/// Çoklu silme (onaydan sonra): seçilenler listeden kalkar, tek geri alma çubuğu çıkar.
void deleteManyWithUndo(BuildContext context, List<Issue> issues) {
  if (issues.length == 1) return deleteWithUndo(context, issues.single);
  final l10n = AppLocalizations.of(context);
  final library = AppScope.read(context);
  final hidden = [for (final i in issues) ?library.hide(i.id)];
  if (hidden.isEmpty) return;
  AppHaptics.success();
  UndoBar.show(
    context,
    message: l10n.selectionDeleted(hidden.length),
    onUndo: () {
      for (final i in hidden) {
        library.unhide(i);
      }
    },
    onExpire: () {
      for (final i in hidden) {
        library.delete(i.id);
      }
    },
  );
}
