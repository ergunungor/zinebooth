import 'dart:math' as math;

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
/// altına yazı gelir; sonra kırmızı su gibi aşağı boşalır ve altından uygulama görünür.
///
/// iOS/Android'in sabit açılış ekranı aynı kırmızı ve logodur; geçiş kesintisizdir.
/// Kütüphane yüklenmeden su boşalmaz. Reduce Motion'da animasyon yok: logo ekranı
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
  static const double drain = 1.55;
  static const double drainLength = 1.0;
  static const double dropDelay = 0.15;
  static const double dropStep = 0.09;
  static const double dropHang = 0.35;

  /// Damlanın düşüşü: y = 4 + t² · [dropGravity] (prototip birimi, 160 yükseklik).
  static const double dropGravity = 420;

  /// Son damlanın ekranın altından çıktığı an (boşalma başından): splash ancak o
  /// zaman kalkar, damlalar yarıda kesilmez.
  static double get dropsEnd =>
      dropDelay +
      (_SplashPainter._dropCount - 1) * dropStep +
      dropHang +
      math.sqrt((_SplashPainter._proto.height + 8) / dropGravity);

  /// Reduce Motion'da logonun en az kalma süresi.
  static const double still = 0.6;
}

class _AppSplashState extends State<AppSplash>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<double> _time = ValueNotifier(0);
  bool _done = false;

  /// Su boşaldı: dokunuşlar uygulamaya geçer, kalan damlalar düşmeye devam eder.
  bool _released = false;

  /// Uygulama, splash kalkınca yeniden kurulmasın diye yerinde tutulur.
  final GlobalKey _app = GlobalKey();
  bool _flashed = false;

  /// Suyun boşalmaya başladığı an; kütüphane hazır olmadan başlamaz.
  double? _drainStart;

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
    if (_drainStart == null && s >= _Timeline.drain && _ready) {
      _drainStart = s;
    }
    _time.value = s;
    final start = _drainStart;
    if (start == null) return;
    if (!_released && s >= start + _Timeline.drainLength) {
      setState(() => _released = true);
    }
    if (s >= start + _Timeline.dropsEnd) _finish();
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
          AbsorbPointer(absorbing: !_released, child: app),
          IgnorePointer(
            child: ExcludeSemantics(
              child: CustomPaint(
                painter: _SplashPainter(
                  time: _time,
                  drainStart: () => _drainStart,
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
    required this.drainStart,
    required this.still,
  }) : super(repaint: time);

  final ValueListenable<double> time;
  final double? Function() drainStart;
  final bool still;

  static final List<Path> _frames = BrandMarks.symbolFrames();
  static final Path _symbol = BrandMarks.symbol();
  static final Path _wordmark = BrandMarks.wordmark();

  /// Prototipin birimleri: dalga ve damla ölçüleri 90×160'lık tuvalde ayarlandı.
  static const Size _proto = Size(90, 160);

  /// Logo genişliği (ekran genişliğinin oranı). Logo ekranın tam ortasındadır: iOS'un
  /// sabit açılış ekranındaki logoyla aynı yer ve boy (LaunchScreen.storyboard).
  static const double _logoWidth = 0.42;
  static const double _wordmarkWidth = 0.46;
  static const double _gap = 0.035;

  static const int _dropCount = 5;
  static final List<(double, double)> _drops = () {
    final random = math.Random(7);
    return [
      for (var i = 0; i < _dropCount; i++)
        (8 + random.nextDouble() * 74, 0.8 + random.nextDouble() * 1.1),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final s = time.value;
    final unit = size.height / _proto.height;
    final start = drainStart();
    final drain = start == null
        ? 0.0
        : ((s - start) / _Timeline.drainLength).clamp(0.0, 1.0);
    // Önce yavaş, sonra yerçekimiyle hızlanan boşalma.
    final eased =
        drain * drain * (3 - 2 * drain) * 0.35 + drain * drain * drain * 0.65;
    final level = (-14 + eased * (_proto.height + 40)) * unit;
    final amp = (1.2 + math.sin(drain * math.pi) * 4.5) * unit;

    _water(
      canvas,
      size,
      level - 2.5 * unit + math.sin(s * 4) * 1.2 * unit,
      s * 0.9,
      amp * 1.3,
      1.7,
      AppPalette.brandRedDeep,
    );
    _water(canvas, size, level, s, amp, 0, AppPalette.ember);
    if (start != null) _dropsAt(canvas, size, s - start);

    // Logo ve yazı suyla batar, hafifçe sallanır.
    final logoW = size.width * _logoWidth;
    final logoScale = logoW / BrandMarks.symbolSize.width;
    final wordW = size.width * _wordmarkWidth;
    final wordScale = wordW / BrandMarks.wordmarkSize.width;
    final gap = size.height * _gap;
    final groupH = logoW + gap + BrandMarks.wordmarkSize.height * wordScale;
    final top = (size.height - logoW) / 2;
    final opacity = drain > 0 ? math.max(0.0, 1 - drain * 1.6) : 1.0;
    if (opacity <= 0) return;

    canvas.save();
    final center = Offset(size.width / 2, top + groupH / 2);
    canvas.translate(center.dx, center.dy + eased * 1.15 * groupH);
    canvas.rotate(math.sin(s * 3.5) * drain * 4 * math.pi / 180);
    canvas.translate(-center.dx, -center.dy);
    final cream = Paint()
      ..color = AppPalette.brandCream.withValues(alpha: opacity);

    canvas.save();
    canvas.translate((size.width - logoW) / 2, top);
    canvas.scale(logoScale);
    canvas.drawPath(_symbol, cream);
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
    if (word > 0) {
      canvas.save();
      canvas.translate(
        (size.width - wordW) / 2,
        top + logoW + gap + (1 - AppMotion.enter.transform(word)) * gap,
      );
      canvas.scale(wordScale);
      canvas.drawPath(
        _wordmark,
        Paint()
          ..color = AppPalette.brandCream.withValues(alpha: word * opacity),
      );
      canvas.restore();
    }
    canvas.restore();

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

  /// Üç dalganın toplamı: tekdüze bir sinüs yerine düzensiz bir su yüzeyi.
  void _water(
    Canvas canvas,
    Size size,
    double level,
    double s,
    double amp,
    double seed,
    Color color,
  ) {
    if (level >= size.height + amp) return;
    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, level);
    const step = 4.0;
    for (var x = 0.0; x <= size.width + step; x += step) {
      final p = x / size.width * _proto.width;
      final y =
          level +
          amp *
              (math.sin(p * 0.075 + s * 5.2 + seed) * 0.6 +
                  math.sin(p * 0.16 - s * 7.1 + seed * 2) * 0.3 +
                  math.sin(p * 0.31 + s * 11 + seed) * 0.1);
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  /// Üst kenarda asılı kalıp düşen damlalar.
  void _dropsAt(Canvas canvas, Size size, double sinceDrain) {
    final unitX = size.width / _proto.width;
    final unit = size.height / _proto.height;
    final paint = Paint()..color = AppPalette.ember;
    for (var i = 0; i < _drops.length; i++) {
      final a = sinceDrain - _Timeline.dropDelay - i * _Timeline.dropStep;
      if (a <= 0) continue;
      final (x, r) = _drops[i];
      final hang = math.min(a / _Timeline.dropHang, 1.0);
      final fall = a - _Timeline.dropHang;
      final y = a < _Timeline.dropHang
          ? 2 + hang * 2
          : 4 + fall * fall * _Timeline.dropGravity;
      final stretch = a < _Timeline.dropHang ? 1 + hang * 0.6 : 1.5;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x * unitX, y * unit),
          width: r * 2 * unit,
          height: r * 2 * stretch * unit,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SplashPainter old) => old.still != still;
}
