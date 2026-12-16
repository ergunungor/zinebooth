import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_scope.dart';
import '../../core/design_system/components/motion/app_switcher.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/components/feedback/app_sheet.dart';
import '../../core/design_system/components/inputs/app_text_field.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_radius.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/geometry.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/domain/template/template.dart';
import '../../core/page_engine/draw_list.dart';
import '../../core/page_engine/issue_layout.dart';
import '../../core/photos/focus_finder.dart';
import '../../l10n/app_localizations.dart';
import '../album/issue_pdf_export.dart';
import '../album/photo_crop_screen.dart';
import '../shared/issue_page_view.dart';
import 'booth_styles_screen.dart';

/// Bir photobooth şerit tabakası (karar 34): A4 sayfaları, şerit ekleme, PDF ve silme.
/// Şeride dokunmak şerit panelini açar (kareler, başlık, stil, kaldırma).
class BoothSheetScreen extends StatefulWidget {
  const BoothSheetScreen({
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
          BoothSheetScreen(issueId: issueId, pickOnOpen: pickOnOpen),
    ),
  );

  /// "3 şerit · 1 sayfa": en az bir karesi dolu şeritler sayılır.
  static String meta(AppLocalizations l10n, Issue sheet) => l10n.boothSheetMeta(
    sheet.pages.fold(
      0,
      (n, p) => n + p.photos.keys.map((k) => k.split('.').first).toSet().length,
    ),
    sheet.pages.length,
  );

  @override
  State<BoothSheetScreen> createState() => _BoothSheetScreenState();
}

class _BoothSheetScreenState extends State<BoothSheetScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.pickOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _addStrips());
    }
  }

  /// Fotoğrafları içe aktarır; [fills] eklenecek yere (yeni şeritler ya da tek kare)
  /// yerleştirir.
  Future<void> _import(
    List<XFile> files,
    void Function(Issue sheet, List<PhotoFill> fills) place,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final library = AppScope.read(context);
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
      final withPhotos = sheet.copyWith(
        photos: {...sheet.photos, for (final a in assets) a.id: a},
      );
      library.update(withPhotos);
      place(withPhotos, fills);
      AppHaptics.success();
    } catch (e) {
      debugPrint('Şerit fotoğrafları içe aktarılamadı: $e');
      AppHaptics.error();
      messenger.showSnackBar(SnackBar(content: Text(l10n.editorPhotoFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addStrips() async {
    if (_busy) return;
    final library = AppScope.read(context);
    final files = await _picker.pickMultiImage();
    if (files.isEmpty || !mounted) return;
    await _import(
      files,
      (sheet, fills) => library.fillBoothSheet(sheet.id, fills),
    );
  }

  /// Tek kareye galeriden fotoğraf.
  Future<void> _pickFrame(int index, String key) async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    await _import([file], (sheet, fills) {
      _setPage(
        index,
        (p) => p.copyWith(photos: {...p.photos, key: fills.first}),
      );
    });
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
        fileName: l10n.boothPdfFileName(sheet.title),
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

  /// Dolu şerit: şerit paneli; boş şerit: fotoğraf ekleme.
  Future<void> _onStrip(Issue sheet, int index, BoothElement e, int n) async {
    if (_busy) return;
    final page = sheet.pages[index];
    if (!e.frameKeys.any(page.photos.containsKey)) return _addStrips();
    AppHaptics.medium();
    final l10n = AppLocalizations.of(context);
    final result = await AppSheet.show<_StripEdit>(
      context,
      title: l10n.boothStripOne(n),
      builder: (_) => _StripPanel(sheet: sheet, index: index, strip: e),
    );
    if (result == null || !mounted) return;
    _setPage(
      index,
      (p) => p.copyWith(
        texts: {...p.texts, e.captionKey: result.caption},
        boothStyles: {...p.boothStyles, e.id: result.style.name},
      ),
    );
    final library = AppScope.read(context);
    final frame = result.frame;
    if (result.remove) {
      library.removeBoothStrip(sheet.id, index, e.id);
      AppHaptics.success();
    } else if (frame == null) {
      AppHaptics.success();
    } else {
      await _editFrame(index, e.frameKey(frame), e.frameSideMm);
    }
  }

  /// Dolu kare: kadraj (değiştir, kaldır); boş kare: galeriden fotoğraf.
  Future<void> _editFrame(int index, String key, double side) async {
    final sheet = AppScope.read(context).byId(widget.issueId);
    final fill = sheet?.pages[index].photos[key];
    final asset = fill == null ? null : sheet!.photos[fill.photoId];
    if (fill == null || asset == null) return _pickFrame(index, key);
    final result = await PhotoCropScreen.show(
      context,
      issueId: sheet!.id,
      photo: asset,
      crop: fill.crop,
      slot: Rect2(0, 0, side, side),
      oval: false,
      removable: true,
    );
    switch (result) {
      case CropChanged(:final crop):
        _setPage(
          index,
          (p) => p.copyWith(
            photos: {
              ...p.photos,
              key: PhotoFill(photoId: fill.photoId, crop: crop),
            },
          ),
        );
      case ReplacePhoto():
        await _pickFrame(index, key);
      case RemovePhoto():
        _setPage(index, (p) => p.copyWith(photos: {...p.photos}..remove(key)));
      case null:
        break;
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
                    BoothSheetScreen.meta(l10n, sheet),
                    style: context.text.body.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${l10n.boothEditHint} ${l10n.sheetPrintHint}',
                    style: context.text.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  for (final (i, _) in sheet.pages.indexed) ...[
                    _BoothPage(
                      sheet: sheet,
                      index: i,
                      onStrip: (e, n) => _onStrip(sheet, i, e, n),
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
                label: l10n.boothAddStrips,
                icon: AppIcons.plus,
                isLoading: _busy,
                onPressed: _busy ? null : _addStrips,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A4 sayfası ve üstünde her şerit için dokunma/basılı tutma alanı.
class _BoothPage extends StatelessWidget {
  const _BoothPage({
    required this.sheet,
    required this.index,
    required this.onStrip,
  });

  final Issue sheet;
  final int index;
  final void Function(BoothElement e, int number) onStrip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final page = sheet.pages[index];
    final template = AppScope.read(context).catalog[page.templateId];
    if (template == null) return const SizedBox.shrink();
    final format = template.format;
    final strips = template.elements.whereType<BoothElement>().toList();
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
                for (final (i, e) in strips.indexed)
                  Positioned(
                    left: e.box.rect.left * k,
                    top: e.box.rect.top * k,
                    width: e.box.rect.width * k,
                    height: e.box.rect.height * k,
                    child: Semantics(
                      button: true,
                      label: e.frameKeys.any(page.photos.containsKey)
                          ? l10n.boothStripEdit(i + 1)
                          : l10n.boothStripEmpty(i + 1),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onStrip(e, i + 1),
                        onLongPress: () => onStrip(e, i + 1),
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

/// Panelin sonucu: [frame] verilirse o kare düzenlenir; [remove] şeridi kaldırır.
typedef _StripEdit = ({
  int? frame,
  bool remove,
  String caption,
  BoothStyle style,
});

/// Tek şeridin ayarları: kareler, başlık, stil ve kaldırma. Stil sırası şeridi
/// kullanıcının kendi fotoğrafları ve başlığıyla her stilde gösterir.
class _StripPanel extends StatefulWidget {
  const _StripPanel({
    required this.sheet,
    required this.index,
    required this.strip,
  });

  final Issue sheet;
  final int index;
  final BoothElement strip;

  @override
  State<_StripPanel> createState() => _StripPanelState();
}

class _StripPanelState extends State<_StripPanel> {
  IssuePage get _page => widget.sheet.pages[widget.index];

  late final TextEditingController _caption = TextEditingController(
    text: _page.texts[widget.strip.captionKey] ?? '',
  )..addListener(_rebuild);
  late BoothStyle _style = widget.strip.styleIn(_page.boothStyles);
  Map<String, ui.Image> _images = const {};
  Map<BoothStyle, DrawList?> _lists = const {};

  @override
  void initState() {
    super.initState();
    _rebuild();
    final library = AppScope.read(context);
    _images = loadPageImages(
      library,
      widget.sheet,
      [
        for (final list in _lists.values)
          ...?list?.flattened.whereType<ImageOp>(),
      ],
      (key, image) {
        if (mounted) setState(() => _images = {..._images, key: image});
      },
    );
  }

  void _rebuild() {
    final catalog = AppScope.read(context).catalog;
    final e = widget.strip;
    final pages = [...widget.sheet.pages];
    final lists = <BoothStyle, DrawList?>{};
    for (final style in BoothStyle.values) {
      // Yalnızca bu şerit dolu: komşular önizlemeye taşmaz.
      pages[widget.index] = _page.copyWith(
        photos: {
          for (final k in e.frameKeys)
            if (_page.photos[k] != null) k: _page.photos[k]!,
        },
        boothStyles: {..._page.boothStyles, e.id: style.name},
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

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _done({int? frame, bool remove = false}) => Navigator.of(context)
      .pop<_StripEdit>((
        frame: frame,
        remove: remove,
        caption: _caption.text.trim(),
        style: _style,
      ));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: Text(
        text,
        style: context.text.bodySmall.copyWith(color: c.textSecondary),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(l10n.boothFrames),
        Row(
          children: [
            for (var i = 1; i <= BoothElement.frameCount; i++) ...[
              if (i > 1) const SizedBox(width: AppSpacing.xs),
              Expanded(child: _frameTile(i)),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          label: l10n.boothCaption,
          controller: _caption,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: AppSpacing.md),
        heading(l10n.boothStyleTitle),
        BoothStyleStrip(
          selected: _style,
          onChanged: (s) => setState(() => _style = s),
          painter: (s) => BoxZoomPainter(
            list: _lists[s],
            box: widget.strip.box.rect,
            images: _images,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton.primary(label: l10n.commonSave, onPressed: _done),
        AppButton.tertiary(
          label: l10n.boothRemoveStrip,
          icon: AppIcons.trash,
          onPressed: () => _done(remove: true),
        ),
      ],
    );
  }

  /// Kare küçük resmi: doluysa fotoğraf (kadraj için), boşsa ekleme işareti.
  Widget _frameTile(int i) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final fill = _page.photos[widget.strip.frameKey(i)];
    final image = fill == null ? null : _images[fill.photoId];
    return AppPressable(
      semanticLabel: fill == null
          ? l10n.boothFrameEmpty(i)
          : l10n.boothFrame(i),
      minWidth: 0,
      onPressed: () => _done(frame: i),
      builder: (context, _) => AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: AppRadius.decoration(
            radius: AppRadius.sm,
            side: BorderSide(color: c.border),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: ColoredBox(
              color: c.surfaceMuted,
              child: image == null
                  ? Icon(
                      fill == null ? AppIcons.plus : AppIcons.image,
                      size: AppIconSize.s20,
                      color: c.textSecondary,
                    )
                  : RawImage(image: image, fit: BoxFit.cover),
            ),
          ),
        ),
      ),
    );
  }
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
