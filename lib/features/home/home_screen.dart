import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/app_scope.dart';
import '../../app/root_shell.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/clamped_text_scale.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/foundations/text_case.dart';
import '../../core/design_system/tokens/app_radius.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/issue/issue.dart';
import '../../l10n/app_localizations.dart';
import '../album/album_screen.dart';
import '../shared/album_cover.dart';
import '../settings/settings_screen.dart';
import '../shared/issue_page_view.dart';

/// Ana sayfa (Öneri 2): bu ay, son düzenlenen albüm ("Devam et").
///
/// "Son pullar" bölümü pullara fotoğraf eklenebildiğinde gelir (N2).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    final issues = library.albums;
    final locale = Localizations.localeOf(context);
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final month = AppTextCase.upper(
      DateFormat.yMMMM(locale.languageCode).format(DateTime.now()),
      locale,
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.xl,
            AppSpacing.screenPadding,
            // Kabuk, alttaki cam çubuğu güvenli alana katar.
            MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    month,
                    style: context.text.overline.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ),
                AppIconButton.plain(
                  icon: AppIcons.settings,
                  semanticLabel: l10n.settingsTitle,
                  onPressed: () => SettingsScreen.open(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            ClampedTextScale.display(
              child: Semantics(
                header: true,
                child: Text(
                  l10n.homeThisMonth,
                  style: context.text.display.copyWith(color: c.textPrimary),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (issues.isEmpty)
              const _EmptyCard()
            else
              _ContinueCard(issue: issues.first),
          ],
        ),
      ),
    );
  }
}

/// Kitapçık baskısında sayfa sayısı 4'ün katı olmalı (PRODUCT.md §6).
int _pagesToPrint(int pages) => (4 - pages % 4) % 4;

/// Son düzenlenen albüm. Dokununca albüm açılır.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.issue});

  final Issue issue;

  /// Kart içindeki kapak genişliği (A5 oranında yükseklik).
  static const double _coverWidth = 112;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final locale = Localizations.localeOf(context);
    final c = context.colors;
    final meta = l10n.albumMeta(
      issue.number.toString().padLeft(2, '0'),
      issue.pages.length,
    );
    final missing = _pagesToPrint(issue.pages.length);
    final printNote = missing == 0
        ? l10n.homePrintReady
        : l10n.homePrintHint(missing);

    return AppPressable(
      onPressed: () => AlbumScreen.open(context, issue.id),
      semanticLabel: '${l10n.homeContinue}, ${issue.title}, $meta',
      semanticHint: l10n.albumOpenHint,
      semanticValue: printNote,
      minWidth: double.infinity,
      focusShape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.xl)),
      ),
      builder: (context, _) => ExcludeSemantics(
        child: DecoratedBox(
          decoration: AppRadius.decoration(
            radius: AppRadius.xl,
            color: c.surface,
            elevation: context.elevation.e1,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (issue.pages.isNotEmpty)
                  SizedBox(
                    width: _coverWidth,
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        border: Border.all(color: c.border),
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
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppTextCase.upper(l10n.homeContinue, locale),
                        style: context.text.overline.copyWith(
                          color: c.brandText,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ClampedTextScale.display(
                        child: Text(
                          issue.title,
                          style: context.text.h1.copyWith(color: c.textPrimary),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        meta,
                        style: context.text.bodySmall.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        printNote,
                        style: context.text.bodySmall.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Hiç albüm yokken: davet.
class _EmptyCard extends StatelessWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return DecoratedBox(
      decoration: AppRadius.decoration(
        radius: AppRadius.xl,
        color: c.surface,
        elevation: context.elevation.e1,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClampedTextScale.display(
              child: Text(
                l10n.homeEmptyTitle,
                style: context.text.h1.copyWith(color: c.textPrimary),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.homeEmptyBody,
              style: context.text.body.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton.primary(
              label: l10n.newAlbum,
              icon: AppIcons.plus,
              fullWidth: false,
              onPressed: ShellScope.of(context).newAlbum,
            ),
          ],
        ),
      ),
    );
  }
}
