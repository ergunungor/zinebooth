/// Font aileleri. Ekran ve PDF aynı dosyaları kullanır (assets/fonts/).
///
/// Dosyalar sabit kalınlıklı (variable değil): `pdf` paketi variable fontun yalnızca
/// varsayılan kalınlığını çizebildiği için. Bir ailenin hangi kalınlık ve italikleri
/// olduğu [faces]'te; şablon stilleri yalnızca bunları kullanabilir.
abstract final class AppFonts {
  /// Display, dergi başlıkları; Yılımız'da el yazısı notlar (italik). Yalnızca 400.
  static const String serif = 'InstrumentSerif';

  /// Arayüz ve gövde. 400, 500, 600.
  static const String sans = 'Inter';

  /// El yazısı notlar (eski temalar). Yalnızca 400.
  static const String hand = 'Caveat';

  /// Yaşam Dergisi: logo ve başlıklar. Yalnızca 400.
  static const String caslonDisplay = 'LibreCaslonDisplay';

  /// Yaşam Dergisi: gövde metni. 400, düz ve italik.
  static const String caslonText = 'LibreCaslonText';

  /// Dergi temaları: etiketler, üst bilgi, künyeler. 400, 500, 600.
  static const String hanken = 'HankenGrotesk';

  /// Sanat Dergisi: dev başlık ve rakamlar. 400 (düz, italik), 600.
  static const String bodoni = 'BodoniModa';

  /// Yılımız: geniş ve kalın rakamlar, başlıklar. 800, 900.
  static const String archivoWide = 'ArchivoExpanded';

  /// Yılımız: etiketler ve kısa metinler. 400, 500, 600.
  static const String figtree = 'Figtree';

  /// Şablon verisindeki font adları → aile.
  static const Map<String, String> byName = {
    'serif': serif,
    'sans': sans,
    'hand': hand,
    'caslonDisplay': caslonDisplay,
    'caslonText': caslonText,
    'hanken': hanken,
    'bodoni': bodoni,
    'archivoWide': archivoWide,
    'figtree': figtree,
  };

  /// Aile → dosyası olan (kalınlık, italik) çiftleri.
  static const Map<String, Set<(int, bool)>> faces = {
    serif: {(400, false), (400, true)},
    sans: {(400, false), (500, false), (600, false)},
    hand: {(400, false)},
    caslonDisplay: {(400, false)},
    caslonText: {(400, false), (400, true)},
    hanken: {(400, false), (500, false), (600, false)},
    bodoni: {(400, false), (400, true), (600, false)},
    archivoWide: {(800, false), (900, false)},
    figtree: {(400, false), (500, false), (600, false)},
  };
}
