import '../../core/design_system/components/selection/app_color_swatches.dart';
import '../../core/design_system/tokens/app_palette.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_scope.dart';
import '../../core/data/issue_library.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/components/feedback/app_sheet.dart';
import '../../core/design_system/components/inputs/app_text_field.dart';
import '../../core/design_system/components/selection/app_toggle.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/geometry.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/domain/template/template.dart';
import '../../core/page_engine/page_content.dart';
import '../../core/page_engine/stamp_geometry.dart';
import '../../l10n/app_localizations.dart';
import '../shared/issue_page_view.dart';

/// Büyük sayfa: sayfalar arasında kaydırılır. Fotoğraf yuvasına dokununca fotoğraf
/// seçilir, metne dokununca düzenlenir; sayfa ayarları anahtarları açıp kapatır.
///
/// Prototip kapsamı: kırpma, sayfa ekleme/silme/sıralama yok (PRODUCT.md).
class PageEditorScreen extends StatefulWidget {
  const PageEditorScreen({
    super.key,
    required this.issueId,
    required this.initialPage,
  });

  final String issueId;
  final int initialPage;

  static Future<void> open(BuildContext context, String issueId, int page) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PageEditorScreen(issueId: issueId, initialPage: page),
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

  Issue? get _issue =>
      _library.issues.where((i) => i.id == widget.issueId).firstOrNull;

  @override
  void dispose() {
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
    _library.update(issue.copyWith(pages: pages));
  }

  Future<void> _pickPhoto(int index, String slot) async {
    if (_importing) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    setState(() => _importing = true);
    try {
      final asset = await _library.store.importPhoto(widget.issueId, file.path);
      final issue = _issue;
      if (issue == null) return;
      final pages = [...issue.pages];
      pages[index] = pages[index].copyWith(
        photos: {
          ...pages[index].photos,
          slot: PhotoFill(photoId: asset.id),
        },
      );
      _library.update(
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
          final options = _PageOptions.of(
            page,
            _library.catalog[page.templateId],
          );
          if (options.isEmpty) {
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
    final issue = AppScope.of(context).issues
        .where((i) => i.id == widget.issueId)
        .firstOrNull;
    if (issue == null) return const Scaffold(body: SizedBox.shrink());
    final total = issue.pages.length;
    final index = _current.clamp(0, total - 1);
    final page = issue.pages[index];
    final hasOptions = _PageOptions.of(
      page,
      _library.catalog[page.templateId],
    ).isNotEmpty;
    return Scaffold(
      backgroundColor: context.colors.surfaceMuted,
      body: SafeArea(
        bottom: false,
        child: Column(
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
                  Expanded(
                    child: Text(
                      l10n.editorPageOf(index + 1, total),
                      textAlign: TextAlign.center,
                      style: context.text.label.copyWith(
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ),
                  if (hasOptions)
                    AppIconButton.plain(
                      icon: AppIcons.more,
                      semanticLabel: l10n.editorPageSettings,
                      onPressed: () => _settings(index),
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
                onPageChanged: (i) {
                  AppHaptics.selection();
                  setState(() => _current = i);
                },
                itemBuilder: (context, i) => Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    AppSpacing.md,
                    AppSpacing.screenPadding,
                    MediaQuery.paddingOf(context).bottom,
                  ),
                  child: Center(
                    child: _EditablePage(
                      issue: issue,
                      index: i,
                      busy: _importing && i == index,
                      onPhoto: (slot) => _pickPhoto(i, slot),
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
          ],
        ),
      ),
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
  });

  final Issue issue;
  final int index;
  final bool busy;
  final ValueChanged<String> onPhoto;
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
      template: template,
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
                          ? l10n.editorReplacePhoto
                          : l10n.editorChoosePhoto,
                      onPressed: () => onPhoto(e.id),
                    ),
                  ),
                );
              case StampElement():
                final layout = StampGeometry.layout(e.box.rect);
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
                                ? l10n.editorReplacePhoto
                                : l10n.editorChoosePhoto,
                            onPressed: () => onPhoto(e.id),
                          ),
                        ),
                        _inner(
                          e.box,
                          layout.captionBand,
                          scale,
                          _hit(
                            label: l10n.editorStampCaption,
                            onPressed: () => onText(
                              e.captionKey,
                              content.texts[e.captionKey] ?? '',
                              l10n.editorStampCaption,
                            ),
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
                child: IssuePageView(
                  issue: issue,
                  pageIndex: index,
                  semanticLabel: l10n.albumPageLabel(index + 1),
                  showEditorHints: true,
                ),
              ),
              ...photos,
              ...texts,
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
        if (page.photos.containsKey(s.id))
          _PageOptions(
            key: s.postmarkKey,
            value: page.toggles[s.postmarkKey] ?? true,
            label: (l) => l.togglePostmark(i + 1),
            help: (_) => null,
          ),
    ];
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
