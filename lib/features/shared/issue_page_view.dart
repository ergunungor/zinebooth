import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/data/issue_library.dart';
import '../../core/design_system/foundations/context_extensions.dart';
import '../../core/design_system/tokens/app_motion.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/page_engine/draw_list.dart';
import '../../core/photos/photo_treatment.dart';
import '../../core/page_engine/issue_layout.dart';
import '../../core/page_engine/page_painter.dart';

/// Derginin bir sayfasını, fotoğraf önizlemeleriyle çizer. Ana ekran, dergi ekranı ve
/// sayfa editörü bunu kullanır; PDF aynı çizim listesini kullanır (WYSIWYG).
///
/// Fotoğraflar arka planda çözülür; gelene kadar yerlerinde düz bir alan görünür.
class IssuePageView extends StatefulWidget {
  const IssuePageView({
    super.key,
    required this.issue,
    required this.pageIndex,
    required this.semanticLabel,
    this.showEditorHints = false,
    this.deferUntilSettled = false,
  });

  final Issue issue;
  final int pageIndex;
  final String semanticLabel;
  final bool showEditorHints;

  /// Sayfa, içinde bulunduğu sheet ya da ekran açılışını bitirince çizilir; o zamana kadar
  /// yerinde boş bir kâğıt durur. Açılış animasyonunun ilk karesi ağır çizimle takılmasın
  /// diye sheet önizlemelerinde kullanılır.
  final bool deferUntilSettled;

  @override
  State<IssuePageView> createState() => _IssuePageViewState();
}

class _IssuePageViewState extends State<IssuePageView>
    with SingleTickerProviderStateMixin {
  DrawList? _list;
  Map<String, ui.Image> _images = const {};

  // Sonradan yüklenen fotoğraflar yuvasında belirir (karar 36); önbellekten gelenler
  // doğrudan çizilir. Anahtar → belirmenin başladığı an (ticker süresi).
  final Map<String, Duration> _fadeStarts = {};
  final ValueNotifier<Map<String, double>> _opacity = ValueNotifier(const {});
  late final Ticker _ticker = createTicker(_tick);
  Duration _now = Duration.zero;

  // Çizim listesi yalnızca sayfa ya da dergi değişince yeniden hesaplanır.
  Issue? _builtFor;
  int? _builtIndex;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rebuild();
  }

  @override
  void didUpdateWidget(IssuePageView old) {
    super.didUpdateWidget(old);
    if (!identical(old.issue, widget.issue) ||
        old.pageIndex != widget.pageIndex) {
      _rebuild();
    }
  }

  /// Açılış bitene kadar beklenen rota animasyonu.
  Animation<double>? _waitingFor;

  bool _routeSettling() {
    if (!widget.deferUntilSettled) return false;
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || animation.isCompleted) return false;
    if (!identical(_waitingFor, animation)) {
      _waitingFor?.removeStatusListener(_onRouteStatus);
      _waitingFor = animation..addStatusListener(_onRouteStatus);
    }
    return true;
  }

  void _onRouteStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    _waitingFor?.removeStatusListener(_onRouteStatus);
    _waitingFor = null;
    setState(_rebuild);
  }

  void _rebuild() {
    if (_routeSettling()) return;
    final issue = widget.issue;
    if (identical(_builtFor, issue) && _builtIndex == widget.pageIndex) return;
    final library = AppScope.read(context);
    final catalog = library.catalog;
    final list = layoutIssuePage(issue, widget.pageIndex, catalog);
    if (list == null) {
      _list = null;
      return;
    }
    _list = list;
    _builtFor = issue;
    _builtIndex = widget.pageIndex;
    _loadImages(library);
  }

  void _loadImages(IssueLibrary library) {
    final issue = widget.issue;
    _images = loadPageImages(
      library,
      issue,
      _list!.flattened.whereType<ImageOp>(),
      (key, image) {
        if (!mounted || !identical(_builtFor, issue)) return;
        if (!AppMotion.of(context).reduceMotion) {
          _fadeStarts[key] = _now;
          if (!_ticker.isActive) _ticker.start();
          _tick(_now);
        }
        setState(() => _images = {..._images, key: image});
      },
    );
  }

  void _tick(Duration elapsed) {
    if (!_ticker.isActive) return;
    _now = elapsed;
    final length = AppMotion.of(context).emphasis;
    final opacity = <String, double>{};
    _fadeStarts.removeWhere((key, start) {
      final t = (elapsed - start).inMicroseconds / length.inMicroseconds;
      if (t >= 1) return true;
      opacity[key] = AppMotion.enter.transform(t.clamp(0, 1));
      return false;
    });
    if (_fadeStarts.isEmpty) {
      _ticker.stop();
      _now = Duration.zero;
    }
    _opacity.value = opacity;
  }

  @override
  void dispose() {
    _waitingFor?.removeStatusListener(_onRouteStatus);
    _ticker.dispose();
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    if (list == null) {
      if (_waitingFor == null) return const SizedBox.shrink();
      // Açılış bitene kadar sayfanın yerinde boş kâğıt.
      final format = AppScope.read(context)
          .catalog[widget.issue.pages[widget.pageIndex].templateId]
          ?.format;
      if (format == null) return const SizedBox.shrink();
      return AspectRatio(
        aspectRatio: format.width / format.height,
        child: ColoredBox(color: context.colors.surfaceMuted),
      );
    }
    return PageCanvas(
      drawList: list,
      images: _images,
      imageOpacity: _opacity,
      semanticLabel: widget.semanticLabel,
      showEditorHints: widget.showEditorHints,
    );
  }
}

/// [ops]'un görsellerini önbellekten verir; eksikleri arka planda yükler ve her biri
/// hazır olunca [onImage]'ı çağırır. İşlenmiş fotoğraf (karar 34) orijinalden türetilir
/// ve ayrıca saklanır. Anahtarlar [ImageOp.imageKey].
Map<String, ui.Image> loadPageImages(
  IssueLibrary library,
  Issue issue,
  Iterable<ImageOp> ops,
  void Function(String key, ui.Image image) onImage,
) {
  String cacheKey(ImageOp op) => ImageOp.imageKeyFor(
    IssueLibrary.photoKey(issue.id, op.photoId),
    op.treatment,
  );
  final images = <String, ui.Image>{};
  final missing = <String, ImageOp>{};
  for (final op in ops) {
    if (issue.photos[op.photoId] == null) continue;
    final image = library.photos.peek(cacheKey(op));
    if (image != null) {
      images[op.imageKey] = image;
    } else {
      missing[op.imageKey] = op;
    }
  }
  for (final op in missing.values) {
    final photo = issue.photos[op.photoId]!;
    final base = IssueLibrary.photoKey(issue.id, photo.id);
    Future<ui.Image> original() =>
        library.photos.load(base, library.store.photoFile(issue.id, photo));
    final future = op.treatment == PhotoTreatment.none
        ? original()
        : library.photos.derive(
            cacheKey(op),
            () async => PhotoTreatments.image(await original(), op.treatment),
          );
    future.then((image) => onImage(op.imageKey, image)).catchError((Object e) {
      // Dosya okunamazsa yuva düz alan olarak kalır.
      debugPrint('Önizleme çözülemedi (${op.photoId}): $e');
    });
  }
  return images;
}
