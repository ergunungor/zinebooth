import 'package:flutter/widgets.dart';

import '../../foundations/app_haptics.dart';
import '../../foundations/app_icons.dart';
import '../../foundations/app_pressable.dart';
import '../../foundations/context_extensions.dart';
import '../../tokens/app_spacing.dart';

/// Renk seçeneği. [color] null ise "varsayılana dön" seçeneğidir.
@immutable
class AppSwatch {
  const AppSwatch({required this.color, required this.label});

  final Color? color;

  /// Yerelleştirilmiş ad (VoiceOver ve seçili rengin yazısı).
  final String label;
}

/// Yuvarlak renk örnekleri; biri seçili. Her örnek 44'lük dokunma alanında, seçili
/// olan halka ve tik ile gösterilir. Altında seçili rengin adı yazar.
class AppColorSwatches extends StatelessWidget {
  const AppColorSwatches({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<AppSwatch> options;
  final int selected;
  final ValueChanged<int> onChanged;

  static const double _dot = AppSpacing.xxl;
  static const double _ring = 2;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.xxs,
          children: [
            for (final (i, o) in options.indexed)
              AppPressable(
                semanticLabel: o.label,
                semanticSelected: i == selected,
                onPressed: () {
                  if (i == selected) return;
                  AppHaptics.selection();
                  onChanged(i);
                },
                builder: (context, _) => SizedBox.square(
                  dimension: AppSpacing.touchTarget,
                  child: Center(
                    child: Container(
                      width: _dot,
                      height: _dot,
                      decoration: BoxDecoration(
                        color: o.color ?? c.surfaceMuted,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: i == selected ? c.textPrimary : c.border,
                          width: i == selected ? _ring : _ring / 2,
                        ),
                      ),
                      child: _mark(context, o, i == selected),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxs),
        ExcludeSemantics(
          child: Text(
            options[selected].label,
            style: context.text.caption.copyWith(color: c.textSecondary),
          ),
        ),
      ],
    );
  }

  Widget? _mark(BuildContext context, AppSwatch o, bool isSelected) {
    final c = context.colors;
    final color = o.color;
    if (color == null) {
      return Icon(AppIcons.retry, size: AppSpacing.md, color: c.textSecondary);
    }
    if (!isSelected) return null;
    final light = color.computeLuminance() > 0.5;
    return Icon(
      AppIcons.check,
      size: AppSpacing.md,
      color: light ? c.textPrimary : c.onInverse,
    );
  }
}
