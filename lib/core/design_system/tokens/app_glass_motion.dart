import 'package:motor/motor.dart';

/// Cam sekme çubuğunun yayları. Değerler iOS 27 sekme çubuğuna göre ayarlıdır
/// (liquid_glass_renderer örneği). Reduce Motion açıkken bileşen [none] kullanır.
abstract final class AppGlassMotion {
  /// Parmağı takip ederken.
  static const Motion follow = Motion.interactiveSpring(snapToEnd: true);

  /// Bırakınca sekmeye oturma: hafif sekerek.
  static const Motion settle = Motion.bouncySpring(snapToEnd: true);

  /// Büyütecin büyümesi ve çubuğun şişmesi: taşmasız.
  static const Motion thickness = Motion.smoothSpring(
    duration: Duration(milliseconds: 300),
    snapToEnd: true,
  );

  /// Hızlanırken büyütecin yassılaşması.
  static const Motion squash = Motion.cupertino(
    duration: Duration(milliseconds: 150),
  );

  /// Büyütecin şeklinin dinlenmeye dönmesi (bir kez geçip geri gelir).
  static const Motion recover = Motion.cupertino(
    duration: Duration(milliseconds: 618),
    bounce: .45,
  );

  /// Reduce Motion: anında.
  static const Motion none = Motion.none();
}
