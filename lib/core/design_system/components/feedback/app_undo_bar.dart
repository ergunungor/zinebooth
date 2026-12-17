import 'package:flutter/material.dart';

import '../../foundations/app_icons.dart';
import '../../foundations/app_pressable.dart';
import '../../foundations/clamped_text_scale.dart';
import '../../foundations/context_extensions.dart';
import '../../tokens/app_spacing.dart';
import '../surfaces/app_glass.dart';

/// Geri alma çubuğu: sekme çubuğunun hemen üstünde yüzen cam kapsül (köşe 25).
/// Solda mesaj, sağda X ikonlu eylem ("İptal et"). Gösterme ve süre `UndoBar`'da.
/// [AppGlassLayer] altında kullanılır.
class AppUndoBar extends StatelessWidget {
  const AppUndoBar({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  /// Kapsülün yüksekliği; köşe yarıçapı bunun yarısı (25).
  static const double height = 50;

  /// Kapsül sabit yükseklikte; büyük metinde taşmasın diye ölçek sınırlı.
  static const double _maxTextScale = 1.3;

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      container: true,
      child: ClampedTextScale(
        maxScaleFactor: _maxTextScale,
        child: AppGlass.capsule(
          height: height,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.lg,
              end: AppSpacing.xxs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.label.copyWith(color: c.textPrimary),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                AppPressable(
                  semanticLabel: actionLabel,
                  onPressed: onAction,
                  builder: (context, _) => SizedBox(
                    height: AppSpacing.touchTarget,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: ExcludeSemantics(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              AppIcons.close,
                              size: AppIconSize.s16,
                              color: c.brandText,
                            ),
                            const SizedBox(width: AppSpacing.xxs),
                            Text(
                              actionLabel,
                              style: context.text.label.copyWith(
                                color: c.brandText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
