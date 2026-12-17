import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// Hareket token'ları. Reduce Motion'a duyarlıdır:
/// erişim için [AppMotion.of] kullanılır.
@immutable
class AppMotion {
  const AppMotion._({
    required this.reduceMotion,
    required this.fast,
    required this.standard,
    required this.emphasis,
    required this.expressive,
    required this.springSnappy,
    required this.springStandard,
    required this.springBouncy,
    required this.springSnappyCurve,
    required this.springStandardCurve,
    required this.stagger,
  });

  /// Reduce Motion kapalı.
  static final AppMotion regular = AppMotion._(
    reduceMotion: false,
    fast: const Duration(milliseconds: 120),
    standard: const Duration(milliseconds: 200),
    emphasis: const Duration(milliseconds: 300),
    expressive: const Duration(milliseconds: 600),
    springSnappy: _spring(stiffness: 439, ratio: 0.9),
    springStandard: _spring(stiffness: 195, ratio: 0.85),
    springBouncy: _spring(stiffness: 158, ratio: 0.7),
    springSnappyCurve: SpringCurve(_spring(stiffness: 439, ratio: 0.9)),
    springStandardCurve: SpringCurve(_spring(stiffness: 195, ratio: 0.85)),
    stagger: const Duration(milliseconds: 45),
  );

  /// Reduce Motion açık: süreler 0, spring'ler aynı stiffness ile overshoot'suz (kritik sönüm).
  static final AppMotion reduced = AppMotion._(
    reduceMotion: true,
    fast: Duration.zero,
    standard: Duration.zero,
    emphasis: Duration.zero,
    expressive: Duration.zero,
    springSnappy: _spring(stiffness: 439, ratio: 1),
    springStandard: _spring(stiffness: 195, ratio: 1),
    springBouncy: _spring(stiffness: 158, ratio: 1),
    springSnappyCurve: SpringCurve(_spring(stiffness: 439, ratio: 1)),
    springStandardCurve: SpringCurve(_spring(stiffness: 195, ratio: 1)),
    stagger: Duration.zero,
  );

  /// `MediaQuery.disableAnimationsOf` açıksa [reduced], değilse [regular].
  static AppMotion of(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? reduced : regular;

  /// Component'lerin "uçmak yerine solsun" gibi dallanmaları için.
  final bool reduceMotion;

  /// Basma, renk değişimi, chip seçimi.
  final Duration fast;

  /// Fade, scrim, küçük layout değişimi.
  final Duration standard;

  /// Kart girişi, çıkışlar, ring ilerlemesi.
  final Duration emphasis;

  /// Sayfa çevirme gibi büyük geçişler.
  final Duration expressive;

  /// Basma dönüşü, chip genişliği.
  final SpringDescription springSnappy;

  /// Sheet, kart dönüşü, toast.
  final SpringDescription springStandard;

  /// Yalnızca tamamlanma anları (dergi PDF olarak hazır).
  final SpringDescription springBouncy;

  /// [springSnappy]'nin eğri hâli: `AnimatedSize` gibi yalnızca süre ve eğri alan
  /// animasyonlarda spring hissi için (chip genişliği). Süresi `springSnappyCurve.duration`;
  /// Reduce Motion'da süre 0 verilmelidir (bkz. [springSnappyDuration]).
  final SpringCurve springSnappyCurve;

  /// Liste girişinde ardışık öğeler arasındaki gecikme ([AppStaggerIn]).
  final Duration stagger;

  /// [springStandard]'ın eğri hâli: sheet ve toast girişi gibi yalnızca süre ve eğri alan
  /// animasyonlar için.
  final SpringCurve springStandardCurve;

  /// [springStandardCurve] ile birlikte kullanılacak süre; Reduce Motion'da 0.
  Duration get springStandardDuration =>
      reduceMotion ? Duration.zero : springStandardCurve.duration;

  /// Çıkışlar girişten %25 kısadır.
  Duration exitOf(Duration enter) =>
      Duration(microseconds: (enter.inMicroseconds * 0.75).round());

  /// [springSnappyCurve] ile birlikte kullanılacak süre; Reduce Motion'da 0.
  Duration get springSnappyDuration =>
      reduceMotion ? Duration.zero : springSnappyCurve.duration;

  /// Ekrana giren her şey.
  /// Geri alma çubuğunun ekranda kaldığı süre (Reduce Motion'dan bağımsız).
  static const Duration undoVisible = Duration(seconds: 4);

  static const Cubic enter = Cubic(0.16, 1, 0.3, 1);

  /// Ekrandan çıkan her şey.
  static const Cubic exit = Cubic(0.4, 0, 1, 1);

  /// Ekranda yer değiştiren şeyler.
  static const Cubic move = Cubic(0.65, 0, 0.35, 1);

  /// Alt sheet'in açılış ve kapanış eğrisi (iOS sheet'ine yakın): hızlı başlar, yumuşak
  /// durur; kapanışta da yavaş başlamadığı için ağır görünmez.
  static const Cubic sheet = Cubic(0.32, 0.72, 0, 1);

  /// Sheet açılışı: hareketi süreye yayar (ease-out quad). [enter] gibi ilk anda
  /// bitip fırlıyor gibi görünmez.
  static const Cubic sheetIn = Cubic(0.25, 0.46, 0.45, 0.94);

  static const Duration _sheetEnter = Duration(milliseconds: 360);
  static const Duration _sheetExit = Duration(milliseconds: 380);

  /// Sheet içeriğinin sheet'ten sonra belirmesi: gecikme ve süre.
  static const Duration _sheetContentDelay = Duration.zero;
  static const Duration _sheetContent = Duration(milliseconds: 300);

  /// İçerik belirmesinin gecikmesi; Reduce Motion'da 0.
  Duration get sheetContentDelay =>
      reduceMotion ? Duration.zero : _sheetContentDelay;

  /// İçerik belirmesinin süresi; Reduce Motion'da 0.
  Duration get sheetContent => reduceMotion ? Duration.zero : _sheetContent;

  /// Sheet açılışı; Reduce Motion'da 0.
  Duration get sheetEnter => reduceMotion ? Duration.zero : _sheetEnter;

  /// Sheet kapanışı; Reduce Motion'da 0.
  Duration get sheetExit => reduceMotion ? Duration.zero : _sheetExit;

  static SpringDescription _spring({
    required double stiffness,
    required double ratio,
  }) {
    return SpringDescription.withDampingRatio(
      mass: 1,
      stiffness: stiffness,
      ratio: ratio,
    );
  }
}

/// Bir spring'in 0'dan 1'e yerleşme hareketini [Curve] olarak verir.
///
/// `transform(t)`, spring'in `t * duration` anındaki konumudur; süre, spring'in yerleştiği
/// ana (varsayılan tolerans) kadardır. Sönüm oranı < 1 ise küçük bir taşma olabilir.
class SpringCurve extends Curve {
  SpringCurve(SpringDescription spring)
    : _simulation = SpringSimulation(spring, 0, 1, 0),
      duration = _settleTime(spring);

  final SpringSimulation _simulation;

  /// Spring'in yerleşme süresi.
  final Duration duration;

  static Duration _settleTime(SpringDescription spring) {
    final simulation = SpringSimulation(spring, 0, 1, 0);
    var ms = 0;
    while (!simulation.isDone(ms / 1000) && ms < 2000) {
      ms++;
    }
    return Duration(milliseconds: ms);
  }

  @override
  double transformInternal(double t) => _simulation.x(
    t * duration.inMicroseconds / Duration.microsecondsPerSecond,
  );
}
