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
import 'issue_pdf_export.dart';

/// Paylaş butonunun akışı (karar 30, 3A): önce PDF türü seçilir; kitapçıkta paylaşım
/// sayfasından önce baskı rehberi gösterilir. Vazgeçilirse null.
abstract final class SharePdfSheet {
  static Future<PdfKind?> show(BuildContext context, Issue issue) async {
    final l10n = AppLocalizations.of(context);
    final kind = await AppSheet.show<PdfKind>(
      context,
      title: l10n.albumSharePdf,
      builder: (context) => const _KindChooser(),
    );
    if (kind != PdfKind.booklet || !context.mounted) return kind;
    final go = await AppSheet.show<bool>(
      context,
      title: l10n.printGuideTitle,
      builder: (context) => _PrintGuide(pageCount: issue.pages.length),
    );
    return go == true ? PdfKind.booklet : null;
  }
}

class _KindChooser extends StatelessWidget {
  const _KindChooser();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void pick(PdfKind kind) {
      AppHaptics.selection();
      Navigator.of(context).pop(kind);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OptionRow(
          icon: AppIcons.pdf,
          title: l10n.pdfReadingTitle,
          body: l10n.pdfReadingBody,
          onPressed: () => pick(PdfKind.reading),
        ),
        const SizedBox(height: AppSpacing.xs),
        _OptionRow(
          icon: AppIcons.printer,
          title: l10n.pdfBookletTitle,
          body: l10n.pdfBookletBody,
          onPressed: () => pick(PdfKind.booklet),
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
