import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/data/photo_metadata.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/components/selection/app_toggle.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_radius.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/print_spec.dart';

/// 2. adım denemesi: seçiciden gelen fotoğrafta neler kalıyor? **Yalnızca geliştirme
/// sürümünde** (galeriden açılır). Karar verildikten sonra silinebilir.
///
/// Kullanıcıya görünmediği için metinler localization'dan gelmez.
class PhotoProbeScreen extends StatefulWidget {
  const PhotoProbeScreen({super.key});

  @override
  State<PhotoProbeScreen> createState() => _PhotoProbeScreenState();
}

class _PhotoProbeScreenState extends State<PhotoProbeScreen> {
  final ImagePicker _picker = ImagePicker();
  final List<_ProbeResult> _results = [];
  bool _fullMetadata = false;
  bool _busy = false;
  String? _error;

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: _fullMetadata,
      );
      if (file == null) return;
      final result = await _ProbeResult.inspect(
        file,
        fullMetadata: _fullMetadata,
        index: _results.length + 1,
      );
      setState(() => _results.insert(0, result));
    } on PlatformException catch (e) {
      setState(() => _error = '${e.code}: ${e.message}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _copyAll() {
    final text = _results.reversed.map((r) => r.asText()).join('\n\n');
    Clipboard.setData(ClipboardData(text: text));
  }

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
                const Spacer(),
                if (_results.isNotEmpty)
                  AppIconButton.plain(
                    icon: AppIcons.copy,
                    semanticLabel: 'Sonuçları kopyala',
                    onPressed: _copyAll,
                  ),
              ],
            ),
            Text(
              'Fotoğraf denemesi',
              style: t.h1.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Seçiciden gelen dosyada tarih, konum ve çözünürlük kalıyor mu?',
              style: t.bodySmall.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tam metadata iste (iOS fotoğraf izni sorabilir)',
                    style: t.label.copyWith(color: c.textPrimary),
                  ),
                ),
                AppToggle(
                  value: _fullMetadata,
                  semanticLabel: 'Tam metadata',
                  onChanged: (v) => setState(() => _fullMetadata = v),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton.primary(
              label: 'Galeriden fotoğraf seç',
              icon: AppIcons.images,
              isLoading: _busy,
              onPressed: _pick,
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(_error!, style: t.caption.copyWith(color: c.error)),
            ],
            for (final r in _results) ...[
              const SizedBox(height: AppSpacing.lg),
              _ResultCard(result: r),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProbeResult {
  _ProbeResult({
    required this.index,
    required this.fullMetadata,
    required this.fileName,
    required this.format,
    required this.bytes,
    required this.widthPx,
    required this.heightPx,
    required this.metadata,
  });

  final int index;
  final bool fullMetadata;
  final String fileName;
  final String format;
  final int bytes;
  final int? widthPx;
  final int? heightPx;
  final PhotoMetadata metadata;

  static Future<_ProbeResult> inspect(
    XFile file, {
    required bool fullMetadata,
    required int index,
  }) async {
    final data = await File(file.path).readAsBytes();
    final (w, h) = await _pixelSize(data);
    return _ProbeResult(
      index: index,
      fullMetadata: fullMetadata,
      fileName: file.name,
      format: _sniffFormat(data),
      bytes: data.length,
      widthPx: w,
      heightPx: h,
      metadata: await PhotoMetadataReader.read(data),
    );
  }

  /// Görüntüyü çözmeden yalnızca başlıktan boyut.
  static Future<(int?, int?)> _pixelSize(Uint8List data) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(data);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      final size = (descriptor.width, descriptor.height);
      descriptor.dispose();
      buffer.dispose();
      return size;
    } catch (_) {
      return (null, null);
    }
  }

  static String _sniffFormat(Uint8List d) {
    if (d.length > 3 && d[0] == 0xFF && d[1] == 0xD8) return 'JPEG';
    if (d.length > 8 && d[0] == 0x89 && d[1] == 0x50) return 'PNG';
    if (d.length > 12) {
      final box = String.fromCharCodes(d.sublist(4, 12));
      if (box.startsWith('ftyp')) return 'HEIF (${box.substring(4)})';
    }
    return 'bilinmiyor';
  }

  double? get fullPageDpi => widthPx == null || heightPx == null
      ? null
      : PrintSpec.effectiveDpi(
          widthPx: widthPx!,
          heightPx: heightPx!,
          slotWidthMm: PrintSpec.safeWidthMm,
          slotHeightMm: PrintSpec.safeHeightMm,
        );

  List<(String, String)> get rows {
    final m = metadata;
    final mb = (bytes / (1024 * 1024)).toStringAsFixed(2);
    final dpi = fullPageDpi;
    return [
      ('Tam metadata', fullMetadata ? 'açık' : 'kapalı'),
      ('Dosya', fileName),
      ('Biçim', format),
      ('Boyut', '$mb MB'),
      ('Piksel', widthPx == null ? '—' : '$widthPx × $heightPx'),
      (
        'Tam sayfa DPI',
        dpi == null ? '—' : '${dpi.round()} (hedef 300, uyarı < 200)',
      ),
      ('Tarih', m.takenAt?.toString() ?? '— yok'),
      (
        'Konum',
        m.location == null
            ? '— yok'
            : '${m.location!.latitude.toStringAsFixed(5)}, '
                  '${m.location!.longitude.toStringAsFixed(5)}',
      ),
      ('Kamera', m.camera ?? '— yok'),
    ];
  }

  String asText() =>
      '#$index\n${rows.map((r) => '${r.$1}: ${r.$2}').join('\n')}';
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final _ProbeResult result;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return DecoratedBox(
      decoration: AppRadius.decoration(
        radius: AppRadius.md,
        color: c.surface,
        side: BorderSide(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fotoğraf #${result.index}',
              style: t.title.copyWith(color: c.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final (label, value) in result.rows)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$label: ',
                        style: t.caption.copyWith(color: c.textSecondary),
                      ),
                      TextSpan(
                        text: value,
                        style: t.caption.copyWith(color: c.textPrimary),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
