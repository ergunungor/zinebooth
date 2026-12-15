import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/data/issue_library.dart';
import '../../core/design_system/components/buttons/app_button.dart';
import '../../core/design_system/components/buttons/app_icon_button.dart';
import '../../core/design_system/foundations/app_haptics.dart';
import '../../core/design_system/foundations/app_icons.dart';
import '../../core/design_system/foundations/app_pressable.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_spacing.dart';
import '../../core/domain/geometry.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/page_engine/crop_math.dart';
import '../../core/page_engine/page_layout.dart';
import '../../core/photos/focus_finder.dart';
import '../../l10n/app_localizations.dart';

/// Düzenleyiciden dönüş: yeni kırpma ya da "fotoğrafı değiştir".
sealed class PhotoCropResult {
  const PhotoCropResult();
}

final class CropChanged extends PhotoCropResult {
  const CropChanged(this.crop);
  final Crop crop;
}

/// Pul tabakasında pulu çıkar (karar 33).
final class RemovePhoto extends PhotoCropResult {
  const RemovePhoto();
}

final class ReplacePhoto extends PhotoCropResult {
  const ReplacePhoto();
}

/// Yuvadaki fotoğrafın kadrajı (karar 31): sürükle, iki parmakla yakınlaştır. Yuva hep
/// dolu kalır (zoom ≥ 1); hesap ekran ve PDF'le aynı [PageLayoutEngine.coverRect].
class PhotoCropScreen extends StatefulWidget {
  const PhotoCropScreen({
    super.key,
    required this.issueId,
    required this.photo,
    required this.crop,
    required this.slotWidthMm,
    required this.slotHeightMm,
    required this.oval,
    this.removable = false,
  });

  final String issueId;

  /// "Kaldır" düğmesi görünür (pul tabakası).
  final bool removable;
  final PhotoAsset photo;
  final Crop crop;
  final double slotWidthMm;
  final double slotHeightMm;
  final bool oval;

  static Future<PhotoCropResult?> show(
    BuildContext context, {
    required String issueId,
    required PhotoAsset photo,
    required Crop crop,
    required Rect2 slot,
    required bool oval,
    bool removable = false,
  }) => Navigator.of(context, rootNavigator: true).push<PhotoCropResult>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => PhotoCropScreen(
        issueId: issueId,
        photo: photo,
        crop: crop,
        slotWidthMm: slot.width,
        slotHeightMm: slot.height,
        oval: oval,
        removable: removable,
      ),
    ),
  );

  @override
  State<PhotoCropScreen> createState() => _PhotoCropScreenState();
}

class _PhotoCropScreenState extends State<PhotoCropScreen> {
  late Crop _crop = widget.crop;
  ui.Image? _image;
  Crop _start = Crop.centered;
  Offset _from = Offset.zero;
  bool _snappedX = false;
  bool _snappedY = false;

  int get _w => widget.photo.widthPx;
  int get _h => widget.photo.heightPx;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_image != null) return;
    final library = AppScope.read(context);
    final key = IssueLibrary.photoKey(widget.issueId, widget.photo.id);
    final cached = library.photos.peek(key);
    if (cached != null) {
      _image = cached;
      return;
    }
    library.photos
        .load(key, library.store.photoFile(widget.issueId, widget.photo))
        .then((image) {
          if (mounted) setState(() => _image = image);
        });
  }

  Future<void> _reset() async {
    final library = AppScope.read(context);
    final face = await FocusFinder.cropFor(
      library.store.photoFile(widget.issueId, widget.photo).path,
    );
    if (!mounted) return;
    AppHaptics.selection();
    setState(() => _crop = face);
  }

  void _update(Size slot, ScaleUpdateDetails d) {
    final next = CropMath.gesture(
      slotW: slot.width,
      slotH: slot.height,
      wPx: _w,
      hPx: _h,
      start: _start,
      fromX: _from.dx,
      fromY: _from.dy,
      toX: d.localFocalPoint.dx,
      toY: d.localFocalPoint.dy,
      scale: d.scale,
    );
    final sx = next.centerX == 0.5;
    final sy = next.centerY == 0.5;
    if ((sx && !_snappedX) || (sy && !_snappedY)) AppHaptics.selection();
    _snappedX = sx;
    _snappedY = sy;
    setState(() => _crop = next);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.text;
    final dpi = CropMath.effectiveDpi(
      widget.slotWidthMm,
      widget.slotHeightMm,
      _w,
      _h,
      _crop.zoom,
    );
    final lowRes = dpi < CropMath.minPrintDpi;

    return Scaffold(
      backgroundColor: c.inverseSurface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  AppIconButton.media(
                    icon: AppIcons.close,
                    semanticLabel: l10n.commonCancel,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Text(
                      l10n.cropTitle,
                      textAlign: TextAlign.center,
                      style: t.title.copyWith(color: c.onInverse),
                    ),
                  ),
                  AppButton.primary(
                    label: l10n.cropDone,
                    size: AppButtonSize.small,
                    fullWidth: false,
                    onPressed: () {
                      AppHaptics.light();
                      Navigator.of(context).pop(CropChanged(_crop));
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final slot = _fit(box.biggest);
                  final origin = Offset(
                    (box.maxWidth - slot.width) / 2,
                    (box.maxHeight - slot.height) / 2,
                  );
                  return Semantics(
                    label: l10n.cropHint,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onScaleStart: (d) {
                        _start = _crop;
                        _from = d.localFocalPoint - origin;
                      },
                      onScaleUpdate: (d) => _update(
                        slot,
                        ScaleUpdateDetails(
                          localFocalPoint: d.localFocalPoint - origin,
                          scale: d.scale,
                        ),
                      ),
                      child: ClipRect(
                        child: CustomPaint(
                          size: box.biggest,
                          painter: _CropPainter(
                            image: _image,
                            wPx: _w,
                            hPx: _h,
                            crop: _crop,
                            slot: origin & slot,
                            oval: widget.oval,
                            // Yuvanın dışı belirgin sönük: perde iki kat.
                            scrim: Color.alphaBlend(c.scrim, c.scrim),
                            edge: c.onInverse,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.sm,
                AppSpacing.screenPadding,
                AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (lowRes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              AppIcons.warning,
                              size: AppIconSize.s20,
                              color: c.accent,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Flexible(
                            child: Text(
                              l10n.cropLowRes,
                              style: t.bodySmall.copyWith(color: c.onInverse),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: ExcludeSemantics(
                        child: Text(
                          l10n.cropHint,
                          textAlign: TextAlign.center,
                          style: t.bodySmall.copyWith(color: c.onInverse),
                        ),
                      ),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _BarButton(
                        icon: AppIcons.retry,
                        label: l10n.cropReset,
                        onPressed: _reset,
                      ),
                      _BarButton(
                        icon: AppIcons.image,
                        label: l10n.cropReplace,
                        onPressed: () =>
                            Navigator.of(context).pop(const ReplacePhoto()),
                      ),
                      if (widget.removable)
                        _BarButton(
                          icon: AppIcons.trash,
                          label: l10n.cropRemove,
                          onPressed: () =>
                              Navigator.of(context).pop(const RemovePhoto()),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Yuva, ekranda kenarlardan pay bırakılarak en büyük haliyle.
  Size _fit(Size area) {
    final maxW = math.max(0.0, area.width - 2 * AppSpacing.xl);
    final maxH = math.max(0.0, area.height - 2 * AppSpacing.lg);
    final ratio = widget.slotWidthMm / widget.slotHeightMm;
    return maxW / maxH > ratio
        ? Size(maxH * ratio, maxH)
        : Size(maxW, maxW / ratio);
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppPressable(
      onPressed: onPressed,
      semanticLabel: label,
      builder: (context, pressed) => ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: AppIconSize.s24, color: c.onInverse),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                label,
                style: context.text.caption.copyWith(color: c.onInverse),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fotoğrafın tamamı soluk, yuvanın içi net; çizim yuvanın kırpma hesabıyla.
class _CropPainter extends CustomPainter {
  _CropPainter({
    required this.image,
    required this.wPx,
    required this.hPx,
    required this.crop,
    required this.slot,
    required this.oval,
    required this.scrim,
    required this.edge,
  });

  final ui.Image? image;
  final int wPx;
  final int hPx;
  final Crop crop;
  final Rect slot;
  final bool oval;
  final Color scrim;
  final Color edge;

  @override
  void paint(Canvas canvas, Size size) {
    final image = this.image;
    if (image != null) {
      final d = PageLayoutEngine.coverRect(
        Rect2(slot.left, slot.top, slot.right, slot.bottom),
        wPx,
        hPx,
        crop,
      );
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTRB(d.left, d.top, d.right, d.bottom),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    final hole = oval ? (Path()..addOval(slot)) : (Path()..addRect(slot));
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        hole,
      ),
      Paint()..color = scrim,
    );
    canvas.drawPath(
      hole,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke, // genişlik 0: tek piksellik çizgi
    );
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      old.image != image ||
      old.crop != crop ||
      old.slot != slot ||
      old.oval != oval ||
      old.scrim != scrim;
}
