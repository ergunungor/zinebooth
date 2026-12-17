import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_scope.dart';
import '../../core/data/template_catalog.dart';
import '../../core/design_system/components/feedback/app_sheet.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_motion.dart';
import '../../core/design_system/tokens/app_radius.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/canvas_format.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/domain/template/template.dart';
import '../../core/page_engine/issue_layout.dart';
import '../../l10n/app_localizations.dart';
import '../shared/issue_page_view.dart';
import '../social/social_png.dart';

/// Serbest sayfanın (karar 42) paylaşımı ve arka plan seçimi.
abstract final class BoardActions {
  /// Sayfayı kendi boyutunda (story ya da gönderi) PNG olarak paylaşır.
  static Future<void> share(BuildContext context, Issue board) async {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    // iPad'de paylaşım penceresi düğmeye bağlanır.
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final list = layoutIssuePage(board, 0, library.catalog);
    if (list == null) return;
    AppHaptics.light();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.socialPreparing)));
    try {
      final files = await SocialPng.write([
        await SocialPng.page(library, board, list),
      ], board.title);
      messenger.hideCurrentSnackBar();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(files.single.path, mimeType: 'image/png')],
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      debugPrint('Sayfa görseli hazırlanamadı: $e');
      AppHaptics.error();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.socialFailed)));
    }
  }

  /// Seçilen sayfalar, her biri kendi boyutunda PNG, tek paylaşımda.
  static Future<void> shareMany(
    BuildContext context,
    List<Issue> boards,
  ) async {
    if (boards.isEmpty) return;
    if (boards.length == 1) return share(context, boards.single);
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    AppHaptics.light();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.socialPreparing)));
    try {
      final images = [
        for (final b in boards)
          if (layoutIssuePage(b, 0, library.catalog) case final list?)
            await SocialPng.page(library, b, list),
      ];
      final files = await SocialPng.write(images, l10n.customizeBoards);
      messenger.hideCurrentSnackBar();
      await SharePlus.instance.share(
        ShareParams(
          files: [for (final f in files) XFile(f.path, mimeType: 'image/png')],
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      debugPrint('Sayfa görselleri hazırlanamadı: $e');
      AppHaptics.error();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.socialFailed)));
    }
  }

  /// Arka plan seçimi; seçilen arka plan hemen uygulanır.
  static Future<void> pickBackground(BuildContext context, Issue board) {
    final l10n = AppLocalizations.of(context);
    return AppSheet.show<void>(
      context,
      title: l10n.boardBackground,
      builder: (_) => _BackgroundGrid(board: board),
    );
  }
}

class _BackgroundGrid extends StatefulWidget {
  const _BackgroundGrid({required this.board});

  final Issue board;

  @override
  State<_BackgroundGrid> createState() => _BackgroundGridState();
}

class _BackgroundGridState extends State<_BackgroundGrid> {
  late final TemplateCatalog _catalog = AppScope.read(context).catalog;
  late String _selected = widget.board.pages.first.templateId;

  /// Her arka plan için sayfanın o arka planla görünümü; bir kez kurulur (sayfa
  /// çizimleri nesne kimliğine göre önbelleklenir).
  late final List<(Template, Issue)> _options = [
    for (final t in _catalog.boardBackgrounds(_format))
      (
        t,
        widget.board.copyWith(
          pages: [widget.board.pages.first.copyWith(templateId: t.id)],
        ),
      ),
  ];

  CanvasFormat get _format =>
      _catalog[widget.board.pages.first.templateId]!.format;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      childAspectRatio: _format.width / (_format.height + 14),
      children: [
        for (final (t, view) in _options)
          _Option(
            label: t.name.resolve(lang),
            view: view,
            selected: t.id == _selected,
            onPressed: () {
              AppHaptics.selection();
              setState(() => _selected = t.id);
              AppScope.read(context).setBoardBackground(widget.board.id, t.id);
            },
          ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.view,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final Issue view;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppPressable(
      semanticLabel: label,
      semanticSelected: selected,
      onPressed: onPressed,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: context.motion.fast,
              curve: AppMotion.move,
              foregroundDecoration: AppRadius.decoration(
                radius: AppRadius.sm,
                side: BorderSide(
                  color: selected ? c.textPrimary : c.border,
                  width: selected ? 2 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: IssuePageView(
                  issue: view,
                  pageIndex: 0,
                  semanticLabel: label,
                  deferUntilSettled: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: context.text.bodySmall.copyWith(
              color: selected ? c.textPrimary : c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
