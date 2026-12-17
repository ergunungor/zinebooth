import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_motion.dart';
import '../../core/design_system/tokens/app_radius.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../l10n/app_localizations.dart';

/// Listede çoklu seçim: basılı tutunca seçme modu açılır, satırlara dokunmak seçer.
/// Seçim boşalınca mod kapanır.
class SelectionController extends ChangeNotifier {
  final Set<String> _ids = {};

  Set<String> get ids => Set.unmodifiable(_ids);
  bool get active => _ids.isNotEmpty;
  bool contains(String id) => _ids.contains(id);

  void toggle(String id) {
    if (!_ids.remove(id)) _ids.add(id);
    notifyListeners();
  }

  void clear() {
    if (_ids.isEmpty) return;
    _ids.clear();
    notifyListeners();
  }
}

/// Seçim durumunu alt ağaca verir; seçme modunda geri hareketi önce seçimi kapatır.
class SelectionHost extends StatefulWidget {
  const SelectionHost({super.key, required this.child});

  final Widget child;

  static SelectionController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SelectionScope>()!.notifier!;

  @override
  State<SelectionHost> createState() => _SelectionHostState();
}

class _SelectionHostState extends State<SelectionHost> {
  final SelectionController _controller = SelectionController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, child) => PopScope(
        canPop: !_controller.active,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _controller.clear();
        },
        child: child!,
      ),
      child: _SelectionScope(notifier: _controller, child: widget.child),
    );
  }
}

class _SelectionScope extends InheritedNotifier<SelectionController> {
  const _SelectionScope({required super.notifier, required super.child});
}

/// Ekranın üst satırı: normalde [normal]; seçme modunda kapat, "3 seçili", paylaş, sil.
class SelectionHeader extends StatelessWidget {
  const SelectionHeader({
    super.key,
    required this.normal,
    required this.onShare,
    required this.onDelete,
  });

  final Widget normal;
  final void Function(BuildContext context, Set<String> ids) onShare;
  final void Function(BuildContext context, Set<String> ids) onDelete;

  @override
  Widget build(BuildContext context) {
    final selection = SelectionHost.of(context);
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return AnimatedSwitcher(
      duration: context.motion.fast,
      child: !selection.active
          ? KeyedSubtree(key: const ValueKey('normal'), child: normal)
          : Padding(
              key: const ValueKey('select'),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                children: [
                  AppIconButton.plain(
                    icon: AppIcons.close,
                    semanticLabel: l10n.selectionCancel,
                    onPressed: selection.clear,
                  ),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.selectionCount(selection.ids.length),
                        textAlign: TextAlign.center,
                        style: context.text.label.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  Builder(
                    builder: (context) => AppIconButton.plain(
                      icon: AppIcons.share,
                      semanticLabel: l10n.selectionShare,
                      onPressed: () => onShare(context, selection.ids),
                    ),
                  ),
                  AppIconButton.plain(
                    icon: AppIcons.trash,
                    semanticLabel: l10n.selectionDelete,
                    onPressed: () => onDelete(context, selection.ids),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Seçilebilir satır: basılı tutunca seçme modunu açar; moddayken solda seçim halkası
/// belirir, satıra dokunmak seçer ya da bırakır (satırın kendi dokunuşu kapanır).
class SelectableRow extends StatelessWidget {
  const SelectableRow({
    super.key,
    required this.id,
    required this.label,
    required this.child,
  });

  final String id;

  /// Ekran okuyucu için satırın adı.
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final selection = SelectionHost.of(context);
    final l10n = AppLocalizations.of(context);
    final active = selection.active;
    final selected = selection.contains(id);
    final c = context.colors;
    final motion = context.motion;
    return Semantics(
      customSemanticsActions: active
          ? null
          : {
              CustomSemanticsAction(label: l10n.selectionStart): () =>
                  selection.toggle(id),
            },
      child: GestureDetector(
        onLongPress: active
            ? null
            : () {
                AppHaptics.medium();
                selection.toggle(id);
              },
        child: Row(
          children: [
            AnimatedSize(
              duration: motion.reduceMotion ? Duration.zero : motion.fast,
              curve: AppMotion.move,
              child: active
                  ? Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: AppSpacing.sm,
                      ),
                      child: AnimatedContainer(
                        duration: motion.fast,
                        width: AppIconSize.s24,
                        height: AppIconSize.s24,
                        decoration: AppRadius.circle(
                          color: selected ? c.brand : null,
                          side: BorderSide(
                            color: selected ? c.brand : c.borderControl,
                          ),
                        ),
                        child: selected
                            ? Icon(
                                AppIcons.check,
                                size: AppIconSize.s16,
                                color: c.onBrand,
                              )
                            : null,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Expanded(
              child: Stack(
                children: [
                  ExcludeSemantics(excluding: active, child: child),
                  if (active)
                    Positioned.fill(
                      child: AppPressable(
                        semanticLabel: label,
                        semanticSelected: selected,
                        scaleOnPress: false,
                        onPressed: () {
                          AppHaptics.selection();
                          selection.toggle(id);
                        },
                        builder: (context, _) => const SizedBox.expand(),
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
