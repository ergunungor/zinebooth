import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/data/template_catalog.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/components/selection/app_toggle.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_palette.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/geo_point.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/page_engine/draw_list.dart';
import '../../core/page_engine/page_content.dart';
import '../../core/page_engine/page_layout.dart';
import '../../core/page_engine/page_painter.dart';
import '../../l10n/app_localizations.dart';

/// 4. adım kontrolü: bütün şablonlar örnek verilerle. **Yalnızca geliştirme sürümünde.**
///
/// Kullanıcıya görünmediği için ekrandaki küçük etiketler localization'dan gelmez
/// (fotoğraf denemesi ekranındaki gibi); sayfaların içindeki metinler gelir.
class TemplatePreviewScreen extends StatefulWidget {
  const TemplatePreviewScreen({super.key});

  @override
  State<TemplatePreviewScreen> createState() => _TemplatePreviewScreenState();
}

class _TemplatePreviewScreenState extends State<TemplatePreviewScreen> {
  TemplateCatalog? _catalog;
  Map<String, ui.Image> _images = const {};
  Object? _error;
  bool _english = false;
  bool _safeArea = true;
  bool _hints = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final catalog = await TemplateCatalog.load();
      final images = <String, ui.Image>{};
      for (final (i, p) in _SampleIssue.photos.indexed) {
        images[p.id] = await _SamplePhoto.render(p.widthPx, p.heightPx, i);
      }
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _images = images;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final catalog = _catalog;
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppIconButton.plain(
                  icon: AppIcons.back,
                  semanticLabel: l10n.commonClose,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: Text(
                    l10n.devTemplatePreview,
                    style: context.text.title,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenPadding,
              ),
              child: Wrap(
                spacing: AppSpacing.md,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _Switch('EN', _english, (v) => setState(() => _english = v)),
                  _Switch(
                    'Güvenli alan',
                    _safeArea,
                    (v) => setState(() => _safeArea = v),
                  ),
                  _Switch(
                    'İpuçları',
                    _hints,
                    (v) => setState(() => _hints = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _error != null
                  ? Center(child: Text('$_error', style: context.text.body))
                  : catalog == null
                  ? const SizedBox.shrink()
                  : _pages(catalog),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pages(TemplateCatalog catalog) {
    final issue = _SampleIssue.build(_english ? 'en' : 'tr');
    final strings = PageStrings(issue.languageCode);
    final engine = PageLayoutEngine(styles: catalog.styles);
    final uiLanguage = Localizations.localeOf(context).languageCode;
    final pages = <(String, DrawList)>[];
    for (final (i, page) in issue.pages.indexed) {
      final template = catalog[page.templateId]!;
      final content = PageContent.resolve(
        issue: issue,
        page: page,
        template: template,
        strings: strings,
        firstStampNumber: firstStampNumber(issue, i, (id) => catalog[id]),
        pageNumber: i + 1,
        templateOf: (id) => catalog[id],
      );
      pages.add((
        template.name.resolve(uiLanguage),
        engine.layout(template, content),
      ));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      itemCount: pages.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sectionGap),
      itemBuilder: (context, i) {
        final (name, list) = pages[i];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              name,
              style: context.text.label.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.all(color: context.colors.border),
              ),
              child: PageCanvas(
                drawList: list,
                images: _images,
                semanticLabel: name,
                showSafeArea: _safeArea,
                showEditorHints: _hints,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch(this.label, this.value, this.onChanged);

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: context.text.bodySmall),
        const SizedBox(width: AppSpacing.xxs),
        AppToggle(value: value, onChanged: onChanged, semanticLabel: label),
      ],
    );
  }
}

/// Örnek dergi: uzun şehir adı, konumsuz ve bilgisiz fotoğraf, boş yuva, kapalı damga.
abstract final class _SampleIssue {
  static final List<PhotoAsset> photos = [
    PhotoAsset(
      id: 'p1',
      fileName: 'p1.jpg',
      widthPx: 3024,
      heightPx: 4032,
      takenAt: DateTime(2026, 11, 6, 18, 40),
      location: const GeoPoint(40.98, 29.03),
      city: 'İstanbul',
    ),
    PhotoAsset(
      id: 'p2',
      fileName: 'p2.jpg',
      widthPx: 4032,
      heightPx: 3024,
      takenAt: DateTime(2026, 9, 14, 9, 5),
      city: 'Kahramanmaraş',
    ),
    PhotoAsset(
      id: 'p3',
      fileName: 'p3.jpg',
      widthPx: 3024,
      heightPx: 4032,
      takenAt: DateTime(2026, 9, 16, 21, 15),
      city: 'Lizbon',
    ),
    PhotoAsset(
      id: 'p4',
      fileName: 'p4.jpg',
      widthPx: 4000,
      heightPx: 4000,
      takenAt: DateTime(2026, 9, 18, 7, 30),
    ),
    const PhotoAsset(
      id: 'p5',
      fileName: 'p5.jpg',
      widthPx: 1080,
      heightPx: 1350,
    ),
  ];

  static Issue build(String language) {
    PhotoFill fill(String id, {double cx = 0.5, double cy = 0.5}) => PhotoFill(
      photoId: id,
      crop: Crop(centerX: cx, centerY: cy),
    );
    return Issue(
      id: 'sample',
      title: 'Lizbon',
      number: 3,
      languageCode: language,
      createdAt: DateTime.utc(2026, 9, 20),
      updatedAt: DateTime.utc(2026, 9, 20),
      photos: {for (final p in photos) p.id: p},
      pages: [
        IssuePage(id: 'a', templateId: 'cover', photos: {'photo': fill('p1')}),
        IssuePage(
          id: 'b',
          templateId: 'full_photo',
          photos: {'photo': fill('p2', cx: 0.4)},
        ),
        IssuePage(
          id: 'c',
          templateId: 'full_photo',
          texts: const {
            'caption': 'Alfama, sabah yedi. Tramvay henüz gelmemişti.',
          },
          photos: {'photo': fill('p3')},
        ),
        IssuePage(
          id: 'd',
          templateId: 'stamps_2',
          texts: const {'s1.caption': 'Moda gün batımı'},
          photos: {'s1': fill('p1'), 's2': fill('p2')},
        ),
        IssuePage(
          id: 'e',
          templateId: 'stamps_4',
          texts: const {
            's1.caption': 'Belém',
            's2.caption': 'Çok uzun bir pul başlığı denemesi',
          },
          photos: {'s1': fill('p3'), 's2': fill('p4'), 's3': fill('p5')},
        ),
        IssuePage(
          id: 'f',
          templateId: 'stamps_6',
          toggles: const {'s2.postmark': false},
          photos: {
            for (final (i, id) in ['p1', 'p2', 'p3', 'p4', 'p5', 'p1'].indexed)
              's${i + 1}': fill(id),
          },
        ),
        const IssuePage(id: 'g', templateId: 'back_simple'),
        // Hava Postası (karar 22).
        IssuePage(
          id: 'h1',
          templateId: 'airmail_cover',
          texts: const {'cover.caption': 'Moda akşamı'},
          photos: {'cover': fill('p1')},
        ),
        IssuePage(
          id: 'h2',
          templateId: 'airmail_ticket',
          texts: const {
            'route': 'IST → LIS',
            'caption': 'Pena Sarayı\'na giden yol',
          },
          photos: {'photo': fill('p2')},
        ),
        IssuePage(
          id: 'h2b',
          templateId: 'airmail_ticket',
          toggles: const {'ticket': false},
          texts: const {
            'letter': 'Annemin 60. yaş günü. Bütün aile bahçedeydi, pasta iki kez düştü.',
          },
          photos: {'photo': fill('p4')},
        ),
        IssuePage(
          id: 'h3',
          templateId: 'airmail_stamps_4',
          texts: const {
            's1.caption': 'Alfama',
            's2.caption': 'Belém',
            'note': 'en güzeli tramvaydı',
          },
          photos: {
            's1': fill('p3'),
            's2': fill('p4'),
            's3': fill('p5'),
            's4': fill('p1'),
          },
        ),
        IssuePage(
          id: 'h4',
          templateId: 'airmail_photo',
          texts: const {'note': 'Sisli bir sabah, dokuzda yola çıktık.'},
          photos: {'photo': fill('p3')},
        ),
        IssuePage(
          id: 'h5',
          templateId: 'airmail_stamps_2',
          texts: const {
            'note':
                'Tramvay 28 her yere gidiyor ama hep dolu. Yürümek daha iyi.',
          },
          photos: {'s1': fill('p1'), 's2': fill('p2')},
        ),
        IssuePage(
          id: 'h6',
          templateId: 'airmail_stamps_6',
          photos: {
            for (final (i, id) in ['p2', 'p3', 'p4', 'p5', 'p1', 'p2'].indexed)
              's${i + 1}': fill(id),
          },
        ),
        IssuePage(
          id: 'h7',
          templateId: 'airmail_big_stamp',
          texts: const {
            'stamp.caption': 'Son akşam',
            'note': 'Dönüşte uçak iki saat rötar yaptı, hiç umurumuzda olmadı.',
          },
          photos: {'stamp': fill('p5')},
        ),
        const IssuePage(
          id: 'h8',
          templateId: 'airmail_back',
          texts: {'address': 'Deniz K.\nKadıköy, İstanbul'},
        ),
        // Mevsim.
        IssuePage(
          id: 'm1',
          templateId: 'seasons_cover',
          texts: const {
            'headline': 'Yedi tepe,\nüç gün',
            'subline': 'Atlantik kıyısında yavaş bir hafta sonu',
          },
          photos: {'photo': fill('p2')},
        ),
        const IssuePage(id: 'm2', templateId: 'seasons_contents'),
        IssuePage(
          id: 'm3',
          templateId: 'seasons_article',
          texts: const {
            'title': 'Alfama’da kaybolmak',
            'quote': '“Şehir her köşede başka bir merdiven çıkarıyor.”',
            'body':
                'İlk akşam otelden çıkıp haritaya bakmadan yürüdük. Sokak '
                'lambaları turuncuydu ve her yerden müzik geliyordu. Bir '
                'meyhanede fado dinledik; şarkıcı kimseye bakmadan söyledi. '
                'Dönüşte tramvay çoktan bitmişti, yokuşları yürüyerek indik.',
          },
          photos: {'photo': fill('p3')},
        ),
        IssuePage(
          id: 'm4',
          templateId: 'seasons_grid4',
          texts: const {'title': 'Lizbon’da dört gün'},
          photos: {
            'p1': fill('p1'),
            'p2': fill('p4'),
            'p3': fill('p5'),
            'p4': fill('p2'),
          },
        ),
        IssuePage(
          id: 'm5',
          templateId: 'seasons_hero3',
          texts: const {'title': 'Tramvay 28'},
          photos: {
            'p1': fill('p5'),
            'p2': fill('p1'),
            'p3': fill('p3'),
            'p4': fill('p4'),
          },
        ),
        IssuePage(
          id: 'm6',
          templateId: 'seasons_grid6',
          texts: const {'title': 'Sokaklar'},
          photos: {
            for (final (i, id) in ['p1', 'p2', 'p3', 'p4', 'p5', 'p1'].indexed)
              'p${i + 1}': fill(id),
          },
        ),
        const IssuePage(
          id: 'm7',
          templateId: 'seasons_list',
          texts: {
            'number': '3',
            'title': 'Pastel de nata sıralaması',
            'item1': '1 · Manteigaria',
            'note1': 'efsane',
            'item2': '2 · Pastéis de Belém',
            'note2': 'kuyruğa değer',
            'item3': '3 · Havalimanı',
            'note3': 'olmasa da olur',
            'item4': '',
            'note4': '',
            'item5': '',
            'note5': '',
            'item6': '',
            'note6': '',
          },
        ),
        IssuePage(
          id: 'm9',
          templateId: 'seasons_full',
          photos: {'photo': fill('p4')},
        ),
        const IssuePage(id: 'm8', templateId: 'seasons_back'),
      ],
    );
  }
}

/// Örnek fotoğraf: paletten bir gün batımı manzarası, oranı fotoğrafla aynı.
abstract final class _SamplePhoto {
  static const double _longSide = 480;

  static Future<ui.Image> render(int widthPx, int heightPx, int variant) {
    final scale = _longSide / (widthPx > heightPx ? widthPx : heightPx);
    final w = (widthPx * scale).roundToDouble();
    final h = (heightPx * scale).roundToDouble();
    final skies = [
      AppPalette.kraft,
      AppPalette.postalBlue,
      AppPalette.line,
      AppPalette.inkMuted,
      AppPalette.postalRed,
    ];
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final horizon = h * (0.5 + 0.06 * (variant % 3));
    canvas
      ..drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()..color = skies[variant % skies.length],
      )
      ..drawCircle(
        Offset(w * (0.3 + 0.12 * variant % 0.5), h * 0.32),
        w * 0.16,
        Paint()..color = AppPalette.card,
      )
      ..drawRect(
        Rect.fromLTWH(0, horizon, w, h - horizon),
        Paint()..color = AppPalette.ink,
      )
      ..drawRect(
        Rect.fromLTWH(w * 0.12, horizon - h * 0.12, w * 0.3, h * 0.12),
        Paint()..color = AppPalette.postalRed,
      );
    return recorder.endRecording().toImage(w.toInt(), h.toInt());
  }
}
