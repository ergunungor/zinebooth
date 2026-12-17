import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/data/template_catalog.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/components/feedback/app_sheet.dart';
import '../../core/design_system/components/feedback/app_swipe_to_delete.dart';
import '../../core/design_system/components/inputs/app_text_field.dart';
import '../../core/design_system/components/motion/app_stagger_in.dart';
import '../../core/design_system/components/selection/app_choice_chips.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_motion.dart';
import '../../core/design_system/tokens/app_radius.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/canvas_format.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/domain/template/template.dart';
import '../../l10n/app_localizations.dart';
import '../album/page_editor_screen.dart';
import '../shared/delete_with_undo.dart';
import '../albums/album_backup_actions.dart';
import '../shared/issue_page_view.dart';
import '../shared/selection_actions.dart';
import 'board_actions.dart';
import '../shared/selection_mode.dart';

/// Serbest sayfalar (karar 42): story ya da gönderi boyutunda, üstüne pul ve şerit
/// yerleştirilen sayfaların listesi.
class BoardsScreen extends StatelessWidget {
  const BoardsScreen({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const BoardsScreen()));

  /// "Story · 3 öğe".
  static String meta(AppLocalizations l10n, Issue board, TemplateCatalog cat) {
    final format = cat[board.pages.first.templateId]?.format;
    final kind = format == CanvasFormat.post ? l10n.boardPost : l10n.boardStory;
    return l10n.boardMeta(kind, board.pages.first.stickers.length);
  }

  @override
  Widget build(BuildContext context) =>
      SelectionHost(child: Builder(builder: _body));

  Widget _body(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.of(context);
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SelectionHeader(
              normal: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Row(
                  children: [
                    AppIconButton.plain(
                      icon: AppIcons.back,
                      semanticLabel: l10n.commonBack,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
              ),
              onShare: (context, ids) => BoardActions.shareMany(
                context,
                SelectionActions.picked(library.boards, ids),
              ),
              onDelete: (context, ids) => SelectionActions.delete(
                context,
                SelectionActions.picked(library.boards, ids),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  0,
                  AppSpacing.screenPadding,
                  AppSpacing.xl,
                ),
                children: [
                  Semantics(
                    header: true,
                    child: Text(l10n.customizeBoards, style: context.text.h1),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.boardsBody,
                    style: context.text.body.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton.primary(
                    label: l10n.boardNew,
                    icon: AppIcons.plus,
                    onPressed: () => NewBoard.show(context),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (library.boards.isEmpty)
                    Text(
                      l10n.boardsEmpty,
                      style: context.text.bodySmall.copyWith(
                        color: c.textSecondary,
                      ),
                    )
                  else
                    for (final (i, board) in library.boards.indexed)
                      AppStaggerIn(
                        key: ValueKey(board.id),
                        index: i,
                        child: AppSwipeToDelete(
                          enabled: !SelectionHost.of(context).active,
                          key: ValueKey('swipe-${board.id}'),
                          label: l10n.boardDelete,
                          confirm: () => AppSwipeToDelete.confirmSheet(
                            context,
                            title: l10n.boardDelete,
                            body: l10n.sheetDeleteBody(board.title),
                            cancelLabel: l10n.commonCancel,
                          ),
                          onDelete: () => deleteWithUndo(context, board),
                          child: SelectableRow(
                            id: board.id,
                            label: board.title,
                            child: _BoardCard(board: board),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _BoardAction { backup, delete }

class _BoardCard extends StatelessWidget {
  const _BoardCard({required this.board});

  final Issue board;

  Future<void> _options(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final action = await AppSheet.show<_BoardAction>(
      context,
      title: board.title,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton.secondary(
            label: l10n.albumBackup,
            icon: AppIcons.share,
            onPressed: () =>
                Navigator.of(sheetContext).pop(_BoardAction.backup),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton.destructive(
            label: l10n.boardDelete,
            icon: AppIcons.trash,
            onPressed: () =>
                Navigator.of(sheetContext).pop(_BoardAction.delete),
          ),
        ],
      ),
    );
    if (!context.mounted || action == null) return;
    switch (action) {
      case _BoardAction.backup:
        await backupAlbum(context, board, origin: origin);
      case _BoardAction.delete:
        await _delete(context);
    }
  }

  static Future<bool> confirmDelete(BuildContext context, Issue board) {
    final l10n = AppLocalizations.of(context);
    return AppSwipeToDelete.confirmSheet(
      context,
      title: l10n.boardDelete,
      body: l10n.sheetDeleteBody(board.title),
      cancelLabel: l10n.commonCancel,
    );
  }

  Future<void> _delete(BuildContext context) async {
    final library = AppScope.read(context);
    if (!await confirmDelete(context, board)) return;
    await library.delete(board.id);
    AppHaptics.success();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final meta = BoardsScreen.meta(l10n, board, AppScope.read(context).catalog);
    return Row(
      children: [
        Expanded(
          child: AppPressable(
            semanticLabel: '${board.title}, $meta',
            onPressed: () => PageEditorScreen.open(context, board.id, 0),
            builder: (context, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  SizedBox(
                    width: AppSpacing.huge,
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        border: Border.all(color: c.border),
                      ),
                      child: ExcludeSemantics(
                        child: IssuePageView(
                          issue: board,
                          pageIndex: 0,
                          semanticLabel: board.title,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(board.title, style: context.text.title),
                          Text(
                            meta,
                            style: context.text.bodySmall.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Builder(
          builder: (context) => AppIconButton.plain(
            icon: AppIcons.more,
            semanticLabel: l10n.commonOptions,
            onPressed: () => _options(context),
          ),
        ),
      ],
    );
  }
}

/// Yeni serbest sayfa: ad, biçim (story/gönderi) ve arka plan seçilir; sayfa açılır ve
/// "ekle" paneli [kind] seçili gelir (tek pul / tek şerit kısayolları da bunu kullanır).
class NewBoard extends StatefulWidget {
  const NewBoard._();

  static Future<void> show(
    BuildContext context, {
    StickerKind kind = StickerKind.stamp,
  }) async {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final choice = await AppSheet.show<(String, String)>(
      context,
      title: l10n.boardNew,
      builder: (_) => const NewBoard._(),
    );
    if (choice == null || !context.mounted) return;
    final (title, background) = choice;
    final board = await library.createBoard(
      title: title.trim().isEmpty
          ? l10n.boardDefaultName(library.boards.length + 1)
          : title,
      languageCode: Localizations.localeOf(context).languageCode,
      backgroundId: background,
    );
    if (!context.mounted) return;
    await PageEditorScreen.open(context, board.id, 0, addOnOpen: kind);
  }

  @override
  State<NewBoard> createState() => _NewBoardState();
}

class _NewBoardState extends State<NewBoard> {
  final TextEditingController _name = TextEditingController();
  late final TemplateCatalog _catalog = AppScope.read(context).catalog;
  CanvasFormat _format = CanvasFormat.story;
  int _background = 0;

  /// Biçim başına arka plan önizlemeleri (boş sayfa); bir kez kurulur.
  final Map<CanvasFormat, List<(Template, Issue)>> _previews = {};

  List<(Template, Issue)> get _options => _previews[_format] ??= [
    for (final t in _catalog.boardBackgrounds(_format))
      (
        t,
        Issue(
          id: 'preview-${t.id}',
          title: '',
          number: 0,
          languageCode: 'tr',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          kind: IssueKind.board,
          pages: [IssuePage(id: 'p', templateId: t.id)],
        ),
      ),
  ];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final lang = Localizations.localeOf(context).languageCode;
    final options = _options;
    final selected = _background.clamp(0, options.length - 1);
    // Önizlemeler biçimin oranında; story daha uzun.
    final tileHeight = _format == CanvasFormat.story
        ? AppSpacing.giant * 2
        : AppSpacing.giant * 1.4;
    final tileWidth = tileHeight * _format.width / _format.height;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: l10n.sheetNameLabel,
          hintText: l10n.boardNameHint,
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
        ),
        _heading(context, l10n.boardFormat),
        AppChoiceChips(
          labels: [l10n.boardStory, l10n.boardPost],
          selected: _format == CanvasFormat.story ? 0 : 1,
          onChanged: (i) => setState(
            () => _format = i == 0 ? CanvasFormat.story : CanvasFormat.post,
          ),
        ),
        _heading(context, l10n.boardBackground),
        SizedBox(
          height: tileHeight + AppSpacing.xl,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: options.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, i) {
              final (t, view) = options[i];
              final on = i == selected;
              final label = t.name.resolve(lang);
              return AppPressable(
                semanticLabel: label,
                semanticSelected: on,
                onPressed: () {
                  AppHaptics.selection();
                  setState(() => _background = i);
                },
                builder: (context, _) => SizedBox(
                  width: tileWidth,
                  child: Column(
                    children: [
                      SizedBox(
                        height: tileHeight,
                        child: AnimatedContainer(
                          duration: context.motion.fast,
                          curve: AppMotion.move,
                          foregroundDecoration: AppRadius.decoration(
                            radius: AppRadius.sm,
                            side: BorderSide(
                              color: on ? c.textPrimary : c.border,
                              width: on ? 2 : 1,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            child: ExcludeSemantics(
                              child: IssuePageView(
                                issue: view,
                                pageIndex: 0,
                                semanticLabel: label,
                                deferUntilSettled: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      ExcludeSemantics(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.caption.copyWith(
                            color: on ? c.textPrimary : c.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton.primary(
          label: l10n.boardCreate,
          icon: AppIcons.plus,
          onPressed: options.isEmpty
              ? null
              : () => Navigator.of(
                  context,
                ).pop<(String, String)>((_name.text, options[selected].$1.id)),
        ),
      ],
    );
  }
}

Widget _heading(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xxs),
  child: Text(
    text,
    style: context.text.bodySmall.copyWith(color: context.colors.textSecondary),
  ),
);
