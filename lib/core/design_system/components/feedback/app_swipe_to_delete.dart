import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../foundations/app_haptics.dart';
import '../../foundations/app_icons.dart';
import '../../foundations/context_extensions.dart';
import '../../tokens/app_radius.dart';
import '../../tokens/app_spacing.dart';
import '../buttons/app_button.dart';
import 'app_sheet.dart';

/// Liste satırı: sola kaydırınca kırmızı zeminde çöp kutusu belirir. Bırakınca
/// [confirm] sorulur; onaylanırsa [onDelete] çalışır, vazgeçilirse satır yerine döner.
/// Satırı listeden hemen kaldırmak ve geri alma sunmak çağıranın işidir. Ekran
/// okuyucuda aynı iş "[label]" eylemiyle yapılır.
class AppSwipeToDelete extends StatelessWidget {
  const AppSwipeToDelete({
    required super.key,
    required this.label,
    required this.confirm,
    required this.onDelete,
    required this.child,
    this.enabled = true,
  });

  /// false iken kaydırma kapalı (ör. seçme modunda).
  final bool enabled;

  /// Silme eyleminin adı ("Tabakayı sil").
  final String label;

  /// Satırı listeden hemen (aynı karede) kaldırmalı.
  final VoidCallback onDelete;

  /// "Silmek istediğine emin misin?"; true dönerse silinir.
  final Future<bool> Function() confirm;

  final Widget child;

  /// Silme onayı: başlık, açıklama, kırmızı onay ve vazgeç düğmesi.
  static Future<bool> confirmSheet(
    BuildContext context, {
    required String title,
    required String body,
    required String cancelLabel,
  }) async {
    final result = await AppSheet.show<bool>(
      context,
      title: title,
      builder: (sheetContext) => Text(
        body,
        style: sheetContext.text.body.copyWith(
          color: sheetContext.colors.textSecondary,
        ),
      ),
      footer: Builder(
        builder: (sheetContext) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton.destructive(
              label: title,
              icon: AppIcons.trash,
              fullWidth: true,
              onPressed: () => Navigator.of(sheetContext).pop(true),
            ),
            AppButton.tertiary(
              label: cancelLabel,
              fullWidth: true,
              onPressed: () => Navigator.of(sheetContext).pop(false),
            ),
          ],
        ),
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: label): () async {
          if (await confirm()) onDelete();
        },
      },
      child: Dismissible(
        key: key!,
        direction: enabled
            ? DismissDirection.endToStart
            : DismissDirection.none,
        onUpdate: (d) {
          if (d.reached && !d.previousReached) AppHaptics.medium();
        },
        confirmDismiss: (_) => confirm(),
        onDismissed: (_) => onDelete(),
        background: DecoratedBox(
          decoration: AppRadius.decoration(
            radius: AppRadius.md,
            color: c.error,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.lg),
              child: Icon(
                AppIcons.trash,
                size: AppIconSize.s24,
                color: c.onError,
                semanticLabel: label,
              ),
            ),
          ),
        ),
        // Satırın kendi zemini yok; kayarken altındaki kırmızı içinden görünmesin.
        child: ColoredBox(color: c.canvas, child: child),
      ),
    );
  }
}
