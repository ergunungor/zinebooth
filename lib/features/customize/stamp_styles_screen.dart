import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design_system/tokens/app_motion.dart';
import '../../core/design_system/components/motion/app_switcher.dart';
import '../../core/design_system/components/motion/app_stagger_in.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/components/feedback/app_sheet.dart';
import '../../core/design_system/components/inputs/app_text_field.dart';
import '../../core/design_system/components/selection/app_choice_chips.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_radius.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/canvas_format.dart';
import '../../core/data/issue_library.dart';
import '../../core/domain/geometry.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/domain/localized_text.dart';
import '../../core/domain/template/page_style.dart';
import '../../core/domain/template/template.dart';
import '../../core/page_engine/draw_list.dart';
import '../../core/page_engine/page_content.dart';
import '../../core/page_engine/page_layout.dart';
import '../../core/page_engine/page_painter.dart';
import '../../l10n/app_localizations.dart';
import '../shared/issue_page_view.dart';
import 'stamp_sheet_screen.dart';

/// Özelleştir > Pul stilleri: pul tabakaları (karar 33) ve sekiz tipin önizlemesi
/// (karar 32). Dokunulan tip yeni albüm ve tabakaların varsayılanı olur.
class StampStylesScreen extends StatelessWidget {
  const StampStylesScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const StampStylesScreen()));

  static String name(AppLocalizations l, StampStyle s) => switch (s) {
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
    final library = AppScope.of(context);
    final c = context.colors;
    final selected = library.defaultStampStyle;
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
                ],
              ),
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenPadding,
                    ),
                    sliver: SliverList.list(
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            l10n.customizeStamps,
                            style: context.text.h1,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.stampStylesBody,
                          style: context.text.body.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.sheetsTitle,
                                style: context.text.title,
                              ),
                            ),
                            AppButton.secondary(
                              label: l10n.sheetNew,
                              icon: AppIcons.plus,
                              size: AppButtonSize.small,
                              fullWidth: false,
                              onPressed: () => _NewSheet.show(context),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        if (library.sheets.isEmpty)
                          Text(
                            l10n.sheetsEmpty,
                            style: context.text.bodySmall.copyWith(
                              color: c.textSecondary,
                            ),
                          )
                        else
                          for (final (i, sheet) in library.sheets.indexed)
                            AppStaggerIn(
                              key: ValueKey(sheet.id),
                              index: i,
                              child: _SheetCard(sheet: sheet),
                            ),
                        const SizedBox(height: AppSpacing.xl),
                        Text(l10n.sheetDefaultStyle, style: context.text.title),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      0,
                      AppSpacing.screenPadding,
                      AppSpacing.lg,
                    ),
                    sliver: SliverGrid.count(
                      crossAxisCount: 2,
                      mainAxisSpacing: AppSpacing.md,
                      crossAxisSpacing: AppSpacing.md,
                      childAspectRatio: 0.66,
                      children: [
                        for (final s in StampStyle.values)
                          _StyleTile(
                            style: s,
                            selected: s == selected,
                            onPressed: () {
                              AppHaptics.selection();
                              library.setDefaultStampStyle(s);
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StyleTile extends StatelessWidget {
  const _StyleTile({
    required this.style,
    required this.selected,
    required this.onPressed,
  });

  final StampStyle style;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final label = StampStylesScreen.name(l10n, style);
    return AppPressable(
      semanticLabel: label,
      semanticSelected: selected,
      onPressed: onPressed,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: context.motion.fast,
              curve: AppMotion.move,
              decoration: AppRadius.decoration(
                radius: AppRadius.lg,
                color: c.surfaceMuted,
                side: BorderSide(
                  color: selected ? c.textPrimary : c.border,
                  width: selected ? 2 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: CustomPaint(
                  painter: _StampPreviewPainter(
                    style: style,
                    languageCode: Localizations.localeOf(context).languageCode,
                    styles: AppScope.of(context).catalog.styles,
                    l10n: l10n,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ExcludeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: context.text.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AppSwitcher(
                  child: selected
                      ? Icon(
                          key: const ValueKey(true),
                          AppIcons.check,
                          size: AppIconSize.s20,
                          color: c.brandText,
                        )
                      : const SizedBox(key: ValueKey(false)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tek pulu sayfa motoruyla çizer: önizleme ile baskı aynı koddan gelir.
class _StampPreviewPainter extends CustomPainter {
  _StampPreviewPainter({
    required this.style,
    required this.languageCode,
    required this.styles,
    required this.l10n,
  });

  final StampStyle style;
  final String languageCode;
  final PageStyleSheet styles;
  final AppLocalizations l10n;

  static const Box _box = Box(x: 20, y: 20, w: 58, h: 72);
  static const double _pad = 7;

  DrawList _drawList() {
    const template = Template(
      id: 'preview',
      name: LocalizedText({}),
      kind: TemplateKind.inner,
      format: CanvasFormat.a5,
      family: 'stamps',
      background: 'paper',
      elements: [StampElement(id: 's', box: _box)],
    );
    final strings = PageStrings(languageCode);
    final date = DateTime(2026, 2, 14);
    final content = PageContent(
      languageCode: languageCode,
      stampStyles: {'s': style},
      texts: {
        StampElement.parAvionKey: strings.stampParAvion,
        StampElement.fromLabelKey: strings.stampFrom,
        StampElement.toLabelKey: strings.stampTo,
        's.caption': l10n.stampPreviewCaption,
        's.number': strings.stampNumber(24),
        's.city': l10n.stampPreviewCity,
        's.day': '${date.day}',
        's.month': strings.month(date),
        's.year': '${date.year}',
      },
      postmarks: {
        's': PostmarkText(
          city: l10n.stampPreviewCity,
          date: strings.postmarkDate(date),
        ),
      },
    );
    return PageLayoutEngine(styles: styles).layout(template, content);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final list = _drawList();
    final r = _box.rect;
    // Pul kutusu (+ pay) karoya sığar ve ortalanır.
    final k = (size.width / (r.width + 2 * _pad))
        .clamp(0.0, size.height / (r.height + 2 * _pad))
        .toDouble();
    canvas
      ..save()
      ..translate(
        size.width / 2 - (r.left + r.width / 2) * k,
        size.height / 2 - (r.top + r.height / 2) * k,
      );
    PagePainter(
      drawList: list,
      images: const {},
      showEditorHints: true,
    ).paint(canvas, Size(list.format.width * k, list.format.height * k));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StampPreviewPainter old) =>
      old.style != style || old.languageCode != languageCode;
}

/// Pul tipleri yatay şerit halinde, her biri önizlemesiyle; dokunulan seçilir.
/// [painter] her tipin nasıl görüneceğini çizer (örnek pul ya da kullanıcının pulu).
class StampStyleStrip extends StatelessWidget {
  const StampStyleStrip({
    super.key,
    required this.selected,
    required this.onChanged,
    required this.painter,
  });

  final StampStyle selected;
  final ValueChanged<StampStyle> onChanged;
  final CustomPainter Function(StampStyle style) painter;

  /// Karo genişliği; yükseklik pul oranından gelir.
  static const double tileWidth = AppSpacing.giant + AppSpacing.xl;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final box = _StampPreviewPainter._box;
    final tileHeight = tileWidth * box.h / box.w;
    final labelHeight = AppSpacing.touchTarget;
    return SizedBox(
      height: tileHeight + labelHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: StampStyle.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
        itemBuilder: (context, i) {
          final style = StampStyle.values[i];
          final on = style == selected;
          final label = StampStylesScreen.name(l10n, style);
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
                        radius: AppRadius.md,
                        side: BorderSide(
                          color: on ? c.textPrimary : c.border,
                          width: on ? 2 : 1,
                        ),
                      ),
                      child: DecoratedBox(
                        decoration: AppRadius.decoration(
                          radius: AppRadius.md,
                          color: c.surfaceMuted,
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: CustomPaint(
                            painter: painter(style),
                            size: Size.infinite,
                          ),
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

  /// Örnek fotoğrafsız pul (yeni tabaka, varsayılan tip).
  static CustomPainter sample(BuildContext context, StampStyle style) =>
      _StampPreviewPainter(
        style: style,
        languageCode: Localizations.localeOf(context).languageCode,
        styles: AppScope.read(context).catalog.styles,
        l10n: AppLocalizations.of(context),
      );
}

/// Yeni tabaka: ad, pul tipi ve boyut. Seçilince tabaka açılır ve fotoğraf seçici gelir.
class _NewSheet extends StatefulWidget {
  const _NewSheet({required this.initialStyle});

  final StampStyle initialStyle;

  static Future<void> show(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final library = AppScope.read(context);
    final choice = await AppSheet.show<(String, StampStyle, String)>(
      context,
      title: l10n.sheetNew,
      builder: (_) => _NewSheet(initialStyle: library.defaultStampStyle),
    );
    if (choice == null || !context.mounted) return;
    final (title, style, template) = choice;
    final sheet = await library.createSheet(
      title: title.trim().isEmpty
          ? l10n.sheetDefaultName(library.sheets.length + 1)
          : title,
      languageCode: Localizations.localeOf(context).languageCode,
      templateId: template,
      style: style,
    );
    if (!context.mounted) return;
    await StampSheetScreen.open(context, sheet.id, pickOnOpen: true);
  }

  @override
  State<_NewSheet> createState() => _NewSheetState();
}

class _NewSheetState extends State<_NewSheet> {
  final TextEditingController _name = TextEditingController();
  late StampStyle _style = widget.initialStyle;
  int _size = 1;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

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
        AppTextField(
          label: l10n.sheetNameLabel,
          hintText: l10n.sheetNameHint,
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: AppSpacing.md),
        heading(l10n.stampStyleTitle),
        StampStyleStrip(
          selected: _style,
          onChanged: (s) => setState(() => _style = s),
          painter: (s) => StampStyleStrip.sample(context, s),
        ),
        const SizedBox(height: AppSpacing.md),
        heading(l10n.sheetSize),
        AppChoiceChips(
          labels: [
            l10n.sheetSizeSmall,
            l10n.sheetSizeMedium,
            l10n.sheetSizeLarge,
          ],
          selected: _size,
          onChanged: (i) => setState(() => _size = i),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton.primary(
          label: l10n.sheetChoosePhotos,
          onPressed: () => Navigator.of(context)
              .pop((_name.text, _style, IssueLibrary.sheetTemplates[_size])),
        ),
      ],
    );
  }
}

/// Kayıtlı tabaka: ilk sayfanın küçük görüntüsü, ad ve pul sayısı.
class _SheetCard extends StatelessWidget {
  const _SheetCard({required this.sheet});

  final Issue sheet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    return AppPressable(
      semanticLabel: '${sheet.title}, ${StampSheetScreen.meta(l10n, sheet)}',
      onPressed: () => StampSheetScreen.open(context, sheet.id),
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
                      StampSheetScreen.meta(l10n, sheet),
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
