import 'package:flutter/widgets.dart';

import '../core/data/issue_library.dart';

/// [IssueLibrary]'yi ağaca verir (DECISIONS.md, karar 6: InheritedWidget, paketsiz).
class AppScope extends InheritedNotifier<IssueLibrary> {
  const AppScope({
    super.key,
    required IssueLibrary library,
    required super.child,
  }) : super(notifier: library);

  /// Değişiklikleri dinler: kütüphane değişince çağıran yeniden çizilir.
  static IssueLibrary of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Dinlemeden erişim (buton işleyicileri için).
  static IssueLibrary read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
