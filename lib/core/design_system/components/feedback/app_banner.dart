import 'package:flutter/widgets.dart';

import '../../foundations/app_icons.dart';
import '../../foundations/app_pressable.dart';
import '../../foundations/context_extensions.dart';
import '../../tokens/app_radius.dart';
import '../../tokens/app_spacing.dart';

/// Kalıcı uyarı satırı: ne olduğunu söyler, yanında tek bir eylem.
///
/// Ekran okuyucu görününce metni duyurur (canlı bölge).
class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration: AppRadius.decoration(
          radius: AppRadius.lg,
          color: c.surface,
          side: BorderSide(color: c.border),
          elevation: context.elevation.e1,
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpacing.md,
            end: AppSpacing.xs,
            top: AppSpacing.xxs,
            bottom: AppSpacing.xxs,
          ),
          child: Row(
            children: [
              Icon(AppIcons.warning, size: AppIconSize.s20, color: c.error),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Text(
                    message,
                    style: context.text.bodySmall.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ),
              AppPressable(
                onPressed: onAction,
                semanticLabel: actionLabel,
                builder: (context, pressed) => Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: Text(
                    actionLabel,
                    style: context.text.buttonSmall.copyWith(
                      color: pressed ? c.brandPressed : c.brandText,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
