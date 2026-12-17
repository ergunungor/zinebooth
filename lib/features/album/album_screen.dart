import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_scope.dart';
import '../../core/data/template_catalog.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/components/feedback/app_sheet.dart';
import '../../core/design_system/components/motion/app_stagger_in.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/clamped_text_scale.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/design_system/tokens/app_motion.dart';
import '../../core/domain/canvas_format.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/page_engine/issue_layout.dart';
import '../../core/page_engine/social_pages.dart';
import '../../core/pdf/booklet_order.dart';
import '../../core/domain/template/template.dart';
import '../../l10n/app_localizations.dart';
import '../albums/album_backup_actions.dart';
import '../shared/album_cover.dart';
import '../shared/issue_page_view.dart';
import 'issue_pdf_export.dart';
import 'page_editor_screen.dart';
import 'share_pdf_sheet.dart';
import '../social/social_png.dart';
import '../social/social_screen.dart';

/// Albüm: sayfalar basılı dergideki gibi karşılıklı (kapak sağda tek, arka kapak solda
/// tek). Bir sayfaya dokununca büyük sayfa açılır.
///
/// Sayfa yönetimi (karar 39): arka kapaktan önceki kutu temanın sayfalarından boş bir
/// sayfa ekler. Sayfa basılı tutulup sürüklenerek taşınır, diğer sayfalar kayarak yer
/// açar; kıpırdatmadan bırakılırsa Kopyala/Sil menüsü açılır. Kapaklar sabittir.
class AlbumScreen extends StatefulWidget {
  const AlbumScreen({super.key, required this.issueId});

  final String issueId;

  /// Albümü sekmenin kendi gezinme yığınında açar.
  static Future<void> open(BuildContext context, String issueId) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => AlbumScreen(issueId: issueId)),
      );

  /// Karşılıklı sayfa çiftleri; boş taraf null.
  static List<(int?, int?)> spreads(int pageCount) {
    if (pageCount == 0) return const [];
    final out = <(int?, int?)>[(null, 0)];
    for (var i = 1; i < pageCount; i += 2) {
      out.add((i, i + 1 < pageCount ? i + 1 : null));
    }
    return out;
  }

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

/// Sürüklenen sayfanın durumu.
class _Drag {
  _Drag({
    required this.id,
    required this.from,
    required this.start,
    required this.grab,
    required this.size,
  }) : to = from,
       pointer = start;

  final String id;
  final int from;
  final Offset start;

  /// Parmağın sayfa içindeki yeri.
  final Offset grab;
  final Size size;
  int to;
  Offset pointer;
  bool moved = false;
}

class _AlbumScreenState extends State<AlbumScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scroll = ScrollController();
  final GlobalKey _list = GlobalKey();
  final GlobalKey _stack = GlobalKey();
  final Map<String, GlobalKey> _keys = {};

  /// Ekran açıldığında var olan sayfalar; sonradan eklenenler belirerek gelir.
  Set<String>? _known;

  _Drag? _drag;

  /// Sayfalar yer değiştirirken (sürükleme, ekleme, kopyalama, silme) kayarak geçer.
  /// Diğer zamanlarda kapalı: ekran girişindeki kademeli yükselme yer değişikliği
  /// sanılıp ters yönde düzeltilmesin.
  bool _flipping = false;

  /// Yer değişikliği animasyonunu kısa bir süre açık tutar.
  void _flipFor(VoidCallback change) {
    setState(() => _flipping = true);
    change();
    final motion = AppMotion.of(context);
    Future<void>.delayed(motion.standard * 2, () {
      if (mounted && _drag == null) setState(() => _flipping = false);
    });
  }

  /// Parmak listenin üst/alt kenarındayken kendiliğinden kaydırma.
  late final Ticker _autoScroll = createTicker(_autoScrollTick);
  int _autoDirection = 0;

  /// Kenara bu kadar yaklaşınca kaydırma başlar; her karede bu kadar kayar.
  static const double _edge = AppSpacing.touchTarget * 1.5;
  static const double _autoStep = AppSpacing.xs;

  @override
  void dispose() {
    _autoScroll.dispose();
    _scroll.dispose();
    super.dispose();
  }

  GlobalKey _keyOf(String pageId) => _keys.putIfAbsent(pageId, GlobalKey.new);

  /// Ekranda görünen sıra: sürüklenen sayfa hedef yerindedir.
  List<int> _order(Issue issue) {
    final order = [for (var i = 0; i < issue.pages.length; i++) i];
    final drag = _drag;
    if (drag != null && drag.to != drag.from) {
      order.insert(drag.to, order.removeAt(drag.from));
    }
    return order;
  }

  @override
  Widget build(BuildContext context) {
    final library = AppScope.of(context);
    final issue = library.byId(widget.issueId);
    final l10n = AppLocalizations.of(context);
    if (issue == null) {
      // Albüm silindiyse boş ekran; geri tuşu çalışır.
      return const Scaffold(body: SizedBox.shrink());
    }
    final known = _known ??= {for (final p in issue.pages) p.id};
    final meta = l10n.albumMeta(
      issue.number.toString().padLeft(2, '0'),
      issue.pages.length,
    );
    final missing = BookletOrder.notesNeeded(issue.pages.length);

    // Sayfalar ve arka kapaktan önceki "Sayfa ekle" kutusu (null).
    final order = _order(issue);
    final items = <int?>[...order]..insert(library.insertIndex(issue), null);
    final positions = {for (final (p, i) in order.indexed) i: p};

    Widget slot(int? item) {
      if (item == null) return const SizedBox.shrink();
      final pageIndex = items[item];
      if (pageIndex == null) {
        return _AddPageTile(onPressed: () => _addPage(issue));
      }
      final page = issue.pages[pageIndex];
      final fixed = library.isFixedPage(issue, pageIndex);
      final appear = !known.contains(page.id);
      known.add(page.id);
      return _PageThumb(
        key: _keyOf(page.id),
        issue: issue,
        index: pageIndex,
        position: positions[pageIndex]!,
        alignEnd: item.isEven,
        placeholder: _drag?.id == page.id,
        appear: appear,
        flip: _flipping || _drag != null,
        onDragStart: fixed
            ? null
            : (rect, pointer) => _dragStart(issue, pageIndex, rect, pointer),
        onDragUpdate: fixed ? null : (pointer) => _dragUpdate(pointer),
        onDragEnd: fixed ? null : _dragEnd,
        onMove: fixed ? null : (delta) => _moveBy(issue, pageIndex, delta),
        onDuplicate: fixed ? null : () => _duplicate(issue, pageIndex),
        onDelete: fixed ? null : () => _delete(issue, pageIndex),
        // Kapaklar taşınmaz; basılı tutunca yalnızca paylaşma seçeneği açılır.
        onMenu: fixed ? () => _pageMenu(issue, pageIndex, fixed: true) : null,
        onShare: () => _sharePage(issue, pageIndex),
      );
    }

    final drag = _drag;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          key: _stack,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Geri butonu sabit; sayfalar altında kayar.
                // Sağ üstte paylaş: PDF'i hazırlar, paylaşım sayfası "Dosyalara Kaydet"i
                // de içerir (indirme ayrı bir buton değil).
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      AppIconButton.plain(
                        icon: AppIcons.back,
                        semanticLabel: l10n.commonBack,
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const Spacer(),
                      _ShareButton(issue: issue),
                      Builder(
                        builder: (context) => AppIconButton.plain(
                          icon: AppIcons.more,
                          semanticLabel: l10n.commonOptions,
                          onPressed: () => _albumMenu(context, issue),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: AppStaggerGroup(
                    child: ListView(
                      key: _list,
                      controller: _scroll,
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        AppSpacing.xs,
                        AppSpacing.screenPadding,
                        MediaQuery.paddingOf(context).bottom,
                      ),
                      children: [
                        ClampedTextScale.display(
                          child: Semantics(
                            header: true,
                            child: Text(
                              issue.title,
                              style: context.text.display.copyWith(
                                color: context.colors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        Text(
                          meta,
                          style: context.text.bodySmall.copyWith(
                            color: context.colors.textSecondary,
                          ),
                        ),
                        Text(
                          missing > 0
                              ? l10n.homePrintHint(missing)
                              : l10n.homePrintReady,
                          style: context.text.bodySmall.copyWith(
                            color: missing > 0
                                ? context.colors.accent
                                : context.colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        for (final (i, (left, right)) in AlbumScreen.spreads(
                          items.length,
                        ).indexed) ...[
                          // Kapağın satırı kademeli girmez: kapak karttan uçarak
                          // gelir, hedefi hareket ederse inişte kayar.
                          if (i == 0)
                            _spread(slot(left), slot(right))
                          else
                            AppStaggerIn(
                              index: i,
                              child: _spread(slot(left), slot(right)),
                            ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (drag != null) _floating(issue, drag),
          ],
        ),
      ),
    );
  }

  Widget _spread(Widget left, Widget right) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: left),
      Expanded(child: right),
    ],
  );

  /// Parmağı izleyen, hafifçe büyümüş ve gölgeli sayfa.
  Widget _floating(Issue issue, _Drag drag) {
    final box = _stack.currentContext?.findRenderObject() as RenderBox?;
    final origin = box?.localToGlobal(Offset.zero) ?? Offset.zero;
    final topLeft = drag.pointer - drag.grab - origin;
    return Positioned(
      left: topLeft.dx,
      top: topLeft.dy,
      width: drag.size.width,
      height: drag.size.height,
      child: IgnorePointer(
        child: Transform.scale(
          scale: _liftScale,
          child: DecoratedBox(
            decoration: BoxDecoration(boxShadow: context.elevation.e2.shadows),
            child: IssuePageView(
              issue: issue,
              pageIndex: drag.from,
              semanticLabel: '',
            ),
          ),
        ),
      ),
    );
  }

  /// Kaldırılan sayfanın büyümesi.
  static const double _liftScale = 1.05;

  void _dragStart(Issue issue, int index, Rect rect, Offset pointer) {
    AppHaptics.medium();
    setState(() {
      _drag = _Drag(
        id: issue.pages[index].id,
        from: index,
        start: pointer,
        grab: pointer - rect.topLeft,
        size: rect.size,
      );
    });
  }

  void _dragUpdate(Offset pointer) {
    final drag = _drag;
    if (drag == null) return;
    drag.pointer = pointer;
    if ((pointer - drag.start).distance > kTouchSlop) drag.moved = true;
    _retarget();
    _updateAutoScroll(pointer);
    setState(() {});
  }

  /// Parmağın altındaki taşınabilir sayfanın yerini hedef yapar.
  void _retarget() {
    final drag = _drag;
    final issue = AppScope.read(context).byId(widget.issueId);
    if (drag == null || issue == null) return;
    final library = AppScope.read(context);
    final range = library.movableRange(issue);
    if (range == null) return;
    final order = _order(issue);
    for (var p = range.$1; p <= range.$2; p++) {
      final page = issue.pages[order[p]];
      if (page.id == drag.id) continue;
      final box = _keys[page.id]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (rect.contains(drag.pointer)) {
        if (drag.to != p) {
          drag.to = p;
          drag.moved = true;
          AppHaptics.selection();
        }
        return;
      }
    }
  }

  void _updateAutoScroll(Offset pointer) {
    final box = _list.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final bottom = top + box.size.height - MediaQuery.paddingOf(context).bottom;
    _autoDirection = pointer.dy < top + _edge
        ? -1
        : pointer.dy > bottom - _edge
        ? 1
        : 0;
    if (_autoDirection == 0) {
      _autoScroll.stop();
    } else if (!_autoScroll.isActive) {
      _autoScroll.start();
    }
  }

  void _autoScrollTick(Duration _) {
    if (_drag == null || !_scroll.hasClients) return;
    final position = _scroll.position;
    final next = (position.pixels + _autoDirection * _autoStep).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (next == position.pixels) return;
    _scroll.jumpTo(next);
    _retarget();
    setState(() {});
  }

  void _dragEnd() {
    final drag = _drag;
    if (drag == null) return;
    _autoScroll.stop();
    final issue = AppScope.read(context).byId(widget.issueId);
    setState(() => _drag = null);
    if (issue == null) return;
    if (!drag.moved) {
      _pageMenu(issue, drag.from);
    } else if (drag.to != drag.from) {
      _flipFor(
        () => AppScope.read(context).movePage(issue.id, drag.from, drag.to),
      );
    }
  }

  /// Albüm seçenekleri: yedekle (karar 40).
  Future<void> _albumMenu(BuildContext anchor, Issue issue) async {
    final l10n = AppLocalizations.of(context);
    final box = anchor.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final backup = await AppSheet.show<bool>(
      context,
      title: issue.title,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton.secondary(
            label: l10n.albumBackup,
            icon: AppIcons.share,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.albumBackupHint,
            style: context.text.caption.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        ],
      ),
    );
    if (backup == true && mounted) {
      await backupAlbum(context, issue, origin: origin);
    }
  }

  void _moveBy(Issue issue, int index, int delta) {
    _flipFor(
      () => AppScope.read(context).movePage(issue.id, index, index + delta),
    );
  }

  Future<void> _pageMenu(Issue issue, int index, {bool fixed = false}) async {
    final l10n = AppLocalizations.of(context);
    final action = await AppSheet.show<_PageAction>(
      context,
      title: _pageLabel(context, issue, index),
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton.secondary(
            label: l10n.pageShareImage,
            icon: AppIcons.share,
            onPressed: () => Navigator.of(context).pop(_PageAction.share),
          ),
          if (!fixed) ...[
            const SizedBox(height: AppSpacing.sm),
            AppButton.secondary(
              label: l10n.albumPageDuplicate,
              icon: AppIcons.copy,
              onPressed: () => Navigator.of(context).pop(_PageAction.duplicate),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton.destructive(
              label: l10n.albumPageDelete,
              icon: AppIcons.trash,
              onPressed: () => Navigator.of(context).pop(_PageAction.delete),
            ),
          ],
        ],
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case _PageAction.share:
        await _sharePage(issue, index);
      case _PageAction.duplicate:
        _duplicate(issue, index);
      case _PageAction.delete:
        _delete(issue, index);
    }
  }

  /// Tek sayfa, 4:5 gönderide çerçeveli PNG olarak (karar 41).
  Future<void> _sharePage(Issue issue, int index) async {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final list = layoutIssuePage(issue, index, library.catalog);
    if (list == null) return;
    AppHaptics.light();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.socialPreparing)));
    final name = '${issue.title} ${_pageLabel(context, issue, index)}';
    try {
      final files = await SocialPng.write([
        await SocialPng.framedPage(library, issue, list),
      ], name);
      messenger.hideCurrentSnackBar();
      await SharePlus.instance.share(
        ShareParams(files: [XFile(files.single.path, mimeType: 'image/png')]),
      );
    } catch (e) {
      debugPrint('Sayfa görseli hazırlanamadı: $e');
      AppHaptics.error();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.socialFailed)));
    }
  }

  void _duplicate(Issue issue, int index) {
    AppHaptics.light();
    _flipFor(() => AppScope.read(context).duplicatePage(issue.id, index));
  }

  void _delete(Issue issue, int index) {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    IssuePage? removed;
    _flipFor(() => removed = library.removePage(issue.id, index));
    final page = removed;
    if (page == null) return;
    AppHaptics.medium();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.albumPageDeleted),
          action: SnackBarAction(
            label: l10n.albumUndo,
            onPressed: () {
              if (!mounted) return;
              _flipFor(() => library.restorePage(issue.id, index, page));
            },
          ),
        ),
      );
  }

  Future<void> _addPage(Issue issue) async {
    final library = AppScope.read(context);
    final l10n = AppLocalizations.of(context);
    final templateId = await AppSheet.show<String>(
      context,
      title: l10n.albumAddPage,
      builder: (context) => _AddPageSheet(issue: issue),
    );
    if (!mounted || templateId == null) return;
    AppHaptics.success();
    var index = 0;
    _flipFor(() => index = library.addPage(issue.id, templateId));
    final id = library.byId(issue.id)?.pages[index].id;
    // Yeni sayfa görünsün.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _keys[id]?.currentContext;
      if (target != null && target.mounted) {
        Scrollable.ensureVisible(
          target,
          alignment: 0.5,
          duration: AppMotion.of(context).reduceMotion
              ? Duration.zero
              : AppMotion.of(context).standard,
          curve: AppMotion.move,
        );
      }
    });
  }
}

enum _PageAction { share, duplicate, delete }

String _pageLabel(BuildContext context, Issue issue, int index) {
  final l10n = AppLocalizations.of(context);
  final template = AppScope.read(context)
      .catalog[issue.pages[index].templateId];
  return switch (template?.kind) {
    TemplateKind.cover => l10n.albumCoverLabel,
    TemplateKind.back => l10n.albumBackLabel,
    _ => l10n.albumPageLabel(index + 1),
  };
}

/// Arka kapaktan önceki boş kutu: temanın sayfalarından birini ekler.
class _AddPageTile extends StatelessWidget {
  const _AddPageTile({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return AppPressable(
      onPressed: onPressed,
      semanticLabel: l10n.albumAddPage,
      minWidth: 0,
      builder: (context, pressed) => AspectRatio(
        aspectRatio: CanvasFormat.a5.width / CanvasFormat.a5.height,
        child: CustomPaint(
          painter: _DashedBorder(color: pressed ? c.accent : c.borderControl),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.plus, color: c.accent, size: AppIconSize.s24),
                const SizedBox(height: AppSpacing.xxs),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: Text(
                    l10n.albumAddPage,
                    textAlign: TextAlign.center,
                    style: context.text.caption.copyWith(color: c.accent),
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

class _DashedBorder extends CustomPainter {
  const _DashedBorder({required this.color});

  final Color color;

  static const double _dash = AppSpacing.xs;
  static const double _stroke = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    final rect = (Offset.zero & size).deflate(_stroke / 2);
    final path = Path()..addRect(rect);
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += _dash * 2) {
        canvas.drawPath(metric.extractPath(d, d + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color;
}

/// Şablon seçici: albümün temasındaki iç sayfalar, gerçek önizlemeyle. Dokununca
/// seçilen şablon döner.
class _AddPageSheet extends StatefulWidget {
  const _AddPageSheet({required this.issue});

  final Issue issue;

  @override
  State<_AddPageSheet> createState() => _AddPageSheetState();
}

class _AddPageSheetState extends State<_AddPageSheet> {
  /// Her şablon için tek sayfalık önizleme albümü (kimliği sabit: yeniden çizilmez).
  late final List<(String, Issue)> _previews;

  static const int _columns = 3;

  @override
  void initState() {
    super.initState();
    final catalog = AppScope.read(context).catalog;
    final theme = catalog.theme(widget.issue.themeId);
    final ids = [
      for (final id in theme?.pages ?? const <String>[])
        if (catalog[id]?.kind == TemplateKind.inner) id,
    ];
    _previews = [
      for (final id in ids)
        (
          id,
          widget.issue.copyWith(
            pages: [IssuePage(id: 'preview', templateId: id)],
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final language = Localizations.localeOf(context).languageCode;
    final catalog = AppScope.read(context).catalog;
    final rows = <Widget>[];
    for (var i = 0; i < _previews.length; i += _columns) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = i; j < i + _columns; j++) ...[
                if (j > i) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: j < _previews.length
                      ? _option(context, catalog, language, _previews[j])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.albumAddPageHint,
          style: context.text.bodySmall.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        ...rows,
      ],
    );
  }

  Widget _option(
    BuildContext context,
    TemplateCatalog catalog,
    String language,
    (String, Issue) preview,
  ) {
    final (id, issue) = preview;
    final name = catalog[id]?.name.resolve(language) ?? id;
    final c = context.colors;
    return AppPressable(
      onPressed: () => Navigator.of(context).pop(id),
      semanticLabel: name,
      minWidth: 0,
      builder: (context, pressed) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.all(color: pressed ? c.borderControl : c.border),
            ),
            child: ExcludeSemantics(
              child: IssuePageView(
                issue: issue,
                pageIndex: 0,
                semanticLabel: name,
                deferUntilSettled: true,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          ExcludeSemantics(
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.caption.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _PageThumb extends StatefulWidget {
  const _PageThumb({
    super.key,
    required this.issue,
    required this.index,
    required this.position,
    required this.alignEnd,
    required this.placeholder,
    required this.appear,
    required this.flip,
    this.onDragStart,
    this.onDragUpdate,
    this.onDragEnd,
    this.onMove,
    this.onDuplicate,
    this.onDelete,
    this.onMenu,
    this.onShare,
  });

  final Issue issue;

  /// Albümdeki gerçek sırası (çizim bunu kullanır).
  final int index;

  /// Ekranda göründüğü sıra (sürüklerken etiket bunu gösterir).
  final int position;

  /// Sol sayfa: etiket sağa yaslı.
  final bool alignEnd;

  /// Sürüklenen sayfanın boş kalan yeri.
  final bool placeholder;

  /// Sonradan eklenen sayfa belirerek gelir.
  final bool appear;

  /// Yer değişikliği animasyonu açık mı.
  final bool flip;

  final void Function(Rect pageRect, Offset pointer)? onDragStart;
  final ValueChanged<Offset>? onDragUpdate;
  final VoidCallback? onDragEnd;
  final ValueChanged<int>? onMove;
  final VoidCallback? onDuplicate;
  final VoidCallback? onDelete;

  /// Taşınamayan sayfada basılı tutunca açılan menü.
  final VoidCallback? onMenu;

  /// Sayfayı görsel olarak paylaşır (karar 41).
  final VoidCallback? onShare;

  @override
  State<_PageThumb> createState() => _PageThumbState();
}

class _PageThumbState extends State<_PageThumb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shift = AnimationController(vsync: this);
  final GlobalKey _page = GlobalKey();

  /// İlk kurulumda karar verilir; sonraki yeniden çizimler belirmeyi kesmez.
  late final bool _appear = widget.appear;

  @override
  void dispose() {
    _shift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final motion = AppMotion.of(context);
    final issue = widget.issue;
    final index = widget.index;
    final template = AppScope.read(context)
        .catalog[issue.pages[index].templateId];
    final label = switch (template?.kind) {
      TemplateKind.cover => l10n.albumCoverLabel,
      TemplateKind.back => l10n.albumBackLabel,
      _ => l10n.albumPageLabel(widget.position + 1),
    };
    final movable = widget.onDragStart != null;
    final view = IssuePageView(
      issue: issue,
      pageIndex: index,
      semanticLabel: label,
    );

    Widget thumb = AppPressable(
      onPressed: () => PageEditorScreen.open(context, issue.id, index),
      semanticLabel: label,
      semanticHint: movable ? l10n.albumPageHint : null,
      minWidth: 0,
      scaleOnPress: false,
      focusShape: const RoundedRectangleBorder(),
      builder: (context, pressed) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Opacity(
            opacity: widget.placeholder ? 0 : 1,
            child: DecoratedBox(
              key: _page,
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.all(color: pressed ? c.borderControl : c.border),
              ),
              child: ExcludeSemantics(
                child:
                    index ==
                        coverPageIndex(issue, AppScope.read(context).catalog)
                    ? AlbumCoverHero(issueId: issue.id, child: view)
                    : view,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          ExcludeSemantics(
            child: Text(
              label,
              textAlign: widget.alignEnd ? TextAlign.end : TextAlign.start,
              style: context.text.caption.copyWith(color: c.textSecondary),
            ),
          ),
        ],
      ),
    );

    if (movable) {
      thumb = Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(label: l10n.albumMoveEarlier): () =>
              widget.onMove?.call(-1),
          CustomSemanticsAction(label: l10n.albumMoveLater): () =>
              widget.onMove?.call(1),
          CustomSemanticsAction(label: l10n.albumPageDuplicate): () =>
              widget.onDuplicate?.call(),
          CustomSemanticsAction(label: l10n.albumPageDelete): () =>
              widget.onDelete?.call(),
          CustomSemanticsAction(label: l10n.pageShareImage): () =>
              widget.onShare?.call(),
        },
        child: GestureDetector(
          onLongPressStart: (d) {
            final box = _page.currentContext?.findRenderObject() as RenderBox?;
            if (box == null) return;
            widget.onDragStart?.call(
              box.localToGlobal(Offset.zero) & box.size,
              d.globalPosition,
            );
          },
          onLongPressMoveUpdate: (d) =>
              widget.onDragUpdate?.call(d.globalPosition),
          onLongPressEnd: (_) => widget.onDragEnd?.call(),
          onLongPressCancel: () => widget.onDragEnd?.call(),
          child: thumb,
        ),
      );
    }

    if (!movable && widget.onMenu != null) {
      thumb = Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(label: l10n.pageShareImage): () =>
              widget.onShare?.call(),
        },
        child: GestureDetector(
          onLongPress: () {
            AppHaptics.medium();
            widget.onMenu?.call();
          },
          child: thumb,
        ),
      );
    }

    thumb = _Flip(
      controller: _shift,
      duration: motion.reduceMotion || !widget.flip
          ? Duration.zero
          : motion.standard,
      child: thumb,
    );
    if (!_appear || motion.reduceMotion) return thumb;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: motion.emphasis,
      curve: AppMotion.enter,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(
          scale: _appearFrom + (1 - _appearFrom) * t,
          child: child,
        ),
      ),
      child: thumb,
    );
  }

  static const double _appearFrom = 0.94;
}

/// Yeri değişen sayfayı eski yerinden yenisine kaydırır (FLIP). Konum, kaydırılabilir
/// içeriğe göre ölçülür: liste kaydırılınca animasyon olmaz. Yeni konum çizim anında
/// bulunur ve o kare eski yerinde çizilir; böylece tek karelik sıçrama olmaz.
class _Flip extends SingleChildRenderObjectWidget {
  const _Flip({
    required this.controller,
    required this.duration,
    required super.child,
  });

  final AnimationController controller;
  final Duration duration;

  @override
  _RenderFlip createRenderObject(BuildContext context) =>
      _RenderFlip(controller, duration);

  @override
  void updateRenderObject(BuildContext context, _RenderFlip renderObject) {
    renderObject.duration = duration;
  }
}

class _RenderFlip extends RenderProxyBox {
  _RenderFlip(this._controller, this.duration);

  final AnimationController _controller;
  Duration duration;
  Offset? _last;
  Offset _from = Offset.zero;
  bool _pending = false;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _controller.addListener(_tick);
  }

  @override
  void detach() {
    _controller.removeListener(_tick);
    super.detach();
  }

  void _tick() {
    _pending = false;
    markNeedsPaint();
  }

  Offset get _shift => _pending
      ? _from
      : _from * (1 - AppMotion.move.transform(_controller.value));

  @override
  void paint(PaintingContext context, Offset offset) {
    final viewport = RenderAbstractViewport.maybeOf(this);
    if (viewport != null) {
      final now = Offset(
        localToGlobal(Offset.zero, ancestor: viewport).dx,
        viewport.getOffsetToReveal(this, 0).offset,
      );
      final last = _last;
      if (last != null && now != last && duration > Duration.zero) {
        _from = last - now + _shift;
        _pending = true;
        _controller.duration = duration;
        SchedulerBinding.instance.addPostFrameCallback((_) {
          if (attached) _controller.forward(from: 0);
        });
      }
      _last = now;
    }
    super.paint(context, offset + _shift);
  }
}

/// Okuma PDF'ini hazırlayıp iOS/Android paylaşım sayfasını açar. Hazırlanırken buton
/// yerinde yükleniyor göstergesi durur; ikinci dokunuş yok sayılır.
class _ShareButton extends StatefulWidget {
  const _ShareButton({required this.issue});

  final Issue issue;

  @override
  State<_ShareButton> createState() => _ShareButtonState();
}

class _ShareButtonState extends State<_ShareButton> {
  bool _busy = false;

  Future<void> _share() async {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    // iPad'de paylaşım penceresi butona bağlanır.
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    final issue = widget.issue;
    AppHaptics.light();
    final socials = SocialPages.templatesFor(issue, library.catalog);
    final choice = await ShareSheet.show(
      context,
      issue,
      hasStory: socials.any((t) => t.format == CanvasFormat.story),
      hasPost: socials.any((t) => t.format == CanvasFormat.post),
    );
    if (choice == null || !mounted) return;
    final kind = switch (choice) {
      ShareChoice.story => null,
      ShareChoice.post => null,
      ShareChoice.carousel => null,
      ShareChoice.pdfReading => PdfKind.reading,
      ShareChoice.pdfBooklet => PdfKind.booklet,
    };
    if (choice case ShareChoice.story || ShareChoice.post) {
      return SocialScreen.open(
        context,
        issue.id,
        choice == ShareChoice.story ? CanvasFormat.story : CanvasFormat.post,
      );
    }
    setState(() => _busy = true);
    if (kind == null) return _carousel(issue, origin);
    try {
      final number = issue.number.toString().padLeft(2, '0');
      final file = await exportIssuePdf(
        library: library,
        issue: issue,
        kind: kind,
        creator: l10n.appTitle,
        fileName: switch (kind) {
          PdfKind.reading => l10n.albumPdfFileName(issue.title, number),
          PdfKind.booklet => l10n.albumBookletFileName(issue.title, number),
        },
      );
      if (!mounted) return;
      setState(() => _busy = false);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/pdf')],
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      AppHaptics.error();
      messenger.showSnackBar(SnackBar(content: Text(l10n.albumPdfFailed)));
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  /// Kaydırmalı gönderi: açık dergi ve sayfalar, PNG olarak (karar 41).
  Future<void> _carousel(Issue issue, Rect? origin) async {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final files = await SocialPng.write(
        await SocialPng.carousel(library, issue),
        '${issue.title} ${l10n.shareCarouselTitle}',
      );
      if (!mounted) return;
      setState(() => _busy = false);
      await SharePlus.instance.share(
        ShareParams(
          files: [for (final f in files) XFile(f.path, mimeType: 'image/png')],
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      debugPrint('Kaydırmalı gönderi hazırlanamadı: $e');
      AppHaptics.error();
      messenger.showSnackBar(SnackBar(content: Text(l10n.socialFailed)));
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_busy) {
      return SizedBox.square(
        dimension: AppSpacing.touchTarget,
        child: Center(
          child: Semantics(
            label: l10n.socialPreparing,
            liveRegion: true,
            child: SizedBox.square(
              dimension: AppIconSize.s20,
              child: CircularProgressIndicator.adaptive(
                valueColor: AlwaysStoppedAnimation(
                  context.colors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return AppIconButton.plain(
      icon: AppIcons.share,
      semanticLabel: l10n.shareTitle,
      onPressed: widget.issue.pages.isEmpty ? null : _share,
    );
  }
}
