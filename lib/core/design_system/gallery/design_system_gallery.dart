import 'package:flutter/material.dart';

import '../components/buttons/app_button.dart';
import '../components/buttons/app_icon_button.dart';
import '../components/feedback/app_sheet.dart';
import '../components/inputs/app_text_field.dart';
import '../components/selection/app_toggle.dart';
import '../foundations/app_icons.dart';
import '../foundations/context_extensions.dart';
import '../foundations/text_case.dart';
import '../tokens/app_palette.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

/// Tasarım sistemi galerisi. **Yalnızca geliştirme sürümünde** açılır (ana ekrandaki ⓘ).
///
/// Kullanıcıya görünmediği için metinler localization'dan gelmez: token adları ve Türkçe
/// karakter deneme cümleleri.
class DesignSystemGallery extends StatefulWidget {
  const DesignSystemGallery({super.key});

  @override
  State<DesignSystemGallery> createState() => _DesignSystemGalleryState();
}

class _DesignSystemGalleryState extends State<DesignSystemGallery> {
  /// Tüm Türkçe harfleri içeren deneme cümlesi.
  static const String _pangram = 'Pijamalı hasta yağız şoföre çabucak güvendi.';
  static const String _letters = 'çğıiöşü ÇĞIİÖŞÜ';
  static const List<String> _cities = ['istanbul', 'izmir', 'lizbon', 'ığdır'];

  bool _toggle = true;
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenPadding,
            vertical: AppSpacing.md,
          ),
          children: [
            Row(
              children: [
                AppIconButton.plain(
                  icon: AppIcons.back,
                  semanticLabel: 'Geri',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            Text(
              'Tasarım sistemi',
              style: t.display.copyWith(color: c.textPrimary),
            ),
            _section(context, 'Baskı paleti'),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final e in AppPalette.byName.entries)
                  _Swatch(name: e.key, color: e.value),
              ],
            ),
            _section(context, 'Tipografi'),
            for (final (name, style) in _styles(t)) ...[
              Text(name, style: t.caption.copyWith(color: c.textSecondary)),
              Text(_pangram, style: style.copyWith(color: c.textPrimary)),
              const SizedBox(height: AppSpacing.sm),
            ],
            Text(
              'Instrument Serif italik',
              style: t.caption.copyWith(color: c.textSecondary),
            ),
            Text(
              _pangram,
              style: t.h1.copyWith(
                color: c.textPrimary,
                fontStyle: FontStyle.italic,
              ),
            ),
            _section(context, 'Türkçe karakterler'),
            for (final (name, style) in _styles(t))
              Text(
                '$name  $_letters',
                style: style.copyWith(
                  color: c.textPrimary,
                  fontSize: t.body.fontSize,
                  height: t.body.height,
                ),
              ),
            _section(context, 'Büyük harf (AppTextCase)'),
            for (final city in _cities)
              Text(
                '$city → tr: ${AppTextCase.upper(city, const Locale('tr'))}'
                '  en: ${AppTextCase.upper(city, const Locale('en'))}',
                style: t.body.copyWith(color: c.textPrimary),
              ),
            Text(
              AppTextCase.upper('kenar', const Locale('tr')),
              style: t.overline.copyWith(color: c.textSecondary),
            ),
            _section(context, 'Butonlar'),
            AppButton.primary(
              label: 'Albüme ekle',
              isLoading: _loading,
              onPressed: () => setState(() => _loading = !_loading),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton.secondary(label: 'Görseli kaydet', onPressed: () {}),
            const SizedBox(height: AppSpacing.sm),
            AppButton.inverse(
              label: 'Haber ver',
              icon: AppIcons.printer,
              onPressed: () {},
            ),
            const SizedBox(height: AppSpacing.sm),
            const AppButton.primary(label: 'Pasif', onPressed: null),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                AppButton.tertiary(
                  label: 'Fotoğrafı değiştir',
                  onPressed: () {},
                ),
                AppButton.destructive(label: 'Sayfayı sil', onPressed: () {}),
                AppButton.primary(
                  label: 'Küçük',
                  size: AppButtonSize.small,
                  onPressed: () {},
                ),
                AppButton.inverse(
                  label: 'Orta',
                  size: AppButtonSize.medium,
                  onPressed: () {},
                ),
              ],
            ),
            _section(context, 'İkon butonlar'),
            Row(
              children: [
                AppIconButton.plain(
                  icon: AppIcons.share,
                  semanticLabel: 'Paylaş',
                  onPressed: () {},
                ),
                AppIconButton.soft(
                  icon: AppIcons.plus,
                  semanticLabel: 'Ekle',
                  onPressed: () {},
                ),
                ColoredBox(
                  color: AppPalette.postalBlue,
                  child: AppIconButton.media(
                    icon: AppIcons.edit,
                    semanticLabel: 'Düzenle',
                    onPressed: () {},
                  ),
                ),
                const AppIconButton.soft(
                  icon: AppIcons.trash,
                  semanticLabel: 'Sil',
                  onPressed: null,
                ),
              ],
            ),
            _section(context, 'İkonlar'),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final icon in _icons)
                  Icon(icon, size: AppIconSize.s24, color: c.textPrimary),
              ],
            ),
            _section(context, 'Toggle'),
            Row(
              children: [
                Expanded(
                  child: Text(
                    AppTextCase.upper('posta damgası', const Locale('tr')),
                    style: t.overline.copyWith(color: c.textSecondary),
                  ),
                ),
                AppToggle(
                  value: _toggle,
                  semanticLabel: 'Posta damgası',
                  onChanged: (v) => setState(() => _toggle = v),
                ),
              ],
            ),
            _section(context, 'Metin alanı'),
            const AppTextField(label: 'Başlık', hintText: 'Moda gün batımı'),
            const SizedBox(height: AppSpacing.md),
            const AppTextField(label: 'Şehir', errorText: 'Şehir adı çok uzun'),
            _section(context, 'Sheet'),
            AppButton.secondary(
              label: 'Sheet aç',
              onPressed: () => AppSheet.show<void>(
                context,
                title: 'Şablon seç',
                builder: (_) => Text(
                  _pangram,
                  style: t.body.copyWith(color: c.textPrimary),
                ),
                footer: AppButton.primary(
                  label: 'Sayfa ekle',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            _section(context, 'Not'),
            Text(
              'kasım, şimdiye kadar',
              style: t.hand.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: AppSpacing.giant),
          ],
        ),
      ),
    );
  }

  static const List<IconData> _icons = [
    AppIcons.back,
    AppIcons.chevronRight,
    AppIcons.close,
    AppIcons.check,
    AppIcons.plus,
    AppIcons.minus,
    AppIcons.more,
    AppIcons.search,
    AppIcons.share,
    AppIcons.edit,
    AppIcons.copy,
    AppIcons.trash,
    AppIcons.camera,
    AppIcons.image,
    AppIcons.images,
    AppIcons.text,
    AppIcons.pdf,
    AppIcons.printer,
    AppIcons.issue,
    AppIcons.warning,
    AppIcons.info,
  ];

  List<(String, TextStyle)> _styles(AppTypography t) => [
    ('display · Instrument Serif', t.display),
    ('h1 · Instrument Serif', t.h1),
    ('h2 · Inter 600', t.h2),
    ('title · Inter 600', t.title),
    ('body · Inter 400', t.body),
    ('label · Inter 500', t.label),
    ('caption · Inter 400', t.caption),
    ('hand · Caveat', t.hand),
  ];

  Widget _section(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.sectionGap,
        bottom: AppSpacing.sm,
      ),
      child: Text(
        AppTextCase.upper(title, const Locale('tr')),
        style: context.text.overline.copyWith(
          color: context.colors.textSecondary,
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.name, required this.color});

  final String name;
  final Color color;

  static const double _size = 72;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hex = color.toARGB32().toRadixString(16).substring(2);
    return SizedBox(
      width: _size,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: _size,
            decoration: AppRadius.decoration(
              radius: AppRadius.sm,
              color: color,
              side: BorderSide(color: c.border),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            name,
            style: context.text.caption.copyWith(color: c.textPrimary),
          ),
          Text(
            '#${AppTextCase.upper(hex, const Locale('en'))}',
            style: context.text.caption.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
