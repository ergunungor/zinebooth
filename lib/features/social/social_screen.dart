import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_scope.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/clamped_text_scale.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_motion.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/canvas_format.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/page_engine/issue_layout.dart';
import '../../core/page_engine/social_pages.dart';
import '../../l10n/app_localizations.dart';
import '../album/page_editor_screen.dart';
import '../shared/issue_page_view.dart';
import 'social_png.dart';

/// Albümün story ya da gönderileri (karar 41): yan yana kaydırılarak görülür,
/// dokununca düzenlenir, tek tek ya da hepsi birden PNG olarak paylaşılır.
class SocialScreen extends StatefulWidget {
  const SocialScreen({super.key, required this.issueId, required this.format});

  final String issueId;
  final CanvasFormat format;

  static Future<void> open(
    BuildContext context,
    String issueId,
    CanvasFormat format,
  ) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SocialScreen(issueId: issueId, format: format),
    ),
  );

  @override
  State<SocialScreen> createState() => _SocialScreenState();
}

class _SocialScreenState extends State<SocialScreen> {
  /// Yandaki görsellerin kenarı görünsün; kaydırılabildiği anlaşılsın.
  static const double _viewport = 0.78;

  late final PageController _pages = PageController(
    viewportFraction: _viewport,
  );
  int _current = 0;
  bool _busy = false;

  // Albüm değişmedikçe aynı görünüm (sayfa çizimleri kimliğe göre önbelleklenir).
  Issue? _viewOf;
  Issue? _view;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Issue? _viewFor(Issue? issue) {
    if (issue == null) return null;
    if (identical(issue, _viewOf)) return _view;
    _viewOf = issue;
    return _view = SocialPages.view(
      issue,
      SocialPages.templatesFor(
        issue,
        AppScope.read(context).catalog,
        where: (t) => t.format == widget.format,
      ),
    );
  }

  Future<void> _share(Issue view, {required bool all, Rect? origin}) async {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    AppHaptics.light();
    setState(() => _busy = true);
    try {
      final indexes = all
          ? [for (var i = 0; i < view.pages.length; i++) i]
          : [_current];
      final images = [
        for (final i in indexes)
          if (layoutIssuePage(view, i, library.catalog) case final list?)
            await SocialPng.page(library, view, list),
      ];
      final title = switch (widget.format) {
        CanvasFormat.story => l10n.shareStoryTitle,
        _ => l10n.sharePostTitle,
      };
      final files = await SocialPng.write(images, '${view.title} $title');
      if (!mounted) return;
      setState(() => _busy = false);
      await SharePlus.instance.share(
        ShareParams(
          files: [for (final f in files) XFile(f.path, mimeType: 'image/png')],
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      debugPrint('Sosyal görsel hazırlanamadı: $e');
      AppHaptics.error();
      messenger.showSnackBar(SnackBar(content: Text(l10n.socialFailed)));
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.of(context);
    final view = _viewFor(
      library.issues.where((i) => i.id == widget.issueId).firstOrNull,
    );
    if (view == null || view.pages.isEmpty) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final total = view.pages.length;
    final index = _current.clamp(0, total - 1);
    final name = library.catalog[view.pages[index].templateId]?.name.resolve(
      Localizations.localeOf(context).languageCode,
    );
    final title = widget.format == CanvasFormat.story
        ? l10n.shareStoryTitle
        : l10n.sharePostTitle;
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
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
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClampedTextScale.display(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: context.text.h1),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    l10n.socialHint,
                    style: context.text.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: total,
                onPageChanged: (i) {
                  AppHaptics.selection();
                  setState(() => _current = i);
                },
                itemBuilder: (context, i) => _Preview(
                  issue: view,
                  index: i,
                  active: i == index,
                  label:
                      library.catalog[view.pages[i].templateId]?.name.resolve(
                        Localizations.localeOf(context).languageCode,
                      ) ??
                      title,
                  onPressed: () => PageEditorScreen.open(
                    context,
                    widget.issueId,
                    i,
                    socialFormat: widget.format,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Semantics(
              liveRegion: true,
              child: Text(
                '${name ?? title} · ${l10n.editorPageOf(index + 1, total)}',
                textAlign: TextAlign.center,
                style: context.text.label.copyWith(color: c.textSecondary),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.md,
                AppSpacing.screenPadding,
                AppSpacing.md,
              ),
              child: Builder(
                builder: (context) {
                  Rect? origin() {
                    final box = context.findRenderObject() as RenderBox?;
                    return box == null
                        ? null
                        : box.localToGlobal(Offset.zero) & box.size;
                  }

                  return Row(
                    children: [
                      Expanded(
                        child: AppButton.secondary(
                          label: l10n.socialShareAll(total),
                          fullWidth: true,
                          onPressed: _busy
                              ? null
                              : () => _share(view, all: true, origin: origin()),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppButton.primary(
                          label: _busy
                              ? l10n.socialPreparing
                              : l10n.socialShareOne,
                          icon: _busy ? null : AppIcons.share,
                          fullWidth: true,
                          onPressed: _busy
                              ? null
                              : () =>
                                    _share(view, all: false, origin: origin()),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.issue,
    required this.index,
    required this.active,
    required this.label,
    required this.onPressed,
  });

  final Issue issue;
  final int index;
  final bool active;
  final String label;
  final VoidCallback onPressed;

  /// Ortadaki görsel tam boy; yandakiler biraz küçük.
  static const double _inactiveScale = 0.92;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final motion = AppMotion.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Center(
        child: AnimatedScale(
          scale: active ? 1 : _inactiveScale,
          duration: motion.standard,
          curve: AppMotion.move,
          child: AppPressable(
            onPressed: onPressed,
            semanticLabel: label,
            semanticHint: l10n.socialEditHint,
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
              child: ExcludeSemantics(
                child: IssuePageView(
                  issue: issue,
                  pageIndex: index,
                  semanticLabel: label,
                  deferUntilSettled: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
