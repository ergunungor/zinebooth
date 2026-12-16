import 'package:flutter/widgets.dart';

import '../../core/data/template_catalog.dart';
import '../../core/domain/issue/issue.dart';
import '../../core/design_system/tokens/app_motion.dart';
import '../../core/domain/template/template.dart';

/// Albümün kapak sayfasının sırası; kapak yoksa ilk sayfa.
int coverPageIndex(Issue issue, TemplateCatalog catalog) {
  final index = issue.pages.indexWhere(
    (p) => catalog[p.templateId]?.kind == TemplateKind.cover,
  );
  return index < 0 ? 0 : index;
}

/// Kapak, tıklandığı karttan albüm ekranındaki yerine uçar (karar 36). Kartta ve albüm
/// ekranındaki kapak sayfasında aynı albüm için kullanılır. Reduce Motion'da uçuş yok.
class AlbumCoverHero extends StatelessWidget {
  const AlbumCoverHero({super.key, required this.issueId, required this.child});

  final String issueId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.of(context).reduceMotion) return child;
    return Hero(
      tag: ('albumCover', issueId),
      // Uçan kapak, iki uçtaki çizimle aynıdır; yeniden boyanırken titremesin diye
      // ayrı bir katmanda çizilir.
      flightShuttleBuilder: (_, animation, direction, fromContext, toContext) =>
          RepaintBoundary(child: (toContext.widget as Hero).child),
      child: child,
    );
  }
}
