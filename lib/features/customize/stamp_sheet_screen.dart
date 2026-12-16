import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_scope.dart';
import '../../core/design_system/components/motion/app_switcher.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/components/feedback/app_sheet.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/photos/focus_finder.dart';
import '../../l10n/app_localizations.dart';
import '../album/issue_pdf_export.dart';
import '../album/photo_crop_screen.dart';
import '../../core/design_system/components/inputs/app_text_field.dart';
import '../../core/data/issue_library.dart';
import '../../core/domain/geometry.dart';
import '../../core/page_engine/draw_list.dart';
import '../../core/page_engine/issue_layout.dart';
import '../../core/page_engine/page_painter.dart';
import '../../core/page_engine/stamp_geometry.dart';
import '../../core/domain/template/template.dart';
import 'stamp_styles_screen.dart';
import '../shared/issue_page_view.dart';

/// Bir pul tabakası (karar 33): A4 sayfaları, pul ekleme, PDF ve silme. Pula dokunmak
/// sayfa düzenleyicisini açar (kadraj, başlık, pul tipi albümdekiyle aynı).
class StampSheetScreen extends StatefulWidget {
  const StampSheetScreen({
    super.key,
    required this.issueId,
    this.pickOnOpen = false,
  });

  final String issueId;

  /// Yeni tabaka: açılınca fotoğraf seçici gelir.
  final bool pickOnOpen;

  static Future<void> open(
    BuildContext context,
    String issueId, {
    bool pickOnOpen = false,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          StampSheetScreen(issueId: issueId, pickOnOpen: pickOnOpen),
    ),
  );

  /// "12 pul · 1 sayfa".
  static String meta(AppLocalizations l10n, Issue sheet) => l10n.sheetMeta(
    sheet.pages.fold(0, (n, p) => n + p.photos.length),
    sheet.pages.length,
  );

  @override
  State<StampSheetScreen> createState() => _StampSheetScreenState();
}

class _StampSheetScreenState extends State<StampSheetScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.pickOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _addStamps());
    }
  }

  Future<void> _addStamps() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final library = AppScope.read(context);
    final files = await _picker.pickMultiImage();
    if (files.isEmpty || !mounted) return;
    setState(() => _busy = true);
    try {
      final store = library.store;
      final assets = <PhotoAsset>[];
      final fills = <PhotoFill>[];
      for (final f in files) {
        final asset = await store.importPhoto(widget.issueId, f.path);
        // İlk kırpma yüzlere göre (karar 31).
        final crop = await FocusFinder.cropFor(
          store.photoFile(widget.issueId, asset).path,
        );
        assets.add(asset);
        fills.add(PhotoFill(photoId: asset.id, crop: crop));
      }
      final sheet = library.byId(widget.issueId);
      if (sheet == null) return;
      library
        ..update(
          sheet.copyWith(
            photos: {...sheet.photos, for (final a in assets) a.id: a},
          ),
        )
        ..fillSheet(widget.issueId, fills);
      AppHaptics.success();
    } catch (e) {
      debugPrint('Pul fotoğrafları içe aktarılamadı: $e');
      AppHaptics.error();
      messenger.showSnackBar(SnackBar(content: Text(l10n.editorPhotoFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share(Issue sheet) async {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    AppHaptics.light();
    setState(() => _busy = true);
    try {
      final file = await exportIssuePdf(
        library: library,
        issue: sheet,
        kind: PdfKind.reading,
        creator: l10n.appTitle,
        fileName: l10n.sheetPdfFileName(sheet.title),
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

  Future<void> _delete(Issue sheet) async {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final navigator = Navigator.of(context);
    final confirmed = await AppSheet.show<bool>(
      context,
      title: l10n.sheetDeleteTitle,
      builder: (sheetContext) => Text(
        l10n.sheetDeleteBody(sheet.title),
        style: sheetContext.text.body.copyWith(
          color: sheetContext.colors.textSecondary,
        ),
      ),
      footer: Builder(
        builder: (sheetContext) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton.destructive(
              label: l10n.sheetDeleteTitle,
              icon: AppIcons.trash,
              fullWidth: true,
              onPressed: () => Navigator.of(sheetContext).pop(true),
            ),
            AppButton.tertiary(
              label: l10n.commonCancel,
              fullWidth: true,
              onPressed: () => Navigator.of(sheetContext).pop(false),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    navigator.pop();
    await library.delete(sheet.id);
    AppHaptics.success();
  }

  void _setPage(int index, IssuePage Function(IssuePage) change) {
    final library = AppScope.read(context);
    final sheet = library.byId(widget.issueId);
    if (sheet == null || index >= sheet.pages.length) return;
    final pages = [...sheet.pages];
    pages[index] = change(pages[index]);
    library.update(sheet.copyWith(pages: pages));
  }

  /// Dolu pul: düzenleme paneli; boş pul: fotoğraf ekleme.
  Future<void> _onStamp(Issue sheet, int index, StampElement e, int n) async {
    if (_busy) return;
    final fill = sheet.pages[index].photos[e.id];
    if (fill == null) return _addStamps();
    AppHaptics.medium();
    final l10n = AppLocalizations.of(context);
    final result = await AppSheet.show<_StampEdit>(
      context,
      title: l10n.stampStyleOne(n),
      builder: (_) => _StampPanel(sheet: sheet, index: index, stamp: e),
    );
    if (result == null || !mounted) return;
    _setPage(
      index,
      (p) => p.copyWith(
        texts: {...p.texts, e.captionKey: result.caption},
        stampStyles: {...p.stampStyles, e.id: result.style.name},
      ),
    );
    final library = AppScope.read(context);
    switch (result.action) {
      case _StampAction.save:
        AppHaptics.success();
      case _StampAction.remove:
        library.removeSheetStamp(sheet.id, index, e.id);
        AppHaptics.success();
      case _StampAction.replace:
        await _replace(index, e.id);
      case _StampAction.crop:
        final asset = sheet.photos[fill.photoId];
        if (asset == null) return;
        final crop = await PhotoCropScreen.show(
          context,
          issueId: sheet.id,
          photo: asset,
          crop: fill.crop,
          slot: e.box.rect,
          oval: false,
        );
        switch (crop) {
          case CropChanged(:final crop):
            _setPage(
              index,
              (p) => p.copyWith(
                photos: {
                  ...p.photos,
                  e.id: PhotoFill(photoId: fill.photoId, crop: crop),
                },
              ),
            );
          case ReplacePhoto():
            await _replace(index, e.id);
          case RemovePhoto() || null:
            break;
        }
    }
  }

  Future<void> _replace(int index, String slot) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final library = AppScope.read(context);
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final store = library.store;
      final asset = await store.importPhoto(widget.issueId, file.path);
      final crop = await FocusFinder.cropFor(
        store.photoFile(widget.issueId, asset).path,
      );
      final sheet = library.byId(widget.issueId);
      if (sheet == null) return;
      final pages = [...sheet.pages];
      pages[index] = pages[index].copyWith(
        photos: {
          ...pages[index].photos,
          slot: PhotoFill(photoId: asset.id, crop: crop),
        },
      );
      library.update(
        sheet.copyWith(
          photos: {...sheet.photos, asset.id: asset},
          pages: pages,
        ),
      );
      AppHaptics.success();
    } catch (e) {
      debugPrint('Pul fotoğrafı değiştirilemedi: $e');
      AppHaptics.error();
      messenger.showSnackBar(SnackBar(content: Text(l10n.editorPhotoFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final sheet = AppScope.of(context).byId(widget.issueId);
    if (sheet == null) return const Scaffold(body: SizedBox.shrink());
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Row(
                children: [
                  AppIconButton.plain(
                    icon: AppIcons.back,
                    semanticLabel: l10n.commonBack,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const Spacer(),
                  AppIconButton.plain(
                    icon: AppIcons.trash,
                    semanticLabel: l10n.sheetDeleteTitle,
                    onPressed: _busy ? null : () => _delete(sheet),
                  ),
                  AppIconButton.plain(
                    icon: AppIcons.share,
                    semanticLabel: l10n.albumSharePdf,
                    onPressed: _busy ? null : () => _share(sheet),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                ),
                children: [
                  Semantics(
                    header: true,
                    child: Text(sheet.title, style: context.text.h1),
                  ),
                  Text(
                    StampSheetScreen.meta(l10n, sheet),
                    style: context.text.body.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${l10n.sheetEditHint} ${l10n.sheetPrintHint}',
                    style: context.text.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  for (final (i, _) in sheet.pages.indexed) ...[
                    _SheetPage(
                      sheet: sheet,
                      index: i,
                      onStamp: (slot, n) => _onStamp(sheet, i, slot, n),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.sm,
                AppSpacing.screenPadding,
                AppSpacing.md,
              ),
              child: AppButton.primary(
                label: l10n.sheetAddStamps,
                icon: AppIcons.plus,
                isLoading: _busy,
                onPressed: _busy ? null : _addStamps,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A4 sayfası ve üstünde her pul için dokunma/basılı tutma alanı.
class _SheetPage extends StatelessWidget {
  const _SheetPage({
    required this.sheet,
    required this.index,
    required this.onStamp,
  });

  final Issue sheet;
  final int index;
  final void Function(StampElement e, int number) onStamp;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final page = sheet.pages[index];
    final template = AppScope.read(context).catalog[page.templateId];
    if (template == null) return const SizedBox.shrink();
    final format = template.format;
    final stamps = template.elements.whereType<StampElement>().toList();
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(border: Border.all(color: c.border)),
      child: AspectRatio(
        aspectRatio: format.width / format.height,
        child: LayoutBuilder(
          builder: (context, box) {
            final k = box.maxWidth / format.width;
            return Stack(
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: AppSwitcher(
                      scale: false,
                      child: KeyedSubtree(
                        key: ValueKey(_styleKey(sheet.pages[index])),
                        child: IssuePageView(
                          issue: sheet,
                          pageIndex: index,
                          semanticLabel: l10n.albumPageLabel(index + 1),
                          showEditorHints: true,
                        ),
                      ),
                    ),
                  ),
                ),
                for (final (i, e) in stamps.indexed)
                  Positioned(
                    left: e.box.rect.left * k,
                    top: e.box.rect.top * k,
                    width: e.box.rect.width * k,
                    height: e.box.rect.height * k,
                    child: Semantics(
                      button: true,
                      label: page.photos.containsKey(e.id)
                          ? l10n.sheetStampEdit(i + 1)
                          : l10n.sheetStampEmpty(i + 1),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onStamp(e, i + 1),
                        onLongPress: () => onStamp(e, i + 1),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

enum _StampAction { save, crop, replace, remove }

typedef _StampEdit = ({_StampAction action, String caption, StampStyle style});

/// Tek pulun ayarları: kadraj, fotoğraf, başlık, tip ve kaldırma. Tip şeridi pulu
/// kullanıcının kendi fotoğrafı ve başlığıyla her tipte gösterir.
class _StampPanel extends StatefulWidget {
  const _StampPanel({
    required this.sheet,
    required this.index,
    required this.stamp,
  });

  final Issue sheet;
  final int index;
  final StampElement stamp;

  @override
  State<_StampPanel> createState() => _StampPanelState();
}

class _StampPanelState extends State<_StampPanel> {
  IssuePage get _page => widget.sheet.pages[widget.index];

  late final TextEditingController _caption = TextEditingController(
    text: _page.texts[widget.stamp.captionKey] ?? '',
  )..addListener(_rebuild);
  late StampStyle _style = widget.stamp.styleIn(_page.stampStyles);
  Map<String, ui.Image> _images = const {};
  Map<StampStyle, DrawList?> _lists = const {};

  @override
  void initState() {
    super.initState();
    _rebuild();
    _loadPhoto();
  }

  void _rebuild() {
    final catalog = AppScope.read(context).catalog;
    final e = widget.stamp;
    final fill = _page.photos[e.id];
    final pages = [...widget.sheet.pages];
    final lists = <StampStyle, DrawList?>{};
    for (final style in StampStyle.values) {
      // Yalnızca bu pul dolu: komşular önizlemeye taşmaz.
      pages[widget.index] = _page.copyWith(
        photos: {e.id: ?fill},
        stampStyles: {..._page.stampStyles, e.id: style.name},
        texts: {..._page.texts, e.captionKey: _caption.text.trim()},
      );
      lists[style] = layoutIssuePage(
        widget.sheet.copyWith(pages: pages),
        widget.index,
        catalog,
      );
    }
    setState(() => _lists = lists);
  }

  void _loadPhoto() {
    final library = AppScope.read(context);
    final fill = _page.photos[widget.stamp.id];
    final asset = fill == null ? null : widget.sheet.photos[fill.photoId];
    if (asset == null) return;
    final key = IssueLibrary.photoKey(widget.sheet.id, asset.id);
    final cached = library.photos.peek(key);
    if (cached != null) {
      _images = {asset.id: cached};
      return;
    }
    library.photos
        .load(key, library.store.photoFile(widget.sheet.id, asset))
        .then((image) {
          if (mounted) setState(() => _images = {asset.id: image});
        })
        .catchError((Object e) {
          debugPrint('Pul önizlemesi çözülemedi: $e');
        });
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _done(_StampAction action) => Navigator.of(context).pop<_StampEdit>((
    action: action,
    caption: _caption.text.trim(),
    style: _style,
  ));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: AppButton.secondary(
                label: l10n.sheetCrop,
                icon: AppIcons.edit,
                onPressed: () => _done(_StampAction.crop),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppButton.secondary(
                label: l10n.cropReplace,
                icon: AppIcons.image,
                onPressed: () => _done(_StampAction.replace),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: l10n.editorStampCaption,
          controller: _caption,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
          child: Text(
            l10n.stampStyleTitle,
            style: context.text.bodySmall.copyWith(color: c.textSecondary),
          ),
        ),
        StampStyleStrip(
          selected: _style,
          onChanged: (s) => setState(() => _style = s),
          painter: (s) => _OwnStampPainter(
            list: _lists[s],
            box: widget.stamp.box.rect,
            images: _images,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton.primary(
          label: l10n.commonSave,
          onPressed: () => _done(_StampAction.save),
        ),
        AppButton.tertiary(
          label: l10n.sheetRemoveStamp,
          icon: AppIcons.trash,
          onPressed: () => _done(_StampAction.remove),
        ),
      ],
    );
  }
}

/// Kullanıcının pulunu sayfa motorunun çizim listesinden, pul kutusuna yakınlaşarak çizer.
class _OwnStampPainter extends CustomPainter {
  _OwnStampPainter({
    required this.list,
    required this.box,
    required this.images,
  });

  final DrawList? list;
  final Rect2 box;
  final Map<String, ui.Image> images;

  /// Kesim çizgisi de görünsün diye pulun çevresinde bırakılan pay (mm).
  static const double _pad = StampGeometry.cutGap * 2;

  @override
  void paint(Canvas canvas, Size size) {
    final list = this.list;
    if (list == null) return;
    final k = math.min(
      size.width / (box.width + 2 * _pad),
      size.height / (box.height + 2 * _pad),
    );
    canvas
      ..save()
      ..translate(
        size.width / 2 - (box.left + box.width / 2) * k,
        size.height / 2 - (box.top + box.height / 2) * k,
      );
    PagePainter(
      drawList: list,
      images: images,
      showEditorHints: false,
    ).paint(canvas, Size(list.format.width * k, list.format.height * k));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OwnStampPainter old) =>
      !identical(old.list, list) || !identical(old.images, images);
}

/// Sayfanın pul ve şerit stilleri; değişince sayfa çapraz geçişle yenilenir (karar 36).
int _styleKey(IssuePage page) => Object.hash(
  Object.hashAllUnordered([
    for (final e in page.stampStyles.entries) Object.hash(e.key, e.value),
  ]),
  Object.hashAllUnordered([
    for (final e in page.boothStyles.entries) Object.hash(e.key, e.value),
  ]),
);
