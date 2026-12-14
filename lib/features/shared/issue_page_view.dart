import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/data/issue_library.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/page_engine/draw_list.dart';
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
  });

  final Issue issue;
  final int pageIndex;
  final String semanticLabel;
  final bool showEditorHints;

  @override
  State<IssuePageView> createState() => _IssuePageViewState();
}

class _IssuePageViewState extends State<IssuePageView> {
  DrawList? _list;
  Map<String, ui.Image> _images = const {};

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

  void _rebuild() {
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
    final images = <String, ui.Image>{};
    final missing = <PhotoAsset>[];
    for (final op in _list!.flattened.whereType<ImageOp>()) {
      final photo = issue.photos[op.photoId];
      if (photo == null) continue;
      final key = IssueLibrary.photoKey(issue.id, photo.id);
      final image = library.photos.peek(key);
      if (image != null) {
        images[photo.id] = image;
      } else {
        missing.add(photo);
      }
    }
    _images = images;
    for (final photo in missing) {
      library.photos
          .load(
            IssueLibrary.photoKey(issue.id, photo.id),
            library.store.photoFile(issue.id, photo),
          )
          .then((image) {
            if (!mounted || !identical(_builtFor, issue)) return;
            setState(() => _images = {..._images, photo.id: image});
          })
          .catchError((Object e) {
            // Dosya okunamazsa yuva düz alan olarak kalır.
            debugPrint('Önizleme çözülemedi (${photo.id}): $e');
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    if (list == null) return const SizedBox.shrink();
    return PageCanvas(
      drawList: list,
      images: _images,
      semanticLabel: widget.semanticLabel,
      showEditorHints: widget.showEditorHints,
    );
  }
}
