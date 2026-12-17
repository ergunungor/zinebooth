import 'dart:async';

import 'package:flutter/widgets.dart';

import '../core/design_system/tokens/app_motion.dart';

/// Gösterilen bir geri alma: mesaj, geri alma ve (geri alınmazsa) bitiş işi.
class UndoEntry {
  UndoEntry({required this.message, required this.onUndo, this.onExpire});

  final String message;
  final VoidCallback onUndo;

  /// Geri alınmadan kapanınca: süre dolunca ya da yerine yenisi gelince.
  final VoidCallback? onExpire;
}

/// Kabuktaki tek geri alma çubuğunun durumu. Aynı anda tek çubuk olur; yenisi
/// gelince eskisi geri alınmamış sayılır ve biter.
class UndoBar extends ChangeNotifier {
  UndoEntry? _entry;
  Timer? _timer;

  UndoEntry? get entry => _entry;

  /// En yakın kabuğun çubuğunda gösterir. Kabuk yoksa (testlerde) geri alma
  /// sunulamaz; iş hemen biter.
  static void show(
    BuildContext context, {
    required String message,
    required VoidCallback onUndo,
    VoidCallback? onExpire,
  }) {
    final bar = UndoBarScope.maybeOf(context);
    if (bar == null) return onExpire?.call();
    bar.present(
      UndoEntry(message: message, onUndo: onUndo, onExpire: onExpire),
    );
  }

  void present(UndoEntry entry) {
    _finish();
    _entry = entry;
    _timer = Timer(AppMotion.undoVisible, () {
      _finish();
      notifyListeners();
    });
    notifyListeners();
  }

  /// "İptal et": geri alır, çubuğu kapatır.
  void undo() {
    final entry = _entry;
    if (entry == null) return;
    _timer?.cancel();
    _entry = null;
    entry.onUndo();
    notifyListeners();
  }

  /// Açık çubuğu geri almadan kapatır.
  void _finish() {
    _timer?.cancel();
    final entry = _entry;
    _entry = null;
    entry?.onExpire?.call();
  }

  @override
  void dispose() {
    _finish();
    super.dispose();
  }
}

/// [UndoBar]'ı alt ekranlara verir.
class UndoBarScope extends InheritedWidget {
  const UndoBarScope({super.key, required this.bar, required super.child});

  final UndoBar bar;

  static UndoBar? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<UndoBarScope>()?.bar;

  @override
  bool updateShouldNotify(UndoBarScope oldWidget) => bar != oldWidget.bar;
}
