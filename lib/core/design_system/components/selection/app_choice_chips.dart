import 'package:flutter/widgets.dart';

import '../../foundations/app_haptics.dart';
import '../../foundations/app_pressable.dart';
import '../../foundations/context_extensions.dart';
import '../../tokens/app_radius.dart';
import '../../tokens/app_spacing.dart';

/// Yazılı seçenekler; biri seçili. Hap biçiminde, 44'lük dokunma alanında, satıra
/// sığmayan alta geçer (uzun Türkçe adlar ve büyük yazı boyutu için).
class AppChoiceChips extends StatelessWidget {
  const AppChoiceChips({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: AppSpacing.xxs,
      children: [
        for (final (i, label) in labels.indexed)
          AppPressable(
            semanticLabel: label,
            semanticSelected: i == selected,
            onPressed: () {
              if (i == selected) return;
              AppHaptics.selection();
              onChanged(i);
            },
            builder: (context, _) => ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.touchTarget,
              ),
              child: Center(
                widthFactor: 1,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: i == selected ? c.inverseSurface : null,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: i == selected ? c.inverseSurface : c.border,
                    ),
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      style: context.text.bodySmall.copyWith(
                        color: i == selected ? c.onInverse : c.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
