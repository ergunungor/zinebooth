import 'package:flutter/material.dart';

import '../core/data/issue_library.dart';
import '../core/data/issue_store.dart';
import '../core/design_system/foundations/app_theme.dart';
import '../l10n/app_localizations.dart';
import 'app_scope.dart';
import 'app_splash.dart';
import 'root_shell.dart';

/// Uygulamanın kökü.
class ZineApp extends StatefulWidget {
  /// [library] testler içindir; verilmezse cihazdaki depo açılır.
  const ZineApp({super.key, this.library});

  final IssueLibrary? library;

  @override
  State<ZineApp> createState() => _ZineAppState();
}

class _ZineAppState extends State<ZineApp> {
  late final IssueLibrary _library;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _library =
        widget.library ?? (IssueLibrary(openStore: IssueStore.open)..init());
    // Arka plana geçerken bekleyen kayıtlar yazılır (uygulama kapatılabilir).
    _lifecycle = AppLifecycleListener(
      onInactive: _library.flush,
      onHide: _library.flush,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    if (widget.library == null) _library.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      library: _library,
      // Dil Ayarlar'dan değişince bütün uygulama yeni dille çizilir (karar 35).
      child: ListenableBuilder(
        listenable: _library,
        builder: (context, _) => MaterialApp(
          locale: switch (_library.languageCode) {
            final code? => Locale(code),
            null => null,
          },
          onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light,
          debugShowCheckedModeBanner: false,
          builder: (context, child) =>
              AppSplash(library: _library, child: child!),
          home: const RootShell(),
        ),
      ),
    );
  }
}
