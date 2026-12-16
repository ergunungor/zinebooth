import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_scope.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/components/motion/app_stagger_in.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/clamped_text_scale.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/domain/template/template.dart';
import '../../l10n/app_localizations.dart';
import '../shared/album_cover.dart';
import '../shared/issue_page_view.dart';
import 'issue_pdf_export.dart';
import 'page_editor_screen.dart';
import 'share_pdf_sheet.dart';

/// Albüm: sayfalar basılı dergideki gibi karşılıklı (kapak sağda tek, arka kapak solda
/// tek). Bir sayfaya dokununca büyük sayfa açılır.
class AlbumScreen extends StatelessWidget {
  const AlbumScreen({super.key, required this.issueId});

  final String issueId;

  /// Albümü sekmenin kendi gezinme yığınında açar.
  static Future<void> open(BuildContext context, String issueId) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => AlbumScreen(issueId: issueId)),
      );

  /// Karşılıklı sayfa çiftleri; boş taraf null.
  static List<(int?, int?)> spreads(int pageCount) {
    if (pageCount == 0) return const [];
    final out = <(int?, int?)>[(null, 0)];
    for (var i = 1; i < pageCount; i += 2) {
      out.add((i, i + 1 < pageCount ? i + 1 : null));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    final issue = library.issues.where((i) => i.id == issueId).firstOrNull;
    final l10n = AppLocalizations.of(context);
    if (issue == null) {
      // Albüm silindiyse boş ekran; geri tuşu çalışır.
      return const Scaffold(body: SizedBox.shrink());
    }
    final meta = l10n.albumMeta(
      issue.number.toString().padLeft(2, '0'),
      issue.pages.length,
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Geri butonu sabit; sayfalar altında kayar.
            // Sağ üstte paylaş: PDF'i hazırlar, paylaşım sayfası "Dosyalara Kaydet"i de
            // içerir (indirme ayrı bir buton değil).
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                children: [
                  AppIconButton.plain(
                    icon: AppIcons.back,
                    semanticLabel: l10n.commonBack,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const Spacer(),
                  _SharePdfButton(issue: issue),
                ],
              ),
            ),
            Expanded(
              child: AppStaggerGroup(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    AppSpacing.xs,
                    AppSpacing.screenPadding,
                    MediaQuery.paddingOf(context).bottom,
                  ),
                  children: [
                    ClampedTextScale.display(
                      child: Semantics(
                        header: true,
                        child: Text(
                          issue.title,
                          style: context.text.display.copyWith(
                            color: context.colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      meta,
                      style: context.text.bodySmall.copyWith(
                        color: context.colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    for (final (i, (left, right)) in spreads(
                      issue.pages.length,
                    ).indexed) ...[
                      AppStaggerIn(
                        index: i,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _slot(issue, left)),
                            Expanded(child: _slot(issue, right)),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slot(Issue issue, int? index) => index == null
      ? const SizedBox.shrink()
      : _PageThumb(issue: issue, index: index);
}

class _PageThumb extends StatelessWidget {
  const _PageThumb({required this.issue, required this.index});

  final Issue issue;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final template = AppScope.read(context)
        .catalog[issue.pages[index].templateId];
    final label = switch (template?.kind) {
      TemplateKind.cover => l10n.albumCoverLabel,
      TemplateKind.back => l10n.albumBackLabel,
      _ => l10n.albumPageLabel(index + 1),
    };
    return AppPressable(
      onPressed: () => PageEditorScreen.open(context, issue.id, index),
      semanticLabel: label,
      minWidth: 0,
      scaleOnPress: false,
      focusShape: const RoundedRectangleBorder(),
      builder: (context, pressed) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.all(color: pressed ? c.borderControl : c.border),
            ),
            child: ExcludeSemantics(
              child:
                  index == coverPageIndex(issue, AppScope.read(context).catalog)
                  ? AlbumCoverHero(
                      issueId: issue.id,
                      child: IssuePageView(
                        issue: issue,
                        pageIndex: index,
                        semanticLabel: label,
                      ),
                    )
                  : IssuePageView(
                      issue: issue,
                      pageIndex: index,
                      semanticLabel: label,
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          ExcludeSemantics(
            child: Text(
              label,
              textAlign: index.isOdd ? TextAlign.start : TextAlign.end,
              style: context.text.caption.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Okuma PDF'ini hazırlayıp iOS/Android paylaşım sayfasını açar. Hazırlanırken buton
/// yerinde yükleniyor göstergesi durur; ikinci dokunuş yok sayılır.
class _SharePdfButton extends StatefulWidget {
  const _SharePdfButton({required this.issue});

  final Issue issue;

  @override
  State<_SharePdfButton> createState() => _SharePdfButtonState();
}

class _SharePdfButtonState extends State<_SharePdfButton> {
  bool _busy = false;

  Future<void> _share() async {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    // iPad'de paylaşım penceresi butona bağlanır.
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final issue = widget.issue;
    AppHaptics.light();
    final kind = await SharePdfSheet.show(context, issue);
    if (kind == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final number = issue.number.toString().padLeft(2, '0');
      final file = await exportIssuePdf(
        library: library,
        issue: issue,
        kind: kind,
        creator: l10n.appTitle,
        fileName: switch (kind) {
          PdfKind.reading => l10n.albumPdfFileName(issue.title, number),
          PdfKind.booklet => l10n.albumBookletFileName(issue.title, number),
        },
      );
      if (!mounted) return;
      setState(() => _busy = false);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/pdf')],
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      AppHaptics.error();
      messenger.showSnackBar(SnackBar(content: Text(l10n.albumPdfFailed)));
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_busy) {
      return SizedBox.square(
        dimension: AppSpacing.touchTarget,
        child: Center(
          child: Semantics(
            label: l10n.albumPdfPreparing,
            liveRegion: true,
            child: SizedBox.square(
              dimension: AppIconSize.s20,
              child: CircularProgressIndicator.adaptive(
                valueColor: AlwaysStoppedAnimation(
                  context.colors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return AppIconButton.plain(
      icon: AppIcons.share,
      semanticLabel: l10n.albumSharePdf,
      onPressed: widget.issue.pages.isEmpty ? null : _share,
    );
  }
}
