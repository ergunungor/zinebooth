import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/data/issue_library.dart';
import '../core/design_system/brand/brand_marks.dart';
import '../core/design_system/foundations/app_haptics.dart';
import '../core/design_system/tokens/app_motion.dart';
import '../core/design_system/tokens/app_palette.dart';

/// Açılış animasyonu (karar 37): kırmızı zeminde logo, kareler sırayla flaşla parlar,
/// altına yazı gelir; sonra kırmızı, kabin perdesi gibi kıvrımlanarak yukarı toplanır ve
/// altından uygulama görünür. Logo perdeyle birlikte yukarı kayarken söner.
///
/// iOS/Android'in sabit açılış ekranı aynı kırmızı ve logodur; geçiş kesintisizdir.
/// Kütüphane yüklenmeden perde açılmaz. Reduce Motion'da animasyon yok: logo ekranı
/// kütüphane hazır olunca kalkar.
class AppSplash extends StatefulWidget {
  const AppSplash({super.key, required this.library, required this.child});

  final IssueLibrary library;
  final Widget child;

  @override
  State<AppSplash> createState() => _AppSplashState();
}

/// Açılışın zaman çizelgesi (saniye). Yalnızca bu ekrana özgü koreografi.
abstract final class _Timeline {
  static const double firstFlash = 0.30;
  static const double flashStep = 0.22;
  static const double flashLength = 0.35;
  static const double screenFlash = 0.95;
  static const double screenFlashLength = 0.30;
  static const double screenFlashPeak = 0.5;
  static const double wordmark = 1.0;
  static const double wordmarkLength = 0.45;
  static const double curtain = 1.75;
  static const double curtainLength = 0.8;

  /// Logo perde açılırken bu aralıkta söner (perdenin ilerleyişine göre).
  static const double logoFadeFrom = 0.1;
  static const double logoFadeTo = 0.7;

  /// Reduce Motion'da logonun en az kalma süresi.
  static const double still = 0.6;
}

class _AppSplashState extends State<AppSplash>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<double> _time = ValueNotifier(0);
  bool _done = false;

  /// Uygulama, splash kalkınca yeniden kurulmasın diye yerinde tutulur.
  final GlobalKey _app = GlobalKey();
  bool _flashed = false;

  /// Perdenin açılmaya başladığı an; kütüphane hazır olmadan başlamaz.
  double? _curtainStart;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  bool get _ready => widget.library.status != LibraryStatus.loading;

  void _tick(Duration elapsed) {
    final s = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    final reduce = AppMotion.of(context).reduceMotion;
    if (reduce) {
      if (s >= _Timeline.still && _ready) _finish();
      return;
    }
    if (!_flashed && s >= _Timeline.screenFlash) {
      _flashed = true;
      AppHaptics.light();
    }
    if (_curtainStart == null && s >= _Timeline.curtain && _ready) {
      _curtainStart = s;
    }
    _time.value = s;
    final start = _curtainStart;
    if (start != null && s >= start + _Timeline.curtainLength) _finish();
  }

  void _finish() {
    _ticker.stop();
    setState(() => _done = true);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = KeyedSubtree(key: _app, child: widget.child);
    if (_done) return app;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AbsorbPointer(child: app),
          IgnorePointer(
            child: ExcludeSemantics(
              child: CustomPaint(
                painter: _SplashPainter(
                  time: _time,
                  curtainStart: () => _curtainStart,
                  still: AppMotion.of(context).reduceMotion,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashPainter extends CustomPainter {
  _SplashPainter({
    required this.time,
    required this.curtainStart,
    required this.still,
  }) : super(repaint: time);

  final ValueListenable<double> time;
  final double? Function() curtainStart;
  final bool still;

  static final List<Path> _frames = BrandMarks.symbolFrames();
  static final Path _symbol = BrandMarks.symbol();
  static final Path _wordmark = BrandMarks.wordmark();

  /// Logo genişliği (ekran genişliğinin oranı). Logo ekranın tam ortasındadır: iOS'un
  /// sabit açılış ekranındaki logoyla aynı yer ve boy (LaunchScreen.storyboard).
  static const double _logoWidth = 0.42;
  static const double _wordmarkWidth = 0.46;
  static const double _gap = 0.035;

  /// Perdenin alt kenarındaki kıvrım sayısı ve derinliği (ekran genişliğinin oranı):
  /// toplandıkça derinleşir.
  static const int _folds = 5;
  static const double _foldDepth = 0.033;
  static const double _foldDepthGathered = 0.08;

  /// Toplanan katlar: alt kenarın üstünde koyu bantlar (ekran yüksekliğinin oranı).
  static const int _bands = 6;
  static const double _bandHeight = 0.009;
  static const double _bandStep = 0.027;
  static const double _bandOffset = 0.03;

  static double _smooth(double t) => t * t * (3 - 2 * t);

  @override
  void paint(Canvas canvas, Size size) {
    final s = time.value;
    final start = curtainStart();
    final open = start == null
        ? 0.0
        : ((s - start) / _Timeline.curtainLength).clamp(0.0, 1.0);
    final lift = _smooth(open);
    final bottom = size.height * (1 - lift);
    if (bottom <= 0) return;

    // Perde: kıvrımlı alt kenarla yukarı toplanır.
    final w = size.width;
    final depth = w * (_foldDepth + (_foldDepthGathered - _foldDepth) * lift);
    final fold = w / _folds;
    final curtain = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, bottom);
    for (var k = _folds; k > 0; k--) {
      final x = fold * k;
      curtain.quadraticBezierTo(x - fold / 2, bottom + depth, x - fold, bottom);
    }
    curtain.close();
    canvas.drawPath(curtain, Paint()..color = AppPalette.ember);
    final bands = (lift * _bands).floor();
    final band = Paint()..color = AppPalette.brandRedDeep;
    for (var b = 0; b < bands; b++) {
      final y = bottom - size.height * (_bandOffset + b * _bandStep);
      if (y <= 0) break;
      canvas.drawRect(Rect.fromLTWH(0, y, w, size.height * _bandHeight), band);
    }

    // Logo ve yazı perdeyle birlikte yukarı kayar, kayarken yavaşça söner.
    final fade =
        ((open - _Timeline.logoFadeFrom) /
                (_Timeline.logoFadeTo - _Timeline.logoFadeFrom))
            .clamp(0.0, 1.0);
    final opacity = 1 - _smooth(fade);
    if (opacity > 0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(0, 0, w, bottom));
      canvas.translate(0, -lift * size.height);
      _logo(canvas, size, s, opacity);
      canvas.restore();
    }

    // Son karenin ardından kısa bir ekran flaşı.
    final f = s - _Timeline.screenFlash;
    if (!still && f > 0 && f < _Timeline.screenFlashLength) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..color = AppPalette.white.withValues(
            alpha:
                (1 - f / _Timeline.screenFlashLength) *
                _Timeline.screenFlashPeak,
          ),
      );
    }
  }

  void _logo(Canvas canvas, Size size, double s, double opacity) {
    final logoW = size.width * _logoWidth;
    final wordW = size.width * _wordmarkWidth;
    final wordScale = wordW / BrandMarks.wordmarkSize.width;
    final gap = size.height * _gap;
    final top = (size.height - logoW) / 2;

    canvas.save();
    canvas.translate((size.width - logoW) / 2, top);
    canvas.scale(logoW / BrandMarks.symbolSize.width);
    canvas.drawPath(
      _symbol,
      Paint()..color = AppPalette.brandCream.withValues(alpha: opacity),
    );
    if (!still) {
      for (var i = 0; i < _frames.length; i++) {
        final k = s - _Timeline.firstFlash - i * _Timeline.flashStep;
        if (k > 0 && k < _Timeline.flashLength) {
          final a = (1 - k / _Timeline.flashLength) * opacity;
          canvas.drawPath(
            _frames[i],
            Paint()..color = AppPalette.white.withValues(alpha: a),
          );
        }
      }
    }
    canvas.restore();

    final word = still
        ? 1.0
        : ((s - _Timeline.wordmark) / _Timeline.wordmarkLength).clamp(0.0, 1.0);
    if (word <= 0) return;
    canvas.save();
    canvas.translate(
      (size.width - wordW) / 2,
      top + logoW + gap + (1 - AppMotion.enter.transform(word)) * gap,
    );
    canvas.scale(wordScale);
    canvas.drawPath(
      _wordmark,
      Paint()..color = AppPalette.brandCream.withValues(alpha: word * opacity),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SplashPainter old) => old.still != still;
}
