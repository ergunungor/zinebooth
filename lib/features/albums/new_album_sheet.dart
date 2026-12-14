import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/feedback/app_sheet.dart';
import '../../core/design_system/components/inputs/app_text_field.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_radius.dart';
import '../../core/domain/canvas_format.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/domain/template/album_theme.dart';
import '../shared/issue_page_view.dart';
import '../../l10n/app_localizations.dart';

/// Yeni albüm akışı: ad sorulur, albüm oluşturulur (PRODUCT.md §4).
///
/// Form beklemeden açılır; sayı numarası bellekteki listeden gelir. Oluşan albümü,
/// vazgeçilirse ya da kaydedilemezse null döner. Kayıt hatasını kütüphane bildirir,
/// uyarıyı sekme kabuğu gösterir.
Future<Issue?> createAlbum(BuildContext context) async {
  final library = AppScope.read(context);
  final choice = await NewAlbumSheet.show(
    context,
    number: library.nextIssueNumber,
  );
  if (choice == null || !context.mounted) return null;
  // Albüm dili, oluşturulduğu andaki arayüz dili (damga ve otomatik metinler).
  final language = Localizations.localeOf(context).languageCode;
  try {
    final issue = await library.create(
      title: choice.title,
      languageCode: language,
      themeId: choice.themeId,
    );
    AppHaptics.success();
    return issue;
  } catch (_) {
    AppHaptics.error();
    return null;
  }
}

/// Yeni albüm formunun sonucu.
typedef NewAlbumChoice = ({String title, String themeId});

/// Yeni albüm: ad ve tema (karar 22); sayı numarası otomatik.
abstract final class NewAlbumSheet {
  /// Girilen adı ve seçilen temayı döner; vazgeçilirse null.
  static Future<NewAlbumChoice?> show(
    BuildContext context, {
    required int number,
  }) {
    return AppSheet.show<NewAlbumChoice>(
      context,
      title: AppLocalizations.of(context).newAlbum,
      builder: (_) => _NewAlbumForm(number: number),
    );
  }
}

class _NewAlbumForm extends StatefulWidget {
  const _NewAlbumForm({required this.number});

  final int number;

  @override
  State<_NewAlbumForm> createState() => _NewAlbumFormState();
}

class _NewAlbumFormState extends State<_NewAlbumForm> {
  final TextEditingController _name = TextEditingController();
  String? _themeId;

  bool get _valid => _name.text.trim().isNotEmpty;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // İlk seçilebilir tema seçili gelir (index.json sırası).
    _themeId ??= AppScope.read(context).catalog.themes
        .where((t) => t.available)
        .firstOrNull
        ?.id;
  }

  void _submit() {
    if (!_valid) return;
    Navigator.of(context).pop((
      title: _name.text.trim(),
      themeId: _themeId ?? AlbumTheme.classicId,
    ));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Klavye açıkken buton görünür kalsın.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: l10n.newIssueNameLabel,
            hintText: l10n.newIssueNameHint,
            helperText: l10n.newIssueNameHelper(
              widget.number.toString().padLeft(2, '0'),
            ),
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            l10n.newAlbumTheme,
            style: context.text.label.copyWith(
              color: context.colors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          _ThemePicker(
            title: _name.text.trim(),
            number: widget.number,
            selected: _themeId,
            onSelected: (id) => setState(() => _themeId = id),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton.primary(
            label: l10n.newIssueCreate,
            onPressed: _valid ? _submit : null,
          ),
        ],
      ),
    );
  }
}

/// Temalar yan yana, kapaklarıyla. Kapak, yazılan adla canlı çizilir. Hazır olmayan
/// temalar "Yakında" der ve seçilemez.
class _ThemePicker extends StatelessWidget {
  const _ThemePicker({
    required this.title,
    required this.number,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final int number;
  final String? selected;
  final ValueChanged<String> onSelected;

  /// Tema kartının genişliği; kapak A5 oranında.
  static const double _cardWidth = 104;

  @override
  Widget build(BuildContext context) {
    final themes = AppScope.read(context).catalog.themes;
    // Yükseklik içerikten gelir: büyük metin boyutunda ad iki satıra taşabilir.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          for (final theme in themes)
            SizedBox(
              width: _cardWidth,
              child: _ThemeCard(
                theme: theme,
                title: title,
                number: number,
                selected: theme.id == selected,
                onSelected: onSelected,
              ),
            ),
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.theme,
    required this.title,
    required this.number,
    required this.selected,
    required this.onSelected,
  });

  final AlbumTheme theme;
  final String title;
  final int number;
  final bool selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final language = Localizations.localeOf(context).languageCode;
    final name = theme.name.resolve(language);
    final cover = theme.available ? theme.startPages.first : null;
    return AppPressable(
      onPressed: theme.available ? () => onSelected(theme.id) : null,
      semanticLabel: theme.available ? name : '$name, ${l10n.commonSoon}',
      semanticHint: theme.description.resolve(language),
      semanticSelected: selected,
      minWidth: 0,
      focusShape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
      ),
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              border: Border.all(
                color: selected ? c.textPrimary : c.border,
                width: selected ? AppSpacing.xxs / 2 : 1,
              ),
            ),
            child: ExcludeSemantics(
              child: cover == null
                  ? AspectRatio(
                      aspectRatio:
                          CanvasFormat.a5.width / CanvasFormat.a5.height,
                      child: ColoredBox(
                        color: c.surfaceMuted,
                        child: Center(
                          child: Text(
                            l10n.commonSoon,
                            style: context.text.caption.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    )
                  : IssuePageView(
                      issue: _preview(cover, language),
                      pageIndex: 0,
                      semanticLabel: name,
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ExcludeSemantics(
            child: Text(
              name,
              style: context.text.bodySmall.copyWith(
                color: theme.available ? c.textPrimary : c.textSecondary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  /// Kapak önizlemesi için bellekte bir albüm; kaydedilmez. Sayı ve tarih,
  /// oluşturulacak albümünkiyle aynıdır.
  Issue _preview(String coverTemplate, String language) {
    final now = DateTime.now().toUtc();
    return Issue(
      id: 'preview-${theme.id}',
      title: title,
      number: number,
      languageCode: language,
      createdAt: now,
      updatedAt: now,
      themeId: theme.id,
      pages: [IssuePage(id: 'cover', templateId: coverTemplate)],
    );
  }
}
