import 'package:flutter/material.dart';

import '../../core/design_system/components/motion/app_stagger_in.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/clamped_text_scale.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_radius.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../l10n/app_localizations.dart';
import 'booth_styles_screen.dart';
import 'stamp_styles_screen.dart';
import '../boards/boards_screen.dart';

/// Özelleştir sekmesi: pul ve photobooth stil şablonları (DECISIONS.md, karar 21).
///
/// Şimdilik giriş ekranı; stil editörü N2'de.
class CustomizeScreen extends StatelessWidget {
  const CustomizeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.huge,
            AppSpacing.screenPadding,
            MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            ClampedTextScale.display(
              child: Semantics(
                header: true,
                child: Text(
                  l10n.tabCustomize,
                  style: context.text.display.copyWith(color: c.textPrimary),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.customizeBody,
              style: context.text.body.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppStaggerIn(
              index: 0,
              child: _StyleSection(
                icon: AppIcons.customize,
                title: l10n.customizeStamps,
                body: l10n.customizeStampsBody,
                onPressed: () => StampStylesScreen.open(context),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppStaggerIn(
              index: 1,
              child: _StyleSection(
                icon: AppIcons.images,
                title: l10n.customizePhotobooth,
                body: l10n.customizePhotoboothBody,
                onPressed: () => BoothStylesScreen.open(context),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppStaggerIn(
              index: 2,
              child: _StyleSection(
                icon: AppIcons.issue,
                title: l10n.customizeBoards,
                body: l10n.customizeBoardsBody,
                onPressed: () => BoardsScreen.open(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Henüz açılamayan bir stil bölümü: ne ayarlanacağını ve "Yakında"yı gösterir.
class _StyleSection extends StatelessWidget {
  const _StyleSection({
    required this.icon,
    required this.title,
    required this.body,
    this.onPressed,
  });

  final IconData icon;
  final String title;
  final String body;

  /// Verilirse bölüm açılır (sağda ok); yoksa "Yakında".
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final card = MergeSemantics(
      child: DecoratedBox(
        decoration: AppRadius.decoration(
          radius: AppRadius.lg,
          color: c.surface,
          side: BorderSide(color: c.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Row(
            children: [
              DecoratedBox(
                decoration: AppRadius.decoration(
                  radius: AppRadius.md,
                  color: c.surfaceMuted,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Icon(icon, size: AppIconSize.s24, color: c.brandText),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.text.title),
                    Text(
                      body,
                      style: context.text.bodySmall.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              if (onPressed == null)
                Text(
                  l10n.commonSoon,
                  style: context.text.caption.copyWith(color: c.textSecondary),
                )
              else
                Icon(
                  AppIcons.chevronRight,
                  size: AppIconSize.s20,
                  color: c.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
    final open = onPressed;
    if (open == null) return card;
    return AppPressable(
      semanticLabel: title,
      onPressed: open,
      builder: (context, _) => ExcludeSemantics(child: card),
    );
  }
}
