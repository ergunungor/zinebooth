import '../../core/design_system/components/motion/app_switcher.dart';
import '../../core/design_system/components/selection/app_color_swatches.dart';
import '../../core/design_system/tokens/app_palette.dart';

import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_scope.dart';
import '../../core/data/issue_library.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/components/feedback/app_sheet.dart';
import '../../core/design_system/components/inputs/app_text_field.dart';
import '../../core/design_system/components/selection/app_choice_chips.dart';
import '../../core/design_system/components/selection/app_toggle.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_motion.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/canvas_format.dart';
import '../../core/domain/geometry.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/domain/template/template.dart';
import '../../core/domain/localized_text.dart';
import '../../core/page_engine/draw_list.dart';
import '../../core/page_engine/page_layout.dart';
import '../../core/page_engine/page_painter.dart';
import '../../core/page_engine/page_content.dart';
import '../../core/page_engine/social_pages.dart';
import '../../core/page_engine/stamp_geometry.dart';
import '../../core/page_engine/sticker_geometry.dart';
import '../../core/photos/focus_finder.dart';
import '../../l10n/app_localizations.dart';
import '../customize/booth_styles_screen.dart';
import '../customize/stamp_styles_screen.dart';
import '../boards/board_actions.dart';
import '../shared/issue_page_view.dart';
import 'photo_crop_screen.dart';

/// Büyük sayfa: sayfalar arasında kaydırılır. Fotoğraf yuvasına dokununca fotoğraf
/// seçilir, metne dokununca düzenlenir; sayfa ayarları anahtarları açıp kapatır.
///
/// Prototip kapsamı: kırpma, sayfa ekleme/silme/sıralama yok (PRODUCT.md).
class PageEditorScreen extends StatefulWidget {
  const PageEditorScreen({
    super.key,
    required this.issueId,
    required this.initialPage,
    this.socialFormat,
    this.addOnOpen,
  });

  final String issueId;
  final int initialPage;

  /// Doluysa açılınca bu tür seçili "ekle" paneli gelir (yeni serbest sayfa, karar 42).
  final StickerKind? addOnOpen;

  /// Doluysa albümün sayfaları yerine bu biçimdeki sosyal sayfalar düzenlenir
  /// (karar 41). Editör onları sayfa gibi görür; değişiklikler [Issue.socials]'a yazılır.
  final CanvasFormat? socialFormat;

  static Future<void> open(
    BuildContext context,
    String issueId,
    int page, {
    CanvasFormat? socialFormat,
    StickerKind? addOnOpen,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PageEditorScreen(
        issueId: issueId,
        initialPage: page,
        socialFormat: socialFormat,
        addOnOpen: addOnOpen,
      ),
    ),
  );

  @override
  State<PageEditorScreen> createState() => _PageEditorScreenState();
}

class _PageEditorScreenState extends State<PageEditorScreen> {
  late final PageController _pages = PageController(
    initialPage: widget.initialPage,
  );
  late int _current = widget.initialPage;
  late final IssueLibrary _library = AppScope.read(context);
  final ImagePicker _picker = ImagePicker();
  bool _importing = false;

  /// Seçili eklenen öğe (karar 38): seçiliyken sürüklenir, sayfa kaydırması durur.
  String? _selected;

  // Seçili öğeyi taşıma ve döndürme (karar 38).
  bool _transforming = false;
  bool _dragging = false;
  bool _overTrash = false;
  bool _snapped = false;
  Offset _lastFocal = Offset.zero;
  double _lastTurn = 0;
  int _lastPointers = 0;
  double _rawAngle = 0;
  final GlobalKey _trash = GlobalKey();

  /// Sürüklenen öğenin anlık hâli. Hareket sırasında albüme yazılmaz (her karede
  /// sayfayı yeniden dizmek ve bütün ekranları yeniden çizmek kasıyordu); öğe ayrı
  /// bir katmanda kaydırılır, parmak kalkınca bir kez kaydedilir.
  final ValueNotifier<PageSticker?> _live = ValueNotifier(null);

  /// Hareket sırasında altta çizilen dergi: sürüklenen öğe çıkarılmış.
  Issue? _without;

  Issue? get _issue =>
      _asView(_library.issues.where((i) => i.id == widget.issueId).firstOrNull);

  // Sosyal düzenlemede albümün sosyal görünümü; albüm değişmedikçe aynı nesne kalır
  // (sayfa çizimleri nesne kimliğine göre önbelleklenir).
  Issue? _viewOf;
  Issue? _view;

  Issue? _asView(Issue? issue) {
    final format = widget.socialFormat;
    if (issue == null || format == null) return issue;
    if (identical(issue, _viewOf)) return _view;
    _viewOf = issue;
    return _view = SocialPages.view(
      issue,
      SocialPages.templatesFor(
        issue,
        _library.catalog,
        where: (t) => t.format == format,
      ),
    );
  }

  /// Düzenlenen dergiyi kaydeder. Sosyal düzenlemede [edited] görünümden türetilmiştir;
  /// değişen sosyal sayfalar albüme yazılır.
  void _save(Issue edited) {
    if (widget.socialFormat == null) return _library.update(edited);
    final real = _library.issues
        .where((i) => i.id == widget.issueId)
        .firstOrNull;
    final before = _issue;
    if (real == null || before == null) return;
    _library.update(SocialPages.write(real, before, edited));
  }

  @override
  void initState() {
    super.initState();
    if (widget.addOnOpen case final kind?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _addSticker(widget.initialPage, kind: kind);
      });
    }
  }

  @override
  void dispose() {
    _live.dispose();
    _pages.dispose();
    _cleanUp();
    super.dispose();
  }

  /// Editörden çıkarken: bekleyen kaydı yapar, artık hiçbir yuvada olmayan
  /// fotoğrafları siler (değiştirilen fotoğraflar).
  Future<void> _cleanUp() async {
    final library = _library;
    try {
      await library.flush();
      final issue = library.issues
          .where((i) => i.id == widget.issueId)
          .firstOrNull;
      if (issue == null) return;
      final cleaned = await library.store.removeUnusedPhotos(issue);
      if (!identical(cleaned, issue)) library.update(cleaned);
    } catch (e) {
      // Temizlik başarısızsa fazladan dosya kalır; albüm bozulmaz.
      debugPrint('Kullanılmayan fotoğraflar silinemedi: $e');
    }
  }

  void _updatePage(int index, IssuePage Function(IssuePage) change) {
    final issue = _issue;
    if (issue == null) return;
    final pages = [...issue.pages];
    pages[index] = change(pages[index]);
    _save(issue.copyWith(pages: pages));
  }

  /// Dolu yuva: kadraj düzenleyici; boş yuva: fotoğraf seçici (karar 31).
  Future<void> _openPhoto(int index, String slot, Rect2 rect, bool oval) async {
    final issue = _issue;
    if (issue == null || _importing) return;
    final fill = issue.pages[index].photos[slot];
    final asset = fill == null ? null : issue.photos[fill.photoId];
    if (fill == null || asset == null) return _pickPhoto(index, slot);
    final result = await PhotoCropScreen.show(
      context,
      issueId: issue.id,
      photo: asset,
      crop: fill.crop,
      slot: rect,
      oval: oval,
      // Tabakada fotoğraf pulla birlikte kalkar; serbest sayfada öğe ayrıca silinir.
      removable: issue.isSheet && issue.kind != IssueKind.board,
    );
    switch (result) {
      case CropChanged(:final crop):
        _updatePage(
          index,
          (p) => p.copyWith(
            photos: {
              ...p.photos,
              slot: PhotoFill(photoId: fill.photoId, crop: crop),
            },
          ),
        );
      case ReplacePhoto():
        await _pickPhoto(index, slot);
      case RemovePhoto():
        _library.removeSheetStamp(issue.id, index, slot);
      case null:
        break;
    }
  }

  Future<void> _pickPhoto(int index, String slot) async {
    if (_importing) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    setState(() => _importing = true);
    try {
      final store = _library.store;
      final asset = await store.importPhoto(widget.issueId, file.path);
      // İlk kırpma yüzlere göre (karar 31); kullanıcı çoğu zaman dokunmaz.
      final crop = await FocusFinder.cropFor(
        store.photoFile(widget.issueId, asset).path,
      );
      final issue = _issue;
      if (issue == null) return;
      final pages = [...issue.pages];
      pages[index] = pages[index].copyWith(
        photos: {
          ...pages[index].photos,
          slot: PhotoFill(photoId: asset.id, crop: crop),
        },
      );
      _save(
        issue.copyWith(
          photos: {...issue.photos, asset.id: asset},
          pages: pages,
        ),
      );
      AppHaptics.success();
    } catch (e) {
      debugPrint('Fotoğraf içe aktarılamadı: $e');
      AppHaptics.error();
      messenger.showSnackBar(SnackBar(content: Text(l10n.editorPhotoFailed)));
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _editText(
    int index,
    String key,
    String current,
    String title, {
    bool colorable = false,
  }) async {
    final page = _issue?.pages[index];
    final result = await AppSheet.show<_TextResult>(
      context,
      title: title,
      builder: (_) => _TextForm(
        initial: current,
        initialColor: page?.textColors[key],
        colorable: colorable,
      ),
    );
    if (result == null) return;
    _updatePage(
      index,
      (p) => p.copyWith(
        texts: {...p.texts, key: result.text},
        textColors: colorable
            ? {
                for (final e in p.textColors.entries)
                  if (e.key != key) e.key: e.value,
                key: ?result.color,
              }
            : null,
      ),
    );
  }

  void _select(String? id) {
    if (id == _selected) return;
    AppHaptics.selection();
    setState(() => _selected = id);
  }

  /// + tuşu: pul ya da şerit seçilir, fotoğrafları alınır, sayfanın ortasına
  /// orta boyda eklenir ve seçili gelir (karar 38).
  Future<void> _addSticker(
    int index, {
    StickerKind kind = StickerKind.stamp,
  }) async {
    if (_importing) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final choice = await AppSheet.show<_NewSticker>(
      context,
      title: l10n.stickerAddTitle,
      builder: (_) => _NewStickerForm(
        kind: kind,
        stampStyle: _library.defaultStampStyle,
        boothStyle: _library.defaultBoothStyle,
      ),
    );
    if (choice == null || !mounted) return;
    final chosen = choice.kind;
    final files = switch (chosen) {
      StickerKind.stamp => [
        ?await _picker.pickImage(source: ImageSource.gallery),
      ],
      StickerKind.booth => await _picker.pickMultiImage(
        limit: BoothElement.frameCount,
      ),
    };
    if (files.isEmpty || !mounted) return;
    setState(() => _importing = true);
    try {
      final store = _library.store;
      final assets = <PhotoAsset>[];
      final fills = <PhotoFill>[];
      for (final file in files.take(BoothElement.frameCount)) {
        final asset = await store.importPhoto(widget.issueId, file.path);
        final crop = await FocusFinder.cropFor(
          store.photoFile(widget.issueId, asset).path,
        );
        assets.add(asset);
        fills.add(PhotoFill(photoId: asset.id, crop: crop));
      }
      final issue = _issue;
      if (issue == null) return;
      final page = issue.pages[index];
      final template = _library.catalog[page.templateId];
      if (template == null) return;
      final id = _newStickerId(page);
      final safe = template.format.safeArea;
      final sticker = PageSticker(
        id: id,
        kind: chosen,
        x: (safe.left + safe.right) / 2,
        y: (safe.top + safe.bottom) / 2,
        size: choice.size,
        // Şerit, seçilen fotoğraf kadar kare olur (karar 42).
        frames: fills.length.clamp(1, BoothElement.frameCount),
      );
      // Pulun fotoğrafı öğe kimliğinde, şeridin kareleri `kimlik.1`…`kimlik.n`.
      final keys = chosen == StickerKind.stamp
          ? [id]
          : [for (var i = 1; i <= fills.length; i++) '$id.$i'];
      final pages = [...issue.pages];
      pages[index] = page.copyWith(
        stickers: [...page.stickers, sticker],
        photos: {
          ...page.photos,
          for (final (i, fill) in fills.indexed) keys[i]: fill,
        },
        stampStyles: chosen == StickerKind.stamp
            ? {...page.stampStyles, id: choice.style}
            : null,
        boothStyles: chosen == StickerKind.booth
            ? {...page.boothStyles, id: choice.style}
            : null,
      );
      _save(
        issue.copyWith(
          photos: {...issue.photos, for (final a in assets) a.id: a},
          pages: pages,
        ),
      );
      setState(() => _selected = id);
      AppHaptics.success();
    } catch (e) {
      debugPrint('Eklenen öğenin fotoğrafları içe aktarılamadı: $e');
      AppHaptics.error();
      messenger.showSnackBar(SnackBar(content: Text(l10n.editorPhotoFailed)));
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  static String _newStickerId(IssuePage page) {
    var n = 1;
    final used = {for (final s in page.stickers) s.id};
    while (used.contains('${PageSticker.idPrefix}$n')) {
      n++;
    }
    return '${PageSticker.idPrefix}$n';
  }

  /// Öğeyi değiştirir; konumu her zaman güvenli alanın içine çekilir.
  void _setSticker(int index, String id, PageSticker Function(PageSticker) f) {
    final page = _issue?.pages[index];
    final format = page == null
        ? null
        : _library.catalog[page.templateId]?.format;
    if (format == null) return;
    _updatePage(
      index,
      (p) => p.copyWith(
        stickers: [
          for (final s in p.stickers)
            if (s.id == id)
              () {
                final next = f(s);
                final (x, y) = StickerGeometry.clampCenter(next, format);
                return next.copyWith(x: x, y: y);
              }()
            else
              s,
        ],
      ),
    );
  }

  /// Öğeyi ve ona ait bütün içeriği (fotoğraf, metin, stil) sayfadan siler; birkaç
  /// saniye geri alınabilir. Dosyalar editörden çıkarken temizlenir.
  void _removeSticker(int index, String id) {
    final l10n = AppLocalizations.of(context);
    final page = _issue?.pages[index];
    final sticker = page?.stickers.where((s) => s.id == id).firstOrNull;
    if (page == null || sticker == null) return;
    bool owned(String k) => k == id || k.startsWith('$id.');
    Map<String, T> without<T>(Map<String, T> m) =>
        Map.of(m)..removeWhere((k, _) => owned(k));
    Map<String, T> only<T>(Map<String, T> m) =>
        Map.of(m)..removeWhere((k, _) => !owned(k));
    final removed = page.copyWith(
      photos: only(page.photos),
      texts: only(page.texts),
      toggles: only(page.toggles),
      textColors: only(page.textColors),
      stampStyles: only(page.stampStyles),
      boothStyles: only(page.boothStyles),
    );
    _updatePage(
      index,
      (p) => p.copyWith(
        stickers: [
          for (final s in p.stickers)
            if (s.id != id) s,
        ],
        photos: without(p.photos),
        texts: without(p.texts),
        toggles: without(p.toggles),
        textColors: without(p.textColors),
        stampStyles: without(p.stampStyles),
        boothStyles: without(p.boothStyles),
      ),
    );
    setState(() => _selected = null);
    AppHaptics.success();
    // Geri al: yalnızca bu öğe ve içeriği geri konur, arada yapılanlar korunur.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.stickerRemoved),
          action: SnackBarAction(
            label: l10n.stickerUndo,
            onPressed: () => _updatePage(
              index,
              (p) => p.copyWith(
                stickers: [...p.stickers, sticker],
                photos: {...p.photos, ...removed.photos},
                texts: {...p.texts, ...removed.texts},
                toggles: {...p.toggles, ...removed.toggles},
                textColors: {...p.textColors, ...removed.textColors},
                stampStyles: {...p.stampStyles, ...removed.stampStyles},
                boothStyles: {...p.boothStyles, ...removed.boothStyles},
              ),
            ),
          ),
        ),
      );
  }

  /// Tek parmak taşır, iki parmak döndürür. Öğenin dışında başlayan tek parmak
  /// hareketi yok sayılır; iki parmak sayfanın her yerinde çalışır.
  void _transformStart(String id, ScaleStartDetails d, {required bool inside}) {
    final sticker = _issue?.pages[_current].stickers
        .where((s) => s.id == id)
        .firstOrNull;
    if (sticker == null) return;
    _transforming = inside || d.pointerCount >= 2;
    _lastFocal = d.focalPoint;
    _lastTurn = 0;
    _lastPointers = d.pointerCount;
    _rawAngle = sticker.rotation;
    _snapped = sticker.rotation == 0;
  }

  void _transformUpdate(int index, String id, ScaleUpdateDetails d, double px) {
    if (!_transforming) {
      if (d.pointerCount < 2) return;
      _transforming = true;
      _lastFocal = d.focalPoint;
      _lastTurn = d.rotation;
      _lastPointers = d.pointerCount;
    }
    // Parmak sayısı değişince açı ve odak yeniden başlar; sıçrama olmaz.
    if (d.pointerCount != _lastPointers) {
      _lastPointers = d.pointerCount;
      _lastFocal = d.focalPoint;
      _lastTurn = d.rotation;
    }
    final move = (d.focalPoint - _lastFocal) / px;
    _lastFocal = d.focalPoint;
    _rawAngle += (d.rotation - _lastTurn) * 180 / math.pi;
    _lastTurn = d.rotation;
    final angle = StickerGeometry.snapRotation(_rawAngle);
    final snapped = angle == 0;
    if (snapped && !_snapped) AppHaptics.selection();
    _snapped = snapped;
    final issue = _issue;
    final page = issue?.pages[index];
    final format = page == null
        ? null
        : _library.catalog[page.templateId]?.format;
    if (issue == null || page == null || format == null) return;
    final current =
        _live.value ?? page.stickers.where((s) => s.id == id).firstOrNull;
    if (current == null) return;
    final next = current.copyWith(
      x: current.x + move.dx,
      y: current.y + move.dy,
      rotation: angle,
    );
    final (x, y) = StickerGeometry.clampCenter(next, format);
    final over = _isOverTrash(d.focalPoint);
    if (over && !_overTrash) AppHaptics.medium();
    if (_without == null || over != _overTrash || !_dragging) {
      setState(() {
        _overTrash = over;
        _dragging = true;
        _without ??= issue.copyWith(
          pages: [
            for (final (i, p) in issue.pages.indexed)
              i == index
                  ? p.copyWith(
                      stickers: [
                        for (final s in p.stickers)
                          if (s.id != id) s,
                      ],
                    )
                  : p,
          ],
        );
      });
    }
    _live.value = next.copyWith(x: x, y: y);
  }

  void _transformEnd(int index, String id) {
    final drop = _overTrash;
    final live = _live.value;
    _transforming = false;
    // Tek kayıt: parmak kalkınca.
    if (live != null && !drop) _setSticker(index, id, (_) => live);
    _live.value = null;
    if (_dragging || _without != null) {
      setState(() {
        _dragging = false;
        _overTrash = false;
        _without = null;
      });
    }
    if (drop) _removeSticker(index, id);
  }

  bool _isOverTrash(Offset global) {
    final box = _trash.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    return rect.inflate(AppSpacing.md).contains(global);
  }

  /// Seçili öğenin paneli: stil, boyut, eğim; şeritte kareler ve başlık.
  Future<void> _editSticker(int index, String id) async {
    final l10n = AppLocalizations.of(context);
    final result = await AppSheet.show<_StickerAction>(
      context,
      title: l10n.stickerEdit,
      builder: (_) => ListenableBuilder(
        listenable: _library,
        builder: (context, _) {
          final page = _issue?.pages[index];
          final sticker = page?.stickers.where((s) => s.id == id).firstOrNull;
          if (page == null || sticker == null) return const SizedBox.shrink();
          return _StickerPanel(
            page: page,
            sticker: sticker,
            onStyle: (style) => _updatePage(
              index,
              (p) => sticker.kind == StickerKind.stamp
                  ? p.copyWith(stampStyles: {...p.stampStyles, id: style})
                  : p.copyWith(boothStyles: {...p.boothStyles, id: style}),
            ),
            onChanged: (next) => _setSticker(index, id, (_) => next),
          );
        },
      ),
      footer: Builder(
        builder: (sheetContext) => AppButton.destructive(
          label: l10n.stickerRemove,
          icon: AppIcons.trash,
          fullWidth: true,
          onPressed: () =>
              Navigator.of(sheetContext).pop(const _StickerAction.remove()),
        ),
      ),
    );
    if (result == null || !mounted) return;
    if (result.remove) return _removeSticker(index, id);
    if (result.caption) {
      final key = '$id.caption';
      final page = _issue?.pages[index];
      return _editText(index, key, page?.texts[key] ?? '', l10n.boothCaption);
    }
    if (result.frame case final n?) {
      final page = _issue?.pages[index];
      if (page == null) return;
      final template = _library.catalog[page.templateId];
      final sticker = page.stickers.where((s) => s.id == id).firstOrNull;
      if (template == null || sticker == null) return;
      final strip = StickerGeometry.elementOf(sticker, template.format);
      if (strip is! BoothElement) return;
      final side = strip.frameSideMm;
      return _openPhoto(
        index,
        strip.frameKey(n),
        Rect2(0, 0, side, side),
        false,
      );
    }
  }

  Future<void> _settings(int index) async {
    final l10n = AppLocalizations.of(context);
    await AppSheet.show<void>(
      context,
      title: l10n.editorPageSettings,
      builder: (_) => ListenableBuilder(
        listenable: _library,
        builder: (context, _) {
          final issue = _issue;
          if (issue == null) return const SizedBox.shrink();
          final page = issue.pages[index];
          final template = _library.catalog[page.templateId];
          final options = _PageOptions.of(page, template);
          final stamps =
              template?.elements.whereType<StampElement>().toList() ??
              const <StampElement>[];
          if (options.isEmpty && stamps.isEmpty) {
            return Text(
              l10n.editorNoSettings,
              style: context.text.body.copyWith(
                color: context.colors.textSecondary,
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stamps.isNotEmpty)
                _StampStylePicker(
                  page: page,
                  stamps: stamps,
                  onChanged: (same, styles) => _updatePage(
                    index,
                    (p) => p.copyWith(
                      stampStyles: styles,
                      toggles: {...p.toggles, _StampStylePicker.sameKey: same},
                    ),
                  ),
                ),
              for (final o in options)
                _ToggleRow(
                  label: o.label(l10n),
                  help: o.help(l10n),
                  value: o.value,
                  onChanged: (v) {
                    AppHaptics.selection();
                    _updatePage(
                      index,
                      (p) => p.copyWith(toggles: {...p.toggles, o.key: v}),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final issue = _asView(
      AppScope.of(context).issues
          .where((i) => i.id == widget.issueId)
          .firstOrNull,
    );
    if (issue == null || issue.pages.isEmpty) {
      return const Scaffold(body: SizedBox.shrink());
    }
    final total = issue.pages.length;
    final index = _current.clamp(0, total - 1);
    final page = issue.pages[index];
    final template = _library.catalog[page.templateId];
    final board = issue.kind == IssueKind.board;
    final hasOptions =
        board ||
        _PageOptions.of(page, template).isNotEmpty ||
        (template?.elements.any((e) => e is StampElement) ?? false);
    // Alttaki sekme çubuğu da güvenli alan sayılır (RootShell).
    final inset = MediaQuery.paddingOf(context).bottom;
    final selecting = page.stickers.any((s) => s.id == _selected);
    return Scaffold(
      backgroundColor: context.colors.surfaceMuted,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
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
                      // Sağdaki iki düğmeyle dengede dursun diye; serbest sayfada
                      // burada paylaş durur.
                      if (board)
                        Builder(
                          builder: (context) => AppIconButton.plain(
                            icon: AppIcons.share,
                            semanticLabel: l10n.boardShare,
                            onPressed: () => BoardActions.share(context, issue),
                          ),
                        )
                      else
                        const SizedBox(width: AppSpacing.touchTarget),
                      Expanded(
                        child: Text(
                          board
                              ? issue.title
                              : l10n.editorPageOf(index + 1, total),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: context.text.label.copyWith(
                            color: context.colors.textSecondary,
                          ),
                        ),
                      ),
                      // Sosyal sayfaya pul ve şerit eklenmez.
                      if (widget.socialFormat == null)
                        AppIconButton.plain(
                          icon: AppIcons.plus,
                          semanticLabel: l10n.stickerAdd,
                          onPressed: _importing
                              ? null
                              : () => _addSticker(index),
                        )
                      else
                        const SizedBox(width: AppSpacing.touchTarget),
                      if (hasOptions)
                        AppIconButton.plain(
                          icon: AppIcons.more,
                          semanticLabel: board
                              ? l10n.boardBackground
                              : l10n.editorPageSettings,
                          onPressed: board
                              ? () =>
                                    BoardActions.pickBackground(context, issue)
                              : () => _settings(index),
                        )
                      else
                        const SizedBox(width: AppSpacing.touchTarget),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: total,
                    // Seçili öğe sürüklenirken sayfa kaymasın.
                    physics: _selected == null
                        ? null
                        : const NeverScrollableScrollPhysics(),
                    onPageChanged: (i) {
                      AppHaptics.selection();
                      setState(() {
                        _current = i;
                        _selected = null;
                      });
                    },
                    itemBuilder: (context, i) => Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        AppSpacing.md,
                        AppSpacing.screenPadding,
                        selecting ? AppSpacing.sm : inset,
                      ),
                      child: Center(
                        child: _EditablePage(
                          issue: issue,
                          index: i,
                          busy: _importing && i == index,
                          selected: i == index ? _selected : null,
                          drawn: i == index ? _without : null,
                          live: _live,
                          onSelect: _select,
                          onTransformStart: _transformStart,
                          onTransformUpdate: (id, d, px) =>
                              _transformUpdate(i, id, d, px),
                          onTransformEnd: (id) => _transformEnd(i, id),
                          onEditSticker: (id) => _editSticker(i, id),
                          onPhoto: (slot, rect, oval) =>
                              _openPhoto(i, slot, rect, oval),
                          onText: (key, current, title, {colorable = false}) =>
                              _editText(
                                i,
                                key,
                                current,
                                title,
                                colorable: colorable,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (selecting)
                  // Sürüklerken çubuğun yerinde çöp kutusu durur; sayfa boyu değişmez.
                  IgnorePointer(
                    ignoring: _dragging,
                    child: AnimatedOpacity(
                      opacity: _dragging ? 0 : 1,
                      duration: context.motion.fast,
                      child: _StickerBar(
                        bottom: inset,
                        onEdit: () => _editSticker(index, _selected!),
                        onDone: () => _select(null),
                      ),
                    ),
                  ),
              ],
            ),
            if (selecting)
              Positioned(
                left: 0,
                right: 0,
                bottom: inset,
                child: Center(
                  child: _TrashTarget(
                    key: _trash,
                    visible: _dragging,
                    active: _overTrash,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Sürüklerken altta beliren çöp kutusu; öğe üstüne gelince büyür ve kırmızılaşır.
class _TrashTarget extends StatelessWidget {
  const _TrashTarget({super.key, required this.visible, required this.active});

  final bool visible;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final motion = context.motion;
    return IgnorePointer(
      child: Semantics(
        label: l10n.stickerTrash,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: motion.fast,
          child: AnimatedScale(
            scale: active ? 1.2 : 1,
            duration: motion.fast,
            curve: AppMotion.move,
            child: AnimatedContainer(
              duration: motion.fast,
              curve: AppMotion.move,
              width: AppSpacing.touchTarget + AppSpacing.md,
              height: AppSpacing.touchTarget + AppSpacing.md,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? c.error : c.inverseSurface,
              ),
              child: Icon(
                AppIcons.trash,
                color: active ? c.onError : c.onInverse,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Seçili öğe için alt çubuk: ipucu, düzenle ve bitti.
class _StickerBar extends StatelessWidget {
  const _StickerBar({
    required this.bottom,
    required this.onEdit,
    required this.onDone,
  });

  final double bottom;

  final VoidCallback onEdit;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.sm,
        AppSpacing.screenPadding,
        bottom,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.stickerDragHint,
              style: context.text.bodySmall.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ),
          AppButton.secondary(
            label: l10n.stickerEdit,
            icon: AppIcons.edit,
            size: AppButtonSize.small,
            onPressed: onEdit,
          ),
          const SizedBox(width: AppSpacing.sm),
          AppButton.primary(
            label: l10n.stickerDone,
            size: AppButtonSize.small,
            onPressed: onDone,
          ),
        ],
      ),
    );
  }
}

/// Ekleme panelinin seçimi.
typedef _NewSticker = ({StickerKind kind, String style, StickerSize size});

/// + paneli: pul tabakası oluşturmadaki gibi tür, önizlemeli stil, boyut ve eğim
/// seçilir; "Fotoğrafları seç" ile galeri açılır.
class _NewStickerForm extends StatefulWidget {
  const _NewStickerForm({
    required this.kind,
    required this.stampStyle,
    required this.boothStyle,
  });

  final StickerKind kind;
  final StampStyle stampStyle;
  final BoothStyle boothStyle;

  @override
  State<_NewStickerForm> createState() => _NewStickerFormState();
}

class _NewStickerFormState extends State<_NewStickerForm> {
  late StickerKind _kind = widget.kind;
  late StampStyle _stamp = widget.stampStyle;
  late BoothStyle _booth = widget.boothStyle;
  StickerSize _size = StickerSize.medium;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stamp = _kind == StickerKind.stamp;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppChoiceChips(
          labels: [l10n.stickerStamp, l10n.stickerBooth],
          selected: _kind.index,
          onChanged: (i) => setState(() => _kind = StickerKind.values[i]),
        ),
        _heading(context, stamp ? l10n.stampStyleTitle : l10n.boothStyleTitle),
        AppSwitcher(
          scale: false,
          child: KeyedSubtree(
            key: ValueKey(_kind),
            child: stamp
                ? StampStyleStrip(
                    selected: _stamp,
                    onChanged: (v) => setState(() => _stamp = v),
                    painter: (v) => StampStyleStrip.sample(context, v),
                  )
                : BoothStyleStrip(
                    selected: _booth,
                    onChanged: (v) => setState(() => _booth = v),
                    painter: (v) => BoothStyleStrip.sample(context, v),
                  ),
          ),
        ),
        _heading(context, l10n.stickerSize),
        AppChoiceChips(
          labels: _sizeLabels(l10n),
          selected: _size.index,
          onChanged: (i) => setState(() => _size = StickerSize.values[i]),
        ),
        if (!stamp) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.stickerBoothFramesHint,
            style: context.text.bodySmall.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        AppButton.primary(
          label: l10n.sheetChoosePhotos,
          icon: AppIcons.images,
          onPressed: () => Navigator.of(context).pop<_NewSticker>((
            kind: _kind,
            style: stamp ? _stamp.name : _booth.name,
            size: _size,
          )),
        ),
      ],
    );
  }
}

Widget _heading(BuildContext context, String text) => Padding(
  padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xxs),
  child: Text(
    text,
    style: context.text.bodySmall.copyWith(color: context.colors.textSecondary),
  ),
);

List<String> _sizeLabels(AppLocalizations l10n) => [
  l10n.stickerSizeSmall,
  l10n.stickerSizeMedium,
  l10n.stickerSizeLarge,
];

/// Panelden dönen iş: kare fotoğrafı, şerit başlığı ya da kaldırma.
class _StickerAction {
  const _StickerAction.frame(int this.frame) : caption = false, remove = false;
  const _StickerAction.caption() : frame = null, caption = true, remove = false;
  const _StickerAction.remove() : frame = null, caption = false, remove = true;

  final int? frame;
  final bool caption;
  final bool remove;
}

/// Eklenen öğenin ayarları; değişiklikler anında sayfaya yansır.
class _StickerPanel extends StatelessWidget {
  const _StickerPanel({
    required this.page,
    required this.sticker,
    required this.onStyle,
    required this.onChanged,
  });

  final IssuePage page;
  final PageSticker sticker;
  final ValueChanged<String> onStyle;
  final ValueChanged<PageSticker> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stamp = sticker.kind == StickerKind.stamp;
    final stampStyle =
        StampStyle.values
            .where((v) => v.name == page.stampStyles[sticker.id])
            .firstOrNull ??
        StampStyle.classic;
    final boothStyle =
        BoothStyle.values
            .where((v) => v.name == page.boothStyles[sticker.id])
            .firstOrNull ??
        BoothStyle.classic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          stamp ? l10n.stampStyleTitle : l10n.boothStyleTitle,
          style: context.text.bodySmall.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        if (stamp)
          StampStyleStrip(
            selected: stampStyle,
            onChanged: (v) => onStyle(v.name),
            painter: (v) => StampStyleStrip.sample(context, v),
          )
        else
          BoothStyleStrip(
            selected: boothStyle,
            onChanged: (v) => onStyle(v.name),
            painter: (v) => BoothStyleStrip.sample(context, v),
          ),
        _heading(context, l10n.stickerSize),
        AppChoiceChips(
          labels: _sizeLabels(l10n),
          selected: sticker.size.index,
          onChanged: (i) =>
              onChanged(sticker.copyWith(size: StickerSize.values[i])),
        ),
        if (sticker.rotation != 0) ...[
          const SizedBox(height: AppSpacing.md),
          AppButton.secondary(
            label: l10n.stickerStraighten,
            fullWidth: true,
            onPressed: () {
              AppHaptics.selection();
              onChanged(sticker.copyWith(rotation: 0));
            },
          ),
        ],
        if (!stamp) ...[
          _heading(context, l10n.boothFrames),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (var n = 1; n <= sticker.frames; n++)
                AppButton.secondary(
                  label: l10n.stickerFrame(n),
                  icon: AppIcons.image,
                  size: AppButtonSize.small,
                  onPressed: () =>
                      Navigator.of(context).pop(_StickerAction.frame(n)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            label: l10n.boothCaption,
            icon: AppIcons.text,
            fullWidth: true,
            onPressed: () =>
                Navigator.of(context).pop(const _StickerAction.caption()),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

/// Sayfa ve üstünde, şablon öğelerinin yerinde görünmez dokunma alanları. Alanlar
/// şablondan gelir; çizim listesi değişmez (WYSIWYG).
class _EditablePage extends StatelessWidget {
  const _EditablePage({
    required this.issue,
    required this.index,
    required this.busy,
    required this.onPhoto,
    required this.onText,
    required this.selected,
    required this.drawn,
    required this.live,
    required this.onSelect,
    required this.onTransformStart,
    required this.onTransformUpdate,
    required this.onTransformEnd,
    required this.onEditSticker,
  });

  final Issue issue;
  final int index;
  final bool busy;

  /// Seçili eklenen öğe; yoksa null.
  final String? selected;

  /// Hareket sırasında çizilen dergi (sürüklenen öğe çıkarılmış); yoksa [issue].
  final Issue? drawn;

  /// Sürüklenen öğenin anlık hâli; ayrı katmanda çizilir.
  final ValueListenable<PageSticker?> live;
  final ValueChanged<String?> onSelect;

  /// Seçili öğeyi taşıma/döndürme; [inside] hareketin öğenin üstünde başladığını,
  /// güncellemedeki sayı ekran pikselinin mm karşılığını verir.
  final void Function(String id, ScaleStartDetails d, {required bool inside})
  onTransformStart;
  final void Function(String id, ScaleUpdateDetails d, double px)
  onTransformUpdate;
  final ValueChanged<String> onTransformEnd;
  final ValueChanged<String> onEditSticker;
  final void Function(String slot, Rect2 rect, bool oval) onPhoto;
  final void Function(
    String key,
    String current,
    String title, {
    bool colorable,
  })
  onText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final page = issue.pages[index];
    final template = library.catalog[page.templateId];
    if (template == null) return const SizedBox.shrink();
    final content = PageContent.resolve(
      issue: issue,
      page: page,
      // Eklenen öğelerin metinleri de çözülsün (karar 38).
      template: StickerGeometry.withStickers(template, page),
      strings: PageStrings(issue.languageCode),
      firstStampNumber: firstStampNumber(
        issue,
        index,
        (id) => library.catalog[id],
      ),
      pageNumber: index + 1,
      templateOf: (id) => library.catalog[id],
    );
    final format = template.format;
    final language = Localizations.localeOf(context).languageCode;
    final selectedSticker = page.stickers
        .where((s) => s.id == selected)
        .firstOrNull;

    return AspectRatio(
      aspectRatio: format.width / format.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = constraints.maxWidth / format.width;
          final photos = <Widget>[];
          final texts = <Widget>[];
          for (final e in template.elements) {
            if (e.when case final c?
                when !c.matches(content.toggles, content.texts)) {
              continue;
            }
            switch (e) {
              case PhotoSlotElement():
                photos.add(
                  _target(
                    box: e.box,
                    scale: scale,
                    child: _hit(
                      label: page.photos.containsKey(e.id)
                          ? l10n.cropTitle
                          : l10n.editorChoosePhoto,
                      onPressed: () => onPhoto(
                        e.id,
                        e.box.rect,
                        e.shape == PhotoShape.circle,
                      ),
                    ),
                  ),
                );
              case StampElement():
                final style = e.styleIn(page.stampStyles);
                final layout = StampGeometry.layoutFor(style, e.box.rect);
                final band = layout.captionBand;
                // Biniş kartında alt bant ikiye bölünür: solda "nereden", sağda şehir.
                final bands = style == StampStyle.boarding
                    ? [
                        (
                          Rect2(
                            band.left,
                            band.top,
                            (band.left + band.right) / 2,
                            band.bottom,
                          ),
                          e.fromKey,
                          l10n.editorStampFrom,
                        ),
                        (
                          Rect2(
                            (band.left + band.right) / 2,
                            band.top,
                            band.right,
                            band.bottom,
                          ),
                          e.cityKey,
                          l10n.editorStampCity,
                        ),
                      ]
                    : [(band, e.captionKey, l10n.editorStampCaption)];
                photos.add(
                  _target(
                    box: e.box,
                    scale: scale,
                    child: Stack(
                      children: [
                        _inner(
                          e.box,
                          layout.photo,
                          scale,
                          _hit(
                            label: page.photos.containsKey(e.id)
                                ? l10n.cropTitle
                                : l10n.editorChoosePhoto,
                            onPressed: () =>
                                onPhoto(e.id, layout.photo, layout.oval),
                          ),
                        ),
                        for (final (rect, key, title) in bands)
                          _inner(
                            e.box,
                            rect,
                            scale,
                            _hit(
                              label: title,
                              onPressed: () =>
                                  onText(key, content.texts[key] ?? '', title),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              case TextFieldElement():
                // Sabit etiketler (ör. "TARİH") düzenlenmez.
                if (e.placeholder == null && e.autoFill == null) continue;
                final title =
                    e.placeholder?.resolve(language) ?? l10n.editorEditText;
                texts.add(
                  _target(
                    box: e.box,
                    scale: scale,
                    minSize: AppSpacing.touchTarget,
                    child: _hit(
                      label: '${l10n.editorEditText}, $title',
                      onPressed: () => onText(
                        e.id,
                        page.texts[e.id] ?? content.texts[e.id] ?? '',
                        l10n.editorEditText,
                        colorable: true,
                      ),
                    ),
                  ),
                );
              default:
                break;
            }
          }
          return Stack(
            children: [
              Positioned.fill(
                child: AppSwitcher(
                  scale: false,
                  child: KeyedSubtree(
                    key: ValueKey(_styleKey(issue.pages[index])),
                    child: IssuePageView(
                      issue: drawn ?? issue,
                      pageIndex: index,
                      semanticLabel: l10n.albumPageLabel(index + 1),
                      showEditorHints: true,
                    ),
                  ),
                ),
              ),
              ...photos,
              ...texts,
              // Bir öğe seçiliyken boş yere dokunmak seçimi kaldırır.
              // İki parmakla döndürme sayfanın her yerinde çalışır.
              if (selectedSticker case final s?) ...[
                if (drawn == null && StickerGeometry.outsideSafeArea(s, format))
                  Positioned.fill(
                    key: const ValueKey('safeArea'),
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _SafeAreaPainter(
                          rect: format.safeArea,
                          scale: scale,
                          color: context.colors.accent,
                        ),
                      ),
                    ),
                  ),
                Positioned.fill(
                  key: const ValueKey('deselect'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(null),
                    onScaleStart: (d) => onTransformStart(
                      s.id,
                      d,
                      inside: _contains(
                        StickerGeometry.boxOf(s, format),
                        d.localFocalPoint / scale,
                      ),
                    ),
                    onScaleUpdate: (d) => onTransformUpdate(s.id, d, scale),
                    onScaleEnd: (_) => onTransformEnd(s.id),
                  ),
                ),
              ],
              // Katmanların kimliği sabit: hareket başında araya katman girince
              // öğenin dokunma alanı yeniden kurulmasın (hareket yarıda kesiliyordu).
              for (final sticker in page.stickers)
                KeyedSubtree(
                  key: ValueKey('sticker:${sticker.id}'),
                  child: _sticker(context, sticker, format, scale, content),
                ),
              if (drawn != null && selectedSticker != null)
                Positioned.fill(
                  key: const ValueKey('live'),
                  child: IgnorePointer(
                    child: _LiveSticker(
                      issue: issue,
                      start: selectedSticker,
                      live: live,
                      format: format,
                      content: content,
                      scale: scale,
                    ),
                  ),
                ),
              if (busy)
                const Positioned.fill(
                  child: Center(child: CircularProgressIndicator.adaptive()),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Eklenen öğe: seçili değilse dokununca seçilir; seçiliyken sürüklenir,
  /// pulun fotoğrafına ve başlığına dokunulur, şeride dokununca panel açılır.
  Widget _sticker(
    BuildContext context,
    PageSticker sticker,
    CanvasFormat format,
    double scale,
    PageContent content,
  ) {
    final l10n = AppLocalizations.of(context);
    final e = StickerGeometry.elementOf(sticker, format);
    final box = e.box;
    if (sticker.id != selected) {
      return _target(
        box: box,
        scale: scale,
        child: _hit(
          label: l10n.stickerSelect,
          onPressed: () => onSelect(sticker.id),
        ),
      );
    }
    final Widget inside;
    if (e is StampElement) {
      final layout = StampGeometry.layoutFor(
        e.styleIn(issue.pages[index].stampStyles),
        box.rect,
      );
      final key = e.captionKey;
      inside = Stack(
        children: [
          _inner(
            box,
            layout.photo,
            scale,
            _hit(
              label: l10n.cropTitle,
              onPressed: () => onPhoto(e.id, layout.photo, layout.oval),
            ),
          ),
          _inner(
            box,
            layout.captionBand,
            scale,
            _hit(
              label: l10n.editorStampCaption,
              onPressed: () => onText(
                key,
                content.texts[key] ?? '',
                l10n.editorStampCaption,
              ),
            ),
          ),
        ],
      );
    } else {
      inside = _hit(
        label: l10n.stickerEdit,
        onPressed: () => onEditSticker(sticker.id),
      );
    }
    return _target(
      box: box,
      scale: scale,
      child: Semantics(
        label: l10n.stickerSelected,
        child: GestureDetector(
          onScaleStart: (d) => onTransformStart(sticker.id, d, inside: true),
          onScaleUpdate: (d) => onTransformUpdate(sticker.id, d, scale),
          onScaleEnd: (_) => onTransformEnd(sticker.id),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            // Hareket sırasında çerçeve sürüklenen katmanla birlikte çizilir.
            decoration: drawn != null
                ? const BoxDecoration()
                : BoxDecoration(
                    border: Border.all(color: context.colors.accent, width: 2),
                  ),
            child: inside,
          ),
        ),
      ),
    );
  }

  /// [p] (mm) döndürülmüş [box]'ın içinde mi.
  static bool _contains(Box box, Offset p) {
    final a = -box.rotation * math.pi / 180;
    final dx = p.dx - box.centerX, dy = p.dy - box.centerY;
    final x = dx * math.cos(a) - dy * math.sin(a);
    final y = dx * math.sin(a) + dy * math.cos(a);
    return x.abs() <= box.w / 2 && y.abs() <= box.h / 2;
  }

  /// Öğenin kutusu ekranda, dönüşüyle. Küçük metin alanları dokunma alanı için
  /// [minSize]'a büyütülür (ortalanarak).
  Widget _target({
    required Box box,
    required double scale,
    required Widget child,
    double minSize = 0,
  }) {
    final w = math.max(box.w * scale, minSize);
    final h = math.max(box.h * scale, minSize);
    return Positioned(
      left: box.centerX * scale - w / 2,
      top: box.centerY * scale - h / 2,
      width: w,
      height: h,
      child: Transform.rotate(
        angle: box.rotation * math.pi / 180,
        child: child,
      ),
    );
  }

  /// Pulun içindeki bölüm, pul kutusuna göre.
  Widget _inner(Box box, Rect2 r, double scale, Widget child) => Positioned(
    left: (r.left - box.x) * scale,
    top: (r.top - box.y) * scale,
    width: r.width * scale,
    height: r.height * scale,
    child: child,
  );

  Widget _hit({required String label, required VoidCallback onPressed}) =>
      AppPressable(
        onPressed: onPressed,
        semanticLabel: label,
        minWidth: 0,
        scaleOnPress: false,
        focusShape: const RoundedRectangleBorder(),
        builder: (_, _) => const SizedBox.expand(),
      );
}

/// Sayfanın aç/kapa seçenekleri: şablonun anahtarları ve fotoğraflı pulların damgası.
class _PageOptions {
  const _PageOptions({
    required this.key,
    required this.value,
    required this.label,
    required this.help,
  });

  final String key;
  final bool value;
  final String Function(AppLocalizations) label;
  final String? Function(AppLocalizations) help;

  static List<_PageOptions> of(IssuePage page, Template? template) {
    if (template == null) return const [];
    final stamps = template.elements.whereType<StampElement>().toList();
    return [
      for (final e in template.toggles.entries)
        _PageOptions(
          key: e.key,
          value: page.toggles[e.key] ?? e.value,
          label: (l) => switch (e.key) {
            'ticket' => l.toggleTicket,
            _ => e.key,
          },
          help: (l) => switch (e.key) {
            'ticket' => l.toggleTicketHelp,
            _ => null,
          },
        ),
      for (final (i, s) in stamps.indexed)
        if (page.photos.containsKey(s.id) &&
            StampGeometry.hasPostmark(s.styleIn(page.stampStyles)))
          _PageOptions(
            key: s.postmarkKey,
            value: page.toggles[s.postmarkKey] ?? true,
            label: (l) => l.togglePostmark(i + 1),
            help: (_) => null,
          ),
    ];
  }
}

/// Pul tipi seçimi (karar 32): en üstte "hepsi aynı" anahtarı; açıkken tek seçim bütün
/// pullara uygulanır, kapalıyken her pul ayrı seçilir.
class _StampStylePicker extends StatelessWidget {
  const _StampStylePicker({
    required this.page,
    required this.stamps,
    required this.onChanged,
  });

  /// "Hepsi aynı" anahtarı sayfanın aç/kapa seçeneklerinde saklanır; varsayılan açık.
  static const String sameKey = 'stamps.sameStyle';

  final IssuePage page;
  final List<StampElement> stamps;
  final void Function(bool same, Map<String, String> styles) onChanged;

  static String _name(AppLocalizations l, StampStyle s) => switch (s) {
    StampStyle.classic => l.stampStyleClassic,
    StampStyle.airmail => l.stampStyleAirmail,
    StampStyle.round => l.stampStyleRound,
    StampStyle.sticker => l.stampStyleSticker,
    StampStyle.minimal => l.stampStyleMinimal,
    StampStyle.boarding => l.stampStyleBoarding,
    StampStyle.night => l.stampStyleNight,
    StampStyle.riso => l.stampStyleRiso,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final same = page.toggles[sameKey] ?? true;
    final labels = [for (final s in StampStyle.values) _name(l10n, s)];
    final current = {for (final e in stamps) e.id: e.styleIn(page.stampStyles)};

    Map<String, String> withStyle(Iterable<String> ids, StampStyle s) => {
      for (final e in stamps) e.id: current[e.id]!.name,
      for (final id in ids) id: s.name,
    };

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Text(
        text,
        style: context.text.bodySmall.copyWith(
          color: context.colors.textSecondary,
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.stampStyleTitle, style: context.text.title),
        if (stamps.length > 1)
          _ToggleRow(
            label: l10n.stampStyleSame,
            help: null,
            value: same,
            onChanged: (v) {
              AppHaptics.selection();
              // Açılınca bütün pullar ilk pulun tipine geçer.
              onChanged(
                v,
                v
                    ? withStyle(current.keys, current[stamps.first.id]!)
                    : withStyle(const [], StampStyle.classic),
              );
            },
          ),
        if (same || stamps.length == 1)
          AppChoiceChips(
            labels: labels,
            selected: current[stamps.first.id]!.index,
            onChanged: (i) =>
                onChanged(same, withStyle(current.keys, StampStyle.values[i])),
          )
        else
          for (final (n, e) in stamps.indexed) ...[
            heading(l10n.stampStyleOne(n + 1)),
            AppChoiceChips(
              labels: labels,
              selected: current[e.id]!.index,
              onChanged: (i) =>
                  onChanged(same, withStyle([e.id], StampStyle.values[i])),
            ),
          ],
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.help,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String? help;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: context.text.body),
                  if (help case final h?)
                    Text(
                      h,
                      style: context.text.bodySmall.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          AppToggle(value: value, onChanged: onChanged, semanticLabel: label),
        ],
      ),
    );
  }
}

/// Tek metin alanı ve kaydet. Boş kaydetmek alanı bilerek boş bırakır.
typedef _TextResult = ({String text, String? color});

class _TextForm extends StatefulWidget {
  const _TextForm({
    required this.initial,
    this.initialColor,
    this.colorable = false,
  });

  final String initial;

  /// Palet rengi adı; null ise şablonun rengi.
  final String? initialColor;
  final bool colorable;

  @override
  State<_TextForm> createState() => _TextFormState();
}

class _TextFormState extends State<_TextForm> {
  late final TextEditingController _text = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  late String? _color = widget.initialColor;

  void _save() =>
      Navigator.of(context)
          .pop<_TextResult>((text: _text.text.trim(), color: _color));

  Widget _colors(AppLocalizations l10n) {
    final names = [null, ...AppPalette.textChoices];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.editorTextColor, style: context.text.label),
        const SizedBox(height: AppSpacing.xs),
        AppColorSwatches(
          options: [
            for (final n in names)
              AppSwatch(
                color: n == null ? null : AppPalette.byName[n],
                label: switch (n) {
                  null => l10n.editorColorDefault,
                  'ink' => l10n.colorInk,
                  'card' => l10n.colorCard,
                  'postalRed' => l10n.colorPostalRed,
                  'postalBlue' => l10n.colorPostalBlue,
                  'kraft' => l10n.colorKraft,
                  _ => l10n.colorInkMuted,
                },
              ),
          ],
          selected: math.max(0, names.indexOf(_color)),
          onChanged: (i) => setState(() => _color = names[i]),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: l10n.editorTextLabel,
            controller: _text,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
          ),
          if (widget.colorable) ...[
            const SizedBox(height: AppSpacing.lg),
            _colors(l10n),
          ],
          const SizedBox(height: AppSpacing.xl),
          AppButton.primary(label: l10n.commonSave, onPressed: _save),
        ],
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

/// Öğe güvenli alanın dışına taşınca görünen kesik çizgi; ekrana özgü, basılmaz.
class _SafeAreaPainter extends CustomPainter {
  _SafeAreaPainter({
    required this.rect,
    required this.scale,
    required this.color,
  });

  final Rect2 rect;
  final double scale;
  final Color color;

  static const double _dash = AppSpacing.xs;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final r = Rect.fromLTRB(
      rect.left * scale,
      rect.top * scale,
      rect.right * scale,
      rect.bottom * scale,
    );
    final corners = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
    for (var i = 0; i < 4; i++) {
      final a = corners[i], b = corners[(i + 1) % 4];
      final length = (b - a).distance;
      final dir = (b - a) / length;
      for (var t = 0.0; t < length; t += _dash * 2) {
        canvas.drawLine(
          a + dir * t,
          a + dir * math.min(t + _dash, length),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SafeAreaPainter old) =>
      old.rect != rect || old.scale != scale || old.color != color;
}

/// Sürüklenen öğe: hareketin başında bir kez dizilir, sonra yalnızca ekran kartında
/// kaydırılıp döndürülür (kare başına yeniden dizme yok). Çizim, sayfadakiyle aynı
/// motor ve çizerden gelir; parmak kalkınca öğe sayfaya geri yazılır.
class _LiveSticker extends StatefulWidget {
  const _LiveSticker({
    required this.issue,
    required this.start,
    required this.live,
    required this.format,
    required this.content,
    required this.scale,
  });

  final Issue issue;
  final PageSticker start;
  final ValueListenable<PageSticker?> live;
  final CanvasFormat format;
  final PageContent content;
  final double scale;

  @override
  State<_LiveSticker> createState() => _LiveStickerState();
}

class _LiveStickerState extends State<_LiveSticker> {
  late final DrawList _list;
  late final Box _box;
  Map<String, ui.Image> _images = const {};

  @override
  void initState() {
    super.initState();
    final library = AppScope.read(context);
    final element = StickerGeometry.elementOf(widget.start, widget.format);
    _box = element.box;
    final laid = PageLayoutEngine(styles: library.catalog.styles).layout(
      Template(
        id: 'live',
        name: const LocalizedText({}),
        kind: TemplateKind.inner,
        format: widget.format,
        family: 'live',
        background: 'paper',
        elements: [element],
      ),
      widget.content,
    );
    // Saydam zemin: yalnızca öğe çizilir.
    _list = DrawList(format: laid.format, background: 0, ops: laid.ops);
    _images = loadPageImages(
      library,
      widget.issue,
      _list.flattened.whereType<ImageOp>(),
      (key, image) {
        if (mounted) setState(() => _images = {..._images, key: image});
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.scale;
    final accent = context.colors.accent;
    return ValueListenableBuilder<PageSticker?>(
      valueListenable: widget.live,
      builder: (context, live, child) {
        final now = live ?? widget.start;
        final box = StickerGeometry.boxOf(now, widget.format);
        final turn = (box.rotation - _box.rotation) * math.pi / 180;
        // Başlangıç merkezinde döndür, yeni merkeze taşı.
        final m = Matrix4.translationValues(box.centerX * k, box.centerY * k, 0)
          ..rotateZ(turn)
          ..translateByDouble(-_box.centerX * k, -_box.centerY * k, 0, 1);
        return Stack(
          children: [
            if (StickerGeometry.outsideSafeArea(now, widget.format))
              Positioned.fill(
                child: CustomPaint(
                  painter: _SafeAreaPainter(
                    rect: widget.format.safeArea,
                    scale: k,
                    color: accent,
                  ),
                ),
              ),
            Positioned.fill(
              child: Transform(transform: m, child: child),
            ),
          ],
        );
      },
      child: RepaintBoundary(
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: PagePainter(drawList: _list, images: _images),
              ),
            ),
            Positioned(
              left: _box.x * k,
              top: _box.y * k,
              width: _box.w * k,
              height: _box.h * k,
              child: Transform.rotate(
                angle: _box.rotation * math.pi / 180,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: accent, width: 2),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
