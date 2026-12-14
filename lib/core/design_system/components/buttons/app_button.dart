import 'package:flutter/cupertino.dart';

import '../../../../l10n/app_localizations.dart';
import '../../foundations/app_icons.dart';
import '../../foundations/app_pressable.dart';
import '../../foundations/context_extensions.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_motion.dart';
import '../../tokens/app_radius.dart';
import '../../tokens/app_spacing.dart';

enum AppButtonVariant { primary, secondary, inverse, tertiary, destructive }

enum AppButtonSize { large, medium, small }

/// Tek buton sınıfı. Hepsi hap biçimli (Perfora). Ekran başına tek Primary.
///
/// - **primary:** posta kırmızısı dolgu ("Albüme ekle").
/// - **secondary:** mürekkep konturlu, dolgusuz ("Görseli kaydet").
/// - **inverse:** mürekkep dolgu, kağıt metin ("Haber ver").
/// - **tertiary:** dolgusuz kırmızı metin ("Fotoğrafı değiştir").
/// - **destructive:** dolgusuz hata rengi metin ("Sayfayı sil").
///
/// Titreşim vermez; çağıran `onPressed` içinde `AppHaptics` kullanır.
class AppButton extends StatelessWidget {
  const AppButton._({
    super.key,
    required this.variant,
    required this.label,
    required this.onPressed,
    this.icon,
    this.size = AppButtonSize.large,
    this.fullWidth,
    this.isLoading = false,
  });

  const AppButton.primary({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    AppButtonSize size = AppButtonSize.large,
    bool? fullWidth,
    bool isLoading = false,
  }) : this._(
         key: key,
         variant: AppButtonVariant.primary,
         label: label,
         onPressed: onPressed,
         icon: icon,
         size: size,
         fullWidth: fullWidth,
         isLoading: isLoading,
       );

  const AppButton.secondary({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    AppButtonSize size = AppButtonSize.large,
    bool? fullWidth,
    bool isLoading = false,
  }) : this._(
         key: key,
         variant: AppButtonVariant.secondary,
         label: label,
         onPressed: onPressed,
         icon: icon,
         size: size,
         fullWidth: fullWidth,
         isLoading: isLoading,
       );

  const AppButton.inverse({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    AppButtonSize size = AppButtonSize.large,
    bool? fullWidth,
    bool isLoading = false,
  }) : this._(
         key: key,
         variant: AppButtonVariant.inverse,
         label: label,
         onPressed: onPressed,
         icon: icon,
         size: size,
         fullWidth: fullWidth,
         isLoading: isLoading,
       );

  const AppButton.tertiary({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    AppButtonSize size = AppButtonSize.medium,
    bool? fullWidth,
  }) : this._(
         key: key,
         variant: AppButtonVariant.tertiary,
         label: label,
         onPressed: onPressed,
         icon: icon,
         size: size,
         fullWidth: fullWidth,
       );

  const AppButton.destructive({
    Key? key,
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
    AppButtonSize size = AppButtonSize.medium,
    bool? fullWidth,
  }) : this._(
         key: key,
         variant: AppButtonVariant.destructive,
         label: label,
         onPressed: onPressed,
         icon: icon,
         size: size,
         fullWidth: fullWidth,
       );

  final AppButtonVariant variant;
  final String label;

  /// Null ise buton disabled.
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonSize size;

  /// Boşsa: Large tam genişlik, diğerleri içeriğe sığar.
  final bool? fullWidth;
  final bool isLoading;

  static const double _pressedOpacity = 0.5;
  static const double _outlineWidth = 1.5;
  static const double _largeHeight = 52;
  static const double _smallHeight = 32;

  _Palette _palette(AppColors c) {
    switch (variant) {
      case AppButtonVariant.primary:
        return _Palette(
          fill: c.brand,
          pressedFill: c.brandPressed,
          content: c.onBrand,
          disabledFill: c.surfaceMuted,
          disabledContent: c.textDisabled,
        );
      case AppButtonVariant.secondary:
        return _Palette(
          outline: c.textPrimary,
          pressedFill: c.surfacePressed,
          content: c.textPrimary,
          disabledContent: c.textDisabled,
        );
      case AppButtonVariant.inverse:
        return _Palette(
          fill: c.inverseSurface,
          pressedFill: c.textSecondary,
          content: c.onInverse,
          disabledFill: c.surfaceMuted,
          disabledContent: c.textDisabled,
        );
      case AppButtonVariant.tertiary:
        return _Palette(content: c.brandText, disabledContent: c.textDisabled);
      case AppButtonVariant.destructive:
        return _Palette(content: c.error, disabledContent: c.textDisabled);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final motion = context.motion;
    final palette = _palette(c);
    final enabled = onPressed != null;

    final (minHeight, horizontal, iconSize) = switch (size) {
      AppButtonSize.large => (_largeHeight, AppSpacing.xl, AppIconSize.s20),
      AppButtonSize.medium => (
        AppSpacing.touchTarget,
        AppSpacing.lg,
        AppIconSize.s20,
      ),
      AppButtonSize.small => (_smallHeight, AppSpacing.sm, AppIconSize.s16),
    };
    final isFullWidth = fullWidth ?? size == AppButtonSize.large;

    final contentColor = enabled
        ? palette.content
        : (palette.disabledContent ?? palette.content);

    final textStyle =
        (size == AppButtonSize.small
                ? context.text.buttonSmall
                : context.text.button)
            .copyWith(color: contentColor);

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: iconSize, color: contentColor),
          const SizedBox(width: AppSpacing.xs),
        ],
        Flexible(
          child: Text(label, style: textStyle, textAlign: TextAlign.center),
        ),
      ],
    );

    final body = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: horizontal,
        vertical: size == AppButtonSize.small ? AppSpacing.xxs : AppSpacing.xs,
      ),
      child: isLoading
          ? Stack(
              alignment: Alignment.center,
              children: [
                // Genişlik sabit kalsın diye etiket görünmez ama yerinde.
                Opacity(opacity: 0, child: content),
                CupertinoActivityIndicator(
                  color: contentColor,
                  radius: iconSize / 2,
                ),
              ],
            )
          : content,
    );

    final hasBody = palette.fill != null || palette.outline != null;

    return AppPressable(
      onPressed: onPressed,
      isBusy: isLoading,
      semanticLabel: label,
      semanticValue: isLoading
          ? AppLocalizations.of(context).commonLoading
          : null,
      // Dolgusuz ve konturuz varyantlar yalnızca opaklıkla tepki verir.
      scaleOnPress: hasBody,
      minWidth: isFullWidth ? double.infinity : AppSpacing.touchTarget,
      builder: (context, pressed) {
        final fill = !enabled
            ? palette.disabledFill
            : (pressed ? palette.pressedFill : palette.fill);
        final outline = palette.outline == null
            ? null
            : BorderSide(
                color: enabled ? palette.outline! : c.border,
                width: _outlineWidth,
              );
        final dimOnPress = !hasBody && enabled && pressed;
        return ConstrainedBox(
          // AnimatedContainer constraint'leri enterpole edemediği için dışarıda.
          constraints: BoxConstraints(
            minWidth: isFullWidth ? double.infinity : 0,
            minHeight: minHeight,
          ),
          child: AnimatedContainer(
            duration: motion.fast,
            curve: AppMotion.move,
            decoration: AppRadius.decoration(
              radius: AppRadius.pill,
              color: fill,
              side: outline,
            ),
            child: AnimatedOpacity(
              duration: motion.fast,
              opacity: dimOnPress ? _pressedOpacity : 1,
              child: Center(widthFactor: 1, heightFactor: 1, child: body),
            ),
          ),
        );
      },
    );
  }
}

class _Palette {
  const _Palette({
    required this.content,
    this.fill,
    this.outline,
    this.pressedFill,
    this.disabledFill,
    this.disabledContent,
  });

  final Color content;

  /// Null: dolgusuz.
  final Color? fill;

  /// Kontur rengi; null ise kontur yok.
  final Color? outline;
  final Color? pressedFill;
  final Color? disabledFill;
  final Color? disabledContent;
}
