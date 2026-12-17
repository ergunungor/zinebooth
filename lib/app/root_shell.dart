import 'dart:async';
import 'dart:math' as math;

import 'package:liquid_glass_renderer/liquid_glass_renderer.dart'
    show LiquidStretch;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/backup/backup_files.dart';
import '../core/data/issue_library.dart';
import '../core/design_system/components/buttons/app_button.dart';
import '../core/design_system/components/feedback/app_banner.dart';
import '../core/design_system/components/navigation/app_tab_bar.dart';
import '../core/design_system/components/surfaces/app_glass.dart';
import '../core/design_system/foundations/app_icons.dart';
import '../core/design_system/foundations/app_pressable.dart';
import '../core/design_system/foundations/clamped_text_scale.dart';
import '../core/design_system/foundations/context_extensions.dart';
import '../core/design_system/tokens/app_spacing.dart';
import '../features/albums/album_backup_actions.dart';
import '../core/domain/issue/issue.dart';
import '../features/album/album_screen.dart';
import '../features/album/page_editor_screen.dart';
import '../features/albums/albums_screen.dart';
import '../features/albums/new_album_sheet.dart';
import '../features/customize/customize_screen.dart';
import '../features/home/home_screen.dart';
import '../l10n/app_localizations.dart';
import 'app_scope.dart';
import 'undo_bar.dart';
import '../core/design_system/components/feedback/app_undo_bar.dart';
import '../core/design_system/foundations/app_haptics.dart';
import '../core/design_system/tokens/app_motion.dart';

/// Sekmeler (DECISIONS.md, karar 18).
enum AppTab { home, albums, customize }

/// Sekmelerin altındaki ekranların kabuğa ulaştığı yer.
class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required this.newAlbum, required super.child});

  /// Yeni albüm akışını başlatır (açıksa ikinci kez açmaz).
  final VoidCallback newAlbum;

  static ShellScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellScope>()!;

  @override
  bool updateShouldNotify(ShellScope oldWidget) =>
      newAlbum != oldWidget.newAlbum;
}

/// Uygulamanın kabuğu: kütüphane durumu, sekmeler, yüzen cam çubuk ve "+" butonu
/// (DECISIONS.md, karar 19).
class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  AppTab _tab = AppTab.home;

  // Her sekme kendi gezinme geçmişini tutar.
  final Map<AppTab, GlobalKey<NavigatorState>> _navigators = {
    for (final t in AppTab.values) t: GlobalKey<NavigatorState>(),
  };
  final Map<AppTab, HeroController> _heroes = {
    for (final t in AppTab.values)
      t: MaterialApp.createMaterialHeroController(),
  };

  bool _creating = false;

  /// "Bununla aç" ile gelen yedek dosyaları (karar 40); kütüphane hazır olunca açılır.
  final List<String> _incoming = [];
  StreamSubscription<String>? _opened;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    _opened = BackupFiles.opened.listen((path) {
      _incoming.add(path);
      _restoreIncoming();
    });
    unawaited(BackupFiles.listen());
  }

  /// Sekme çubuğunun üstündeki geri alma çubuğu.
  final UndoBar _undo = UndoBar();

  @override
  void dispose() {
    _undo.dispose();
    _opened?.cancel();
    for (final h in _heroes.values) {
      h.dispose();
    }
    super.dispose();
  }

  /// Gelen yedekleri sırayla yeni albüm olarak açar ve Albümler sekmesinde gösterir.
  Future<void> _restoreIncoming() async {
    if (_restoring || !mounted) return;
    if (AppScope.read(context).status != LibraryStatus.ready) return;
    _restoring = true;
    try {
      while (_incoming.isNotEmpty && mounted) {
        final issue = await restoreBackup(context, _incoming.removeAt(0));
        if (issue == null || !mounted) continue;
        // Serbest sayfa yedeği Özelleştir'de, düzenleyicide açılır (karar 42).
        final board = issue.kind == IssueKind.board;
        final tab = board ? AppTab.customize : AppTab.albums;
        setState(() => _tab = tab);
        final navigator = _navigators[tab]!.currentState;
        navigator?.popUntil((r) => r.isFirst);
        unawaited(
          navigator?.push(
            MaterialPageRoute<void>(
              builder: (_) => board
                  ? PageEditorScreen(issueId: issue.id, initialPage: 0)
                  : AlbumScreen(issueId: issue.id),
            ),
          ),
        );
      }
    } finally {
      _restoring = false;
    }
  }

  void _select(int index) {
    final tab = AppTab.values[index];
    if (tab == _tab) {
      // Seçili sekmeye tekrar dokunmak o sekmenin başına döner (iOS).
      _navigators[tab]!.currentState?.popUntil((r) => r.isFirst);
      return;
    }
    setState(() => _tab = tab);
  }

  Future<void> _newAlbum() async {
    if (_creating) return;
    _creating = true;
    try {
      final issue = await createAlbum(context);
      if (issue == null || !mounted) return;
      // Özelleştir'den oluşturulduysa Albümler'e geçilir. Yeni albüm hemen açılır.
      if (_tab == AppTab.customize) setState(() => _tab = AppTab.albums);
      final navigator = _navigators[_tab]!.currentState;
      // Beklenmez: albüm açıkken "+" yine çalışsın.
      if (navigator != null) {
        unawaited(
          navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => AlbumScreen(issueId: issue.id),
            ),
          ),
        );
      }
    } finally {
      _creating = false;
    }
  }

  Widget _root(AppTab tab) => switch (tab) {
    AppTab.home => const HomeScreen(),
    AppTab.albums => const AlbumsScreen(),
    AppTab.customize => const CustomizeScreen(),
  };

  Future<void> _handleBack() async {
    final popped = await _navigators[_tab]!.currentState?.maybePop() ?? false;
    if (!popped) await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    // Kütüphane yüklenmeden gelen yedek, hazır olunca açılır.
    if (_incoming.isNotEmpty && library.status == LibraryStatus.ready) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _restoreIncoming());
    }
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.canvas,
      body: switch (library.status) {
        LibraryStatus.loading => const _LoadingView(),
        LibraryStatus.failed => _FailedView(onRetry: library.init),
        LibraryStatus.ready => _tabs(context, library),
      },
    );
  }

  Widget _tabs(BuildContext context, IssueLibrary library) {
    final l10n = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    final barBottom = math.max(
      AppSpacing.md,
      media.padding.bottom - AppSpacing.sm,
    );
    final barTop = barBottom + AppTabBar.height;
    // Sekme içerikleri alttaki çubuğu güvenli alan sayar.
    final contentMedia = media.copyWith(
      padding: media.padding.copyWith(bottom: barTop + AppSpacing.md),
    );

    return ShellScope(
      newAlbum: _newAlbum,
      child: UndoBarScope(
        bar: _undo,
        child: NavigatorPopHandler<Object?>(
          onPopWithResult: (_) => _handleBack(),
          child: Stack(
            children: [
              MediaQuery(
                data: contentMedia,
                child: IndexedStack(
                  index: _tab.index,
                  children: [
                    for (final tab in AppTab.values)
                      HeroControllerScope(
                        controller: _heroes[tab]!,
                        child: Navigator(
                          key: _navigators[tab],
                          onGenerateRoute: (settings) =>
                              MaterialPageRoute<void>(
                                settings: settings,
                                builder: (_) => _root(tab),
                              ),
                        ),
                      ),
                  ],
                ),
              ),
              if (library.saveError != null)
                Positioned(
                  left: AppSpacing.screenPadding,
                  right: AppSpacing.screenPadding,
                  bottom: barTop + AppSpacing.sm,
                  child: AppBanner(
                    message: l10n.saveFailed,
                    actionLabel: l10n.commonRetry,
                    onAction: library.retrySaves,
                  ),
                ),
              Positioned(
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: barBottom,
                child: AppGlassLayer(
                  child: AppGlassGroup(
                    child: Row(
                      children: [
                        Expanded(
                          child: AppTabBar(
                            selectedIndex: _tab.index,
                            onSelected: _select,
                            items: [
                              AppTabItem(
                                icon: AppIcons.home,
                                label: l10n.tabHome,
                              ),
                              AppTabItem(
                                icon: AppIcons.albums,
                                label: l10n.tabAlbums,
                              ),
                              AppTabItem(
                                icon: AppIcons.customize,
                                label: l10n.tabCustomize,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _NewAlbumButton(onPressed: _newAlbum),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: barTop + AppSpacing.sm,
                child: _UndoSlot(bar: _undo),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Geri alma çubuğu: alttan kayarak ve belirerek gelir, aynı yoldan gider.
class _UndoSlot extends StatelessWidget {
  const _UndoSlot({required this.bar});

  final UndoBar bar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final motion = context.motion;
    return ListenableBuilder(
      listenable: bar,
      builder: (context, _) {
        final entry = bar.entry;
        return AnimatedSwitcher(
          duration: motion.reduceMotion ? motion.fast : motion.standard,
          switchInCurve: AppMotion.enter,
          switchOutCurve: AppMotion.exit,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: motion.reduceMotion
                ? child
                : SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.4),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
          ),
          child: entry == null
              ? const SizedBox.shrink()
              : AppGlassLayer(
                  key: ObjectKey(entry),
                  child: AppUndoBar(
                    message: entry.message,
                    actionLabel: l10n.undoCancel,
                    onAction: () {
                      AppHaptics.light();
                      bar.undo();
                    },
                  ),
                ),
        );
      },
    );
  }
}

/// Sağdaki yuvarlak, marka renginde cam "+" butonu.
class _NewAlbumButton extends StatelessWidget {
  const _NewAlbumButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppPressable(
      onPressed: onPressed,
      semanticLabel: AppLocalizations.of(context).newAlbum,
      focusShape: const CircleBorder(),
      builder: (context, pressed) {
        final button = AppGlass.circle(
          height: AppTabBar.height,
          tint: pressed ? c.brandPressed : c.brand,
          grouped: true,
          child: Icon(AppIcons.plus, size: AppIconSize.s32, color: c.onBrand),
        );
        if (AppGlassLayer.opaqueOf(context) || context.motion.reduceMotion) {
          return button;
        }
        // Basınca şişer, parmakla çekilince esner; çubuğa yaklaşınca onunla birleşir.
        return LiquidStretch(child: button);
      },
    );
  }
}

/// Kütüphane açılırken: hızlı açılışta hiçbir şey görünmez, gecikirse gösterge çıkar.
class _LoadingView extends StatefulWidget {
  const _LoadingView();

  @override
  State<_LoadingView> createState() => _LoadingViewState();
}

class _LoadingViewState extends State<_LoadingView> {
  static const Duration _showAfter = Duration(milliseconds: 400);

  late final Timer _timer;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_showAfter, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.expand();
    return Center(
      child: Semantics(
        label: AppLocalizations.of(context).libraryLoading,
        liveRegion: true,
        child: CircularProgressIndicator.adaptive(
          valueColor: AlwaysStoppedAnimation(context.colors.textSecondary),
        ),
      ),
    );
  }
}

/// Kütüphane açılamadı: ne olduğunu söyler ve tekrar denetir.
class _FailedView extends StatelessWidget {
  const _FailedView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenPadding,
          ),
          child: Semantics(
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClampedTextScale.display(
                  child: Text(
                    l10n.libraryFailedTitle,
                    style: context.text.h1.copyWith(color: c.textPrimary),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.libraryFailedBody,
                  style: context.text.body.copyWith(color: c.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton.primary(
                  label: l10n.commonRetry,
                  icon: AppIcons.retry,
                  fullWidth: false,
                  onPressed: onRetry,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
