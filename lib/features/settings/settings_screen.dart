import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_radius.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../l10n/app_localizations.dart';

/// Ayarlar (karar 35): arayüz dili ve hakkında. Ana sayfadaki dişliden açılır.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.of(context);
    final c = context.colors;
    final current = library.languageCode;
    final languages = <(String?, String)>[
      (null, l10n.settingsLanguageSystem),
      ('tr', l10n.settingsLanguageTurkish),
      ('en', l10n.settingsLanguageEnglish),
    ];
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Semantics(
        header: true,
        child: Text(text, style: context.text.title),
      ),
    );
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
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  0,
                  AppSpacing.screenPadding,
                  AppSpacing.lg,
                ),
                children: [
                  Semantics(
                    header: true,
                    child: Text(l10n.settingsTitle, style: context.text.h1),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  heading(l10n.settingsLanguage),
                  DecoratedBox(
                    decoration: AppRadius.decoration(
                      radius: AppRadius.lg,
                      side: BorderSide(color: c.border),
                    ),
                    child: Column(
                      children: [
                        for (final (i, (code, label)) in languages.indexed) ...[
                          if (i > 0) Divider(height: 1, color: c.border),
                          _LanguageRow(
                            label: label,
                            selected: code == current,
                            onPressed: () {
                              AppHaptics.selection();
                              library.setLanguageCode(code);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.settingsLanguageHint,
                    style: context.text.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  heading(l10n.settingsAbout),
                  Text(l10n.appTitle, style: context.text.body),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    l10n.settingsPrivacy,
                    style: context.text.bodySmall.copyWith(
                      color: c.textSecondary,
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

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppPressable(
      semanticLabel: label,
      semanticSelected: selected,
      onPressed: onPressed,
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.touchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: ExcludeSemantics(
            child: Row(
              children: [
                Expanded(child: Text(label, style: context.text.body)),
                if (selected)
                  Icon(
                    AppIcons.check,
                    size: AppIconSize.s20,
                    color: c.brandText,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
