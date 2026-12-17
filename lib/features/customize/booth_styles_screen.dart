import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design_system/tokens/app_motion.dart';
import '../../core/design_system/components/motion/app_stagger_in.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/components/feedback/app_swipe_to_delete.dart';
import '../../core/design_system/components/feedback/app_sheet.dart';
import '../../core/design_system/components/inputs/app_text_field.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_radius.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/canvas_format.dart';
import '../../core/domain/geometry.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/domain/localized_text.dart';
import '../../core/domain/template/page_style.dart';
import '../../core/domain/template/template.dart';
import '../../core/page_engine/draw_list.dart';
import '../../core/page_engine/page_content.dart';
import '../../core/page_engine/page_layout.dart';
import '../../core/page_engine/page_painter.dart';
import '../../core/page_engine/stamp_geometry.dart';
import '../../l10n/app_localizations.dart';
import '../shared/delete_with_undo.dart';
import '../shared/issue_page_view.dart';
import 'booth_sheet_screen.dart';
import '../boards/boards_screen.dart';
import '../shared/selection_actions.dart';
import '../shared/selection_mode.dart';

/// Özelleştir > Photobooth stilleri (karar 34): şerit tabakaları ve on bir stilin
/// önizlemesi. Seçilen stil yeni tabakaların varsayılanı olur.
class BoothStylesScreen extends StatelessWidget {
  const BoothStylesScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const BoothStylesScreen()));

  static String name(AppLocalizations l, BoothStyle s) => switch (s) {
    BoothStyle.classic => l.boothStyleClassic,
    BoothStyle.booth => l.boothStyleBooth,
    BoothStyle.film => l.boothStyleFilm,
    BoothStyle.ticket => l.boothStyleTicket,
    BoothStyle.pop => l.boothStylePop,
    BoothStyle.night => l.boothStyleNight,
    BoothStyle.instant => l.boothStyleInstant,
    BoothStyle.riso => l.boothStyleRiso,
    BoothStyle.newspaper => l.boothStyleNewspaper,
    BoothStyle.airmail => l.boothStyleAirmail,
    BoothStyle.sparkle => l.boothStyleSparkle,
  };

  @override
  Widget build(BuildContext context) =>
      SelectionHost(child: Builder(builder: _body));

  Widget _body(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.of(context);
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SelectionHeader(
              normal: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Row(
                  children: [
                    AppIconButton.plain(
                      icon: AppIcons.back,
                      semanticLabel: l10n.commonBack,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
              ),
              onShare: (context, ids) => SelectionActions.shareSheets(
                context,
                SelectionActions.picked(library.boothSheets, ids),
              ),
              onDelete: (context, ids) => SelectionActions.delete(
                context,
                SelectionActions.picked(library.boothSheets, ids),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  0,
                  AppSpacing.screenPadding,
                  AppSpacing.lg,
                ),
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.customizePhotobooth,
                      style: context.text.h1,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.boothStylesBody,
                    style: context.text.body.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton.secondary(
                    label: l10n.boothSingle,
                    icon: AppIcons.image,
                    onPressed: () =>
                        NewBoard.show(context, kind: StickerKind.booth),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    l10n.boothSingleBody,
                    style: context.text.caption.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.boothSheetsTitle,
                          style: context.text.title,
                        ),
                      ),
                      AppButton.secondary(
                        label: l10n.sheetNew,
                        icon: AppIcons.plus,
                        size: AppButtonSize.small,
                        fullWidth: false,
                        onPressed: () => _NewBoothSheet.show(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (library.boothSheets.isEmpty)
                    Text(
                      l10n.boothSheetsEmpty,
                      style: context.text.bodySmall.copyWith(
                        color: c.textSecondary,
                      ),
                    )
                  else
                    for (final (i, sheet) in library.boothSheets.indexed)
                      AppStaggerIn(
                        key: ValueKey(sheet.id),
                        index: i,
                        child: AppSwipeToDelete(
                          enabled: !SelectionHost.of(context).active,
                          key: ValueKey('swipe-${sheet.id}'),
                          label: l10n.sheetDeleteTitle,
                          confirm: () => AppSwipeToDelete.confirmSheet(
                            context,
                            title: l10n.sheetDeleteTitle,
                            body: l10n.sheetDeleteBody(sheet.title),
                            cancelLabel: l10n.commonCancel,
                          ),
                          onDelete: () => deleteWithUndo(context, sheet),
                          child: SelectableRow(
                            id: sheet.id,
                            label: sheet.title,
                            child: _BoothSheetCard(sheet: sheet),
                          ),
                        ),
                      ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Photobooth stilleri yatay sıra halinde, her biri önizlemesiyle; dokunulan seçilir.
/// [painter] her stilin nasıl görüneceğini çizer (örnek şerit ya da kullanıcının şeridi).
class BoothStyleStrip extends StatelessWidget {
  const BoothStyleStrip({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.painter,
  });

  final BoothStyle selected;
  final ValueChanged<BoothStyle> onChanged;
  final CustomPainter Function(BoothStyle style) painter;

  /// Karo genişliği; yükseklik şerit oranından gelir.
  static const double tileWidth = AppSpacing.giant;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final box = _BoothPreviewPainter._box;
    final tileHeight = tileWidth * box.h / box.w;
    return SizedBox(
      height: tileHeight + AppSpacing.touchTarget,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: BoothStyle.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, i) {
          final style = BoothStyle.values[i];
          final on = style == selected;
          final label = BoothStylesScreen.name(l10n, style);
          return AppPressable(
            semanticLabel: label,
            semanticSelected: on,
            minWidth: 0,
            onPressed: () {
              AppHaptics.selection();
              onChanged(style);
            },
            builder: (context, _) => SizedBox(
              width: tileWidth,
              child: Column(
                children: [
                  SizedBox(
                    height: tileHeight,
                    child: AnimatedContainer(
                      duration: context.motion.fast,
                      curve: AppMotion.move,
                      foregroundDecoration: AppRadius.decoration(
                        radius: AppRadius.sm,
                        side: BorderSide(
                          color: on ? c.textPrimary : c.border,
                          width: on ? 2 : 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: CustomPaint(
                          painter: painter(style),
                          size: Size.infinite,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: ExcludeSemantics(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.caption.copyWith(
                            color: on ? c.textPrimary : c.textSecondary,
                            fontWeight: on ? FontWeight.w600 : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Fotoğrafsız örnek şerit (yeni tabaka, varsayılan stil).
  static CustomPainter sample(BuildContext context, BoothStyle style) =>
      _BoothPreviewPainter(
        style: style,
        languageCode: Localizations.localeOf(context).languageCode,
        styles: AppScope.read(context).catalog.styles,
        caption: AppLocalizations.of(context).stampPreviewCaption,
        city: AppLocalizations.of(context).stampPreviewCity,
      );
}

/// Tek şeridi sayfa motoruyla çizer: önizleme ile baskı aynı koddan gelir. Kareler
/// editör ipucu olarak boş görünür.
class _BoothPreviewPainter extends CustomPainter {
  _BoothPreviewPainter({
    required this.style,
    required this.languageCode,
    required this.styles,
    required this.caption,
    required this.city,
  });

  final BoothStyle style;
  final String languageCode;
  final PageStyleSheet styles;
  final String caption;
  final String city;

  static const Box _box = Box(x: 20, y: 20, w: 34, h: 133);

  DrawList _drawList() {
    const e = BoothElement(id: 'b', box: _box);
    const template = Template(
      id: 'preview',
      name: LocalizedText({}),
      kind: TemplateKind.inner,
      format: CanvasFormat.a4,
      family: 'sheet',
      background: 'white',
      elements: [e],
    );
    final strings = PageStrings(languageCode);
    final date = DateTime(2026, 2, 14);
    final content = PageContent(
      languageCode: languageCode,
      boothStyles: {'b': style},
      texts: {
        e.ticketKey: strings.boothTicket(e.frames),
        BoothElement.mastheadKey: strings.boothMasthead,
        StampElement.parAvionKey: strings.stampParAvion,
        e.captionKey: caption,
        e.cityKey: city,
        e.numberKey: strings.stampNumber(24),
        e.dayKey: '${date.day}',
        e.monthNumberKey: '${date.month}',
        e.monthKey: strings.month(date),
        e.monthShortKey: strings.monthShort(date),
        e.yearKey: '${date.year}',
      },
    );
    return PageLayoutEngine(styles: styles).layout(template, content);
  }

  @override
  void paint(Canvas canvas, Size size) {
    BoxZoomPainter.paintZoomed(canvas, size, _drawList(), _box.rect, const {});
  }

  @override
  bool shouldRepaint(_BoothPreviewPainter old) =>
      old.style != style || old.languageCode != languageCode;
}

/// Çizim listesini [box] alanına yakınlaşarak çizer (kesim çizgisi için pay bırakır).
class BoxZoomPainter extends CustomPainter {
  BoxZoomPainter({required this.list, required this.box, required this.images});

  final DrawList? list;
  final Rect2 box;
  final Map<String, ui.Image> images;

  static const double _pad = StampGeometry.cutGap;

  static void paintZoomed(
    Canvas canvas,
    Size size,
    DrawList list,
    Rect2 box,
    Map<String, ui.Image> images,
  ) {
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
      showEditorHints: true,
    ).paint(canvas, Size(list.format.width * k, list.format.height * k));
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final list = this.list;
    if (list != null) paintZoomed(canvas, size, list, box, images);
  }

  @override
  bool shouldRepaint(BoxZoomPainter old) =>
      !identical(old.list, list) || !identical(old.images, images);
}

/// Yeni şerit tabakası: ad ve stil. Seçilince tabaka açılır ve fotoğraf seçici gelir.
class _NewBoothSheet extends StatefulWidget {
  const _NewBoothSheet({required this.initialStyle});

  final BoothStyle initialStyle;

  static Future<void> show(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final choice = await AppSheet.show<(String, BoothStyle)>(
      context,
      title: l10n.sheetNew,
      builder: (_) => _NewBoothSheet(initialStyle: library.defaultBoothStyle),
    );
    if (choice == null || !context.mounted) return;
    final (title, style) = choice;
    final sheet = await library.createBoothSheet(
      title: title.trim().isEmpty
          ? l10n.boothSheetDefaultName(library.boothSheets.length + 1)
          : title,
      languageCode: Localizations.localeOf(context).languageCode,
      style: style,
    );
    // Son seçilen stil, eklenen şeritlerin ve yeni tabakaların başlangıcı olur.
    library.setDefaultBoothStyle(style);
    if (!context.mounted) return;
    await BoothSheetScreen.open(context, sheet.id, pickOnOpen: true);
  }

  @override
  State<_NewBoothSheet> createState() => _NewBoothSheetState();
}

class _NewBoothSheetState extends State<_NewBoothSheet> {
  final TextEditingController _name = TextEditingController();
  late BoothStyle _style = widget.initialStyle;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: l10n.sheetNameLabel,
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
          child: Text(
            l10n.boothStyleTitle,
            style: context.text.bodySmall.copyWith(color: c.textSecondary),
          ),
        ),
        BoothStyleStrip(
          selected: _style,
          onChanged: (s) => setState(() => _style = s),
          painter: (s) => BoothStyleStrip.sample(context, s),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton.primary(
          label: l10n.sheetChoosePhotos,
          onPressed: () => Navigator.of(context).pop((_name.text, _style)),
        ),
      ],
    );
  }
}

/// Kayıtlı şerit tabakası: ilk sayfanın küçük görüntüsü, ad ve şerit sayısı.
class _BoothSheetCard extends StatelessWidget {
  const _BoothSheetCard({required this.sheet});

  final Issue sheet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final meta = BoothSheetScreen.meta(l10n, sheet);
    return AppPressable(
      semanticLabel: '${sheet.title}, $meta',
      onPressed: () => BoothSheetScreen.open(context, sheet.id),
      builder: (context, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          children: [
            SizedBox(
              width: AppSpacing.huge,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(border: Border.all(color: c.border)),
                child: ExcludeSemantics(
                  child: IssuePageView(
                    issue: sheet,
                    pageIndex: 0,
                    semanticLabel: sheet.title,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(sheet.title, style: context.text.title),
                    Text(
                      meta,
                      style: context.text.bodySmall.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Icon(
              AppIcons.chevronRight,
              size: AppIconSize.s20,
              color: c.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
