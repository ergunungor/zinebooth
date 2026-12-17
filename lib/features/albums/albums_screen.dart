import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/root_shell.dart';
import '../../core/design_system/components/motion/app_stagger_in.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/components/feedback/app_sheet.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/clamped_text_scale.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/issue/issue.dart';
import '../../l10n/app_localizations.dart';
import '../album/album_screen.dart';
import '../album/page_editor_screen.dart';
import 'album_backup_actions.dart';
import '../shared/album_cover.dart';
import '../shared/issue_page_view.dart';

/// Albümler sekmesi: albüm listesi (kapaklarıyla) ve silme. Yeni albüm kabuktaki "+"
/// butonundan.
class AlbumsScreen extends StatelessWidget {
  const AlbumsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    final issues = library.albums;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            if (issues.isEmpty)
              const _EmptyState()
            else
              _AlbumList(issues: issues, failures: library.failures.length),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          0,
          AppSpacing.screenPadding,
          MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClampedTextScale.display(
              child: Text(
                l10n.albumsEmptyTitle,
                style: context.text.h1.copyWith(
                  color: context.colors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.albumsEmptyBody,
              style: context.text.body.copyWith(
                color: context.colors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton.primary(
              label: l10n.newAlbum,
              icon: AppIcons.plus,
              fullWidth: false,
              onPressed: ShellScope.of(context).newAlbum,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton.tertiary(
              label: l10n.albumRestore,
              fullWidth: false,
              onPressed: () => _restore(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlbumList extends StatelessWidget {
  const _AlbumList({required this.issues, required this.failures});

  final List<Issue> issues;
  final int failures;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rows = <List<Issue>>[
      for (var i = 0; i < issues.length; i += 2)
        issues.skip(i).take(2).toList(),
    ];
    return AppStaggerGroup(
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.huge,
          AppSpacing.screenPadding,
          // Kabuk, alttaki cam çubuğu güvenli alana katar.
          MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          ClampedTextScale.display(
            child: Semantics(
              header: true,
              child: Text(
                l10n.albumsTitle,
                style: context.text.display.copyWith(
                  color: context.colors.textPrimary,
                ),
              ),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppButton.tertiary(
              label: l10n.albumRestore,
              fullWidth: false,
              size: AppButtonSize.small,
              onPressed: () => _restore(context),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          // İki sütun; satır yüksekliği metin ölçeğine göre büyür.
          for (final (i, row) in rows.indexed) ...[
            AppStaggerIn(
              index: i,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _AlbumCard(issue: row[0])),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: row.length > 1
                        ? _AlbumCard(issue: row[1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
          if (failures > 0)
            Text(
              l10n.albumsLoadFailures(failures),
              style: context.text.caption.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}

enum _AlbumAction { backup, delete }

class _AlbumCard extends StatelessWidget {
  const _AlbumCard({required this.issue});

  final Issue issue;

  Future<void> _options(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final action = await AppSheet.show<_AlbumAction>(
      context,
      title: issue.title,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton.secondary(
            label: l10n.albumBackup,
            icon: AppIcons.share,
            onPressed: () =>
                Navigator.of(sheetContext).pop(_AlbumAction.backup),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.albumBackupHint,
            style: sheetContext.text.caption.copyWith(
              color: sheetContext.colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton.destructive(
            label: l10n.deleteIssueTitle,
            icon: AppIcons.trash,
            onPressed: () =>
                Navigator.of(sheetContext).pop(_AlbumAction.delete),
          ),
        ],
      ),
    );
    if (!context.mounted || action == null) return;
    switch (action) {
      case _AlbumAction.backup:
        await backupAlbum(context, issue, origin: origin);
      case _AlbumAction.delete:
        await _delete(context);
    }
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final confirmed = await AppSheet.show<bool>(
      context,
      title: l10n.deleteIssueTitle,
      builder: (sheetContext) => Text(
        l10n.deleteIssueBody(issue.title),
        style: sheetContext.text.body.copyWith(
          color: sheetContext.colors.textSecondary,
        ),
      ),
      footer: Builder(
        builder: (sheetContext) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton.destructive(
              label: l10n.deleteIssueTitle,
              icon: AppIcons.trash,
              fullWidth: true,
              onPressed: () => Navigator.of(sheetContext).pop(true),
            ),
            AppButton.tertiary(
              label: l10n.commonCancel,
              fullWidth: true,
              onPressed: () => Navigator.of(sheetContext).pop(false),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      await library.delete(issue.id);
      AppHaptics.success();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final meta = l10n.albumMeta(
      issue.number.toString().padLeft(2, '0'),
      issue.pages.length,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (issue.pages.isNotEmpty)
          AppPressable(
            onPressed: () => AlbumScreen.open(context, issue.id),
            semanticLabel: '${issue.title}, $meta',
            semanticHint: l10n.albumOpenHint,
            minWidth: 0,
            scaleOnPress: false,
            focusShape: const RoundedRectangleBorder(),
            builder: (context, pressed) => DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.all(
                  color: pressed
                      ? context.colors.borderControl
                      : context.colors.border,
                ),
              ),
              child: AlbumCoverHero(
                issueId: issue.id,
                child: ExcludeSemantics(
                  child: IssuePageView(
                    issue: issue,
                    pageIndex: coverPageIndex(issue, library.catalog),
                    semanticLabel: issue.title,
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => AlbumScreen.open(context, issue.id),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        issue.title,
                        style: context.text.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        meta,
                        style: context.text.caption.copyWith(
                          color: context.colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AppIconButton.plain(
              icon: AppIcons.more,
              semanticLabel: '${l10n.commonOptions}, ${issue.title}',
              onPressed: () => _options(context),
            ),
          ],
        ),
      ],
    );
  }
}

/// Yedekten açar; açılan albümü gösterir.
Future<void> _restore(BuildContext context) async {
  final issue = await pickAndRestore(context);
  if (issue == null || !context.mounted) return;
  // Serbest sayfa yedeği düzenleyicide açılır (karar 42).
  if (issue.kind == IssueKind.board) {
    await PageEditorScreen.open(context, issue.id, 0);
  } else {
    await AlbumScreen.open(context, issue.id);
  }
}
