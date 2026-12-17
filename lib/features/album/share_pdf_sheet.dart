import 'package:flutter/material.dart';

import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/feedback/app_sheet.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_radius.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/pdf/booklet_order.dart';
import '../../l10n/app_localizations.dart';

/// Paylaşımın türü: sosyal çıktı (karar 41) ya da PDF (karar 30).
enum ShareChoice { story, post, carousel, pdfReading, pdfBooklet }

/// Paylaş butonunun akışı: önce ne paylaşılacağı seçilir; kitapçıkta paylaşım
/// sayfasından önce baskı rehberi gösterilir (karar 30, 3A). Vazgeçilirse null.
/// Temanın story ya da gönderi şablonu yoksa o seçenek görünmez.
abstract final class ShareSheet {
  static Future<ShareChoice?> show(
    BuildContext context,
    Issue issue, {
    required bool hasStory,
    required bool hasPost,
  }) async {
    final l10n = AppLocalizations.of(context);
    final choice = await AppSheet.show<ShareChoice>(
      context,
      title: l10n.shareTitle,
      builder: (context) => _Chooser(hasStory: hasStory, hasPost: hasPost),
    );
    if (choice != ShareChoice.pdfBooklet || !context.mounted) return choice;
    final go = await AppSheet.show<bool>(
      context,
      title: l10n.printGuideTitle,
      builder: (context) => _PrintGuide(pageCount: issue.pages.length),
    );
    return go == true ? ShareChoice.pdfBooklet : null;
  }
}

class _Chooser extends StatelessWidget {
  const _Chooser({required this.hasStory, required this.hasPost});

  final bool hasStory;
  final bool hasPost;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void pick(ShareChoice choice) {
      AppHaptics.selection();
      Navigator.of(context).pop(choice);
    }

    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: context.text.label.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
      ),
    );

    const gap = SizedBox(height: AppSpacing.xs);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section(l10n.shareSocialSection),
        if (hasStory) ...[
          _OptionRow(
            icon: AppIcons.image,
            title: l10n.shareStoryTitle,
            body: l10n.shareStoryBody,
            onPressed: () => pick(ShareChoice.story),
          ),
          gap,
        ],
        if (hasPost) ...[
          _OptionRow(
            icon: AppIcons.images,
            title: l10n.sharePostTitle,
            body: l10n.sharePostBody,
            onPressed: () => pick(ShareChoice.post),
          ),
          gap,
        ],
        _OptionRow(
          icon: AppIcons.issue,
          title: l10n.shareCarouselTitle,
          body: l10n.shareCarouselBody,
          onPressed: () => pick(ShareChoice.carousel),
        ),
        const SizedBox(height: AppSpacing.lg),
        section(l10n.sharePrintSection),
        _OptionRow(
          icon: AppIcons.pdf,
          title: l10n.pdfReadingTitle,
          body: l10n.pdfReadingBody,
          onPressed: () => pick(ShareChoice.pdfReading),
        ),
        gap,
        _OptionRow(
          icon: AppIcons.printer,
          title: l10n.pdfBookletTitle,
          body: l10n.pdfBookletBody,
          onPressed: () => pick(ShareChoice.pdfBooklet),
        ),
      ],
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.icon,
    required this.title,
    required this.body,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return AppPressable(
      onPressed: onPressed,
      semanticLabel: title,
      semanticHint: body,
      minWidth: double.infinity,
      scaleOnPress: false,
      focusShape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.md)),
      ),
      builder: (context, pressed) => ExcludeSemantics(
        child: DecoratedBox(
          decoration: AppRadius.decoration(
            radius: AppRadius.md,
            color: pressed ? c.surfacePressed : c.surfaceMuted,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(icon, size: AppIconSize.s24, color: c.textPrimary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.title),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        body,
                        style: t.bodySmall.copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  AppIcons.chevronRight,
                  size: AppIconSize.s20,
                  color: c.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrintGuide extends StatelessWidget {
  const _PrintGuide({required this.pageCount});

  final int pageCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.text;
    final notes = BookletOrder.notesNeeded(pageCount);
    final sheets = (pageCount + notes) ~/ 4;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.printGuideSheets(sheets), style: t.title),
        if (notes > 0) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.printGuideNotes(notes),
            style: t.body.copyWith(color: c.textSecondary),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.printGuideTell, style: t.label),
        const SizedBox(height: AppSpacing.xs),
        _Step(icon: AppIcons.printer, text: l10n.printGuideSettings),
        const SizedBox(height: AppSpacing.sm),
        _Step(icon: AppIcons.issue, text: l10n.printGuideFold),
        const SizedBox(height: AppSpacing.xl),
        AppButton.primary(
          label: l10n.printGuideCreate,
          fullWidth: true,
          onPressed: () {
            AppHaptics.light();
            Navigator.of(context).pop(true);
          },
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Icon(icon, size: AppIconSize.s20, color: c.brand),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text, style: context.text.body)),
      ],
    );
  }
}
