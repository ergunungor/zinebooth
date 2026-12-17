import 'package:flutter/foundation.dart';

import '../canvas_format.dart';
import '../geometry.dart';
import '../json_reader.dart';
import '../localized_text.dart';

/// Şablonun dergideki yeri.
enum TemplateKind {
  cover,
  inner,
  back,

  /// Sosyal çıktı (story, gönderi, kare). Dergiye sayfa olarak eklenmez.
  social,
}

/// Otomatik dolan metin kaynakları (PRODUCT.md §5). Değerleri sayfa motoru üretir;
/// kullanıcı her zaman değiştirebilir.
enum AutoFill {
  /// Derginin adı ("Lizbon").
  issueTitle,

  /// "Sayı 03 · Eylül 2026".
  issueLine,

  /// Sayı numarası, iki haneli: "03".
  issueNumber,

  /// "Bu sayıda: 3 şehir, 47 fotoğraf."
  coverSummary,

  /// Yuvadaki fotoğrafın tarihi.
  photoDate,

  /// Yuvadaki fotoğrafın şehri; yoksa boş.
  photoCity,

  /// "[UYGULAMA ADI] ile yapıldı" (ARB'den).
  appCredit,

  /// Derginin fotoğraflarının tarih aralığı: "04–07 KAS". Tarih yoksa boş.
  dateRange,

  /// Dergideki fotoğraf sayısı: "47".
  photoCount,

  /// Fotoğraflardaki farklı şehir sayısı; şehir bilgisi yoksa boş.
  cityCount,

  /// Sayfanın dergideki numarası, iki haneli: "03".
  pageNumber,

  /// Albümün mevsimi ve yılı: "Kış 2026". Fotoğraf tarihlerinin ortancasından;
  /// tarih yoksa albümün oluşturulma tarihinden. Kuzey yarımküreye göre.
  season,

  /// Etiketli fotoğraf sayısı: "47 fotoğraf". Fotoğraf yoksa boş.
  photoCountLine,

  /// Etiketli şehir sayısı: "2 şehir". Şehir bilgisi yoksa boş.
  cityCountLine,

  /// Fotoğraf künyesi, müze etiketi gibi: "01 · Alfama, 21.40". Numara, fotoğrafın
  /// albümdeki sırası; şehir ve saat yoksa atlanır. Sayfada fotoğraf yoksa boş.
  photoLabel,

  /// Konumlu fotoğraflar arası toplam mesafe, km, binlik ayraçlı: "1.140".
  /// Kuş uçuşu; ikiden az konumlu fotoğraf varsa boş.
  distanceKm,

  /// Günün en erken fotoğraf saati: "06.40".
  earliestTime,

  /// Günün en geç fotoğraf saati: "23.58".
  latestTime,

  /// Fotoğraf çekilmiş farklı gün sayısı: "5".
  dayCount,

  /// Yuvadaki fotoğrafın ayın kaçında çekildiği: "12".
  photoDay,

  /// Yuvadaki fotoğrafın ayı: "Ağustos".
  photoMonth,

  /// Yuvadaki fotoğrafın albümdeki kaçıncı gün olduğu: "1. gün".
  tripDay,

  /// En çok fotoğraf çekilen ay: "Ağustos".
  topMonth,

  /// O aydaki fotoğraf sayısı: "47 fotoğraf".
  topMonthCountLine,

  /// En çok fotoğraf çekilen gün: "14 Ağustos".
  busiestDay,

  /// O gündeki fotoğraf sayısı: "38 fotoğraf".
  busiestDayCountLine,

  /// Albümün yılı (tarihlerin ortancası): "2026".
  albumYear,

  /// Albüm yılından bir sonraki yıl: "2027" (dilekler sayfası).
  nextYear,

  /// Yuvadaki fotoğrafın günü ve ayı: "12 Ağustos".
  photoDayMonth,

  /// En çok fotoğraf çekilen [TextFieldElement.rank]. şehir: "İzlanda".
  topCity,

  /// O şehirdeki fotoğraf ve gün sayısı: "96 fotoğraf · 5 gün".
  topCityLine,
}

/// Sıra numarası ([TextFieldElement.rank]) isteyen otomatik metinler.
const Set<AutoFill> rankedAutoFills = {AutoFill.topCity, AutoFill.topCityLine};

/// Metin alanının içindekiler sayfasındaki rolü: sayfanın başlığı ya da alt satırı.
enum TocRole { title, subtitle }

/// Metin hizası.
enum TextAlign2 { left, center, right }

/// Pulun kenar tipi. Dikey dilimde yalnızca [perforated] çizilir (karar 9).
enum StampEdge { perforated, scalloped, ticket }

/// Pulun görünümü (karar 32): kenar şekli ve iç yerleşim birlikte.
enum StampStyle {
  classic,
  airmail,
  round,
  sticker,
  minimal,
  boarding,
  night,
  riso,
}

/// Photobooth şeridinin görünümü (karar 34).
enum BoothStyle {
  classic,
  booth,
  film,
  ticket,
  pop,
  night,
  instant,
  riso,
  newspaper,
  airmail,
  sparkle,
}

/// Fotoğraf yuvasının biçimi; `circle` kutuya oturan elipstir (kare kutuda daire).
enum PhotoShape { rect, circle }

/// Çizginin deseni.
enum RuleStyle { solid, dotted }

/// Şablondaki bir öğe (DECISIONS.md, karar 11). Ölçüler tuval biriminde.
@immutable
sealed class TemplateElement {
  const TemplateElement({required this.id, required this.box, this.when});

  /// Sayfa içinde benzersiz. Kullanıcının içeriği (fotoğraf, metin) bu kimlikle eşleşir.
  final String id;
  final Box box;

  /// Yalnızca bu koşulda çizilir (sayfa anahtarına bağlı öğeler). Null: her zaman.
  final ElementCondition? when;

  static TemplateElement fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    final id = r.string('id');
    final box = Box.fromJson(r.raw('box'), '$path.box');
    final type = r.string('type');
    final when = r.has('when')
        ? ElementCondition.fromJson(r.raw('when'), '$path.when')
        : null;
    switch (type) {
      case 'photo':
        return PhotoSlotElement(
          id: id,
          box: box,
          when: when,
          shape: r.optEnum('shape', PhotoShape.values, PhotoShape.rect),
          source: r.has('source')
              ? AlbumSource.fromJson(r.raw('source'), '$path.source')
              : null,
        );
      case 'text':
        return TextFieldElement(
          id: id,
          box: box,
          when: when,
          style: r.string('style'),
          align: r.optEnum('align', TextAlign2.values, TextAlign2.left),
          maxLines: r.has('maxLines') ? r.integer('maxLines') : null,
          autoFill: r.has('autoFill')
              ? r.enumValue('autoFill', AutoFill.values)
              : null,
          defaultText: r.has('defaultText')
              ? LocalizedText.fromJson(
                  r.raw('defaultText'),
                  '$path.defaultText',
                )
              : null,
          placeholder: r.has('placeholder')
              ? LocalizedText.fromJson(
                  r.raw('placeholder'),
                  '$path.placeholder',
                )
              : null,
          toc: r.has('toc') ? r.enumValue('toc', TocRole.values) : null,
          columns: r.has('columns') ? r.integer('columns') : 1,
          columnGap: r.optNumber('columnGap', 5),
          dropCapLines: r.has('dropCap') ? r.integer('dropCap') : 0,
          photo: r.optString('photo'),
          rank: r.has('rank') ? r.integer('rank') : null,
          source: r.has('source')
              ? AlbumSource.fromJson(r.raw('source'), '$path.source')
              : null,
        );
      case 'stamp':
        return StampElement(
          id: id,
          box: box,
          when: when,
          edge: r.optEnum('edge', StampEdge.values, StampEdge.perforated),
          paper: r.optString('paper') ?? 'card',
          postmark: r.optBool('postmark', true),
          style: r.optEnum('style', StampStyle.values, StampStyle.classic),
          cut: r.optBool('cut', false),
        );
      case 'booth':
        return BoothElement(
          id: id,
          box: box,
          when: when,
          style: r.optEnum('style', BoothStyle.values, BoothStyle.classic),
          cut: r.optBool('cut', false),
          frames: r.has('frames')
              ? r.number('frames').round()
              : BoothElement.frameCount,
        );
      case 'postmark':
        return PostmarkElement(id: id, box: box, when: when);
      case 'rule':
        return RuleElement(
          id: id,
          box: box,
          when: when,
          color: r.optString('color') ?? 'line',
          weightPt: r.optNumber('weightPt', 0.5),
          style: r.optEnum('style', RuleStyle.values, RuleStyle.solid),
        );
      case 'stripes':
        return StripesElement(
          id: id,
          box: box,
          when: when,
          colors: r.list('colors', (v, p) {
            if (v is String) return v;
            throw JsonFormatException(p, 'renk adı bekleniyordu');
          }),
          stripeMm: r.optNumber('stripeMm', 3),
          angle: r.optNumber('angle', -45),
        );
      case 'box':
        return BoxElement(
          id: id,
          box: box,
          when: when,
          fill: r.optString('fill'),
          stroke: r.optString('stroke'),
          strokePt: r.optNumber('strokePt', 0.5),
          dashed: r.optBool('dashed', false),
          notchAt: r.has('notchAt') ? r.number('notchAt') : null,
          notchRadius: r.optNumber('notchRadius', 3),
        );
      case 'gradient':
        return GradientElement(
          id: id,
          box: box,
          when: when,
          shape: r.optEnum('shape', GradientShape.values, GradientShape.linear),
          from: r.optEnum('from', GradientEdge.values, GradientEdge.bottom),
          stops: r.list('stops', GradientStop.fromJson),
          centerX: r.has('center')
              ? JsonReader(r.raw('center'), '$path.center').number('x')
              : null,
          centerY: r.has('center')
              ? JsonReader(r.raw('center'), '$path.center').number('y')
              : null,
          radius: r.has('radius') ? r.number('radius') : null,
        );
      case 'lines':
        return LinesElement(
          id: id,
          box: box,
          when: when,
          spacingMm: r.number('spacingMm'),
          color: r.optString('color') ?? 'line',
          weightPt: r.optNumber('weightPt', 0.5),
        );
      case 'contents':
        return ContentsElement(
          id: id,
          box: box,
          when: when,
          numberStyle: r.string('numberStyle'),
          titleStyle: r.string('titleStyle'),
          subtitleStyle: r.optString('subtitleStyle'),
          rowHeight: r.number('rowHeight'),
          numberWidth: r.number('numberWidth'),
          ruleColor: r.optString('ruleColor'),
          placeholder: r.has('placeholder')
              ? LocalizedText.fromJson(
                  r.raw('placeholder'),
                  '$path.placeholder',
                )
              : null,
        );
      default:
        throw JsonFormatException(
          '$path.type',
          '"$type" geçersiz; photo, text, stamp, booth, postmark, rule, stripes, box, '
              'lines ya da contents olmalı',
        );
    }
  }
}

/// Sosyal şablonda içeriğin albümdeki kaynağı (karar 41): `"year_photo.photo"`,
/// albümün ilk `year_photo` sayfasının `photo` yuvası (ya da metni).
@immutable
class AlbumSource {
  const AlbumSource(this.templateId, this.key);

  factory AlbumSource.fromJson(Object? json, String path) {
    final raw = json is String ? json : null;
    final dot = raw?.indexOf('.') ?? -1;
    if (raw == null || dot <= 0 || dot == raw.length - 1) {
      throw JsonFormatException(path, '"şablon.anahtar" bekleniyordu');
    }
    return AlbumSource(raw.substring(0, dot), raw.substring(dot + 1));
  }

  final String templateId;
  final String key;
}

/// Kullanıcının fotoğraf koyduğu yuva.
class PhotoSlotElement extends TemplateElement {
  const PhotoSlotElement({
    required super.id,
    required super.box,
    super.when,
    this.shape = PhotoShape.rect,
    this.source,
  });

  final PhotoShape shape;

  /// Sosyal şablonda fotoğrafın alındığı albüm yuvası; boşsa albümün henüz
  /// kullanılmamış fotoğraflarından biri.
  final AlbumSource? source;
}

/// Metin alanı. Satırları sayfa motoru bir kez hesaplar (karar 2).
class TextFieldElement extends TemplateElement {
  const TextFieldElement({
    required super.id,
    required super.box,
    super.when,
    required this.style,
    this.align = TextAlign2.left,
    this.maxLines,
    this.autoFill,
    this.defaultText,
    this.placeholder,
    this.toc,
    this.columns = 1,
    this.columnGap = 5,
    this.dropCapLines = 0,
    this.photo,
    this.rank,
    this.source,
  });

  /// `page_styles.json` içindeki stil adı.
  final String style;
  final TextAlign2 align;

  /// Null: kutuya sığdığı kadar.
  final int? maxLines;

  /// Kullanıcı metni yoksa buradan dolar.
  final AutoFill? autoFill;

  /// Kullanıcı metni ve otomatik değer yoksa basılan metin.
  final LocalizedText? defaultText;

  /// Editörde boş alanın ipucu; **basılmaz**.
  final LocalizedText? placeholder;

  /// Doluysa, kullanıcının yazdığı metin içindekiler sayfasında bu rolde listelenir.
  final TocRole? toc;

  /// Metnin aktığı sütun sayısı (1–3) ve aralarındaki boşluk.
  final int columns;
  final double columnGap;

  /// Büyük ilk harfin kaç satır yüksekliğinde olduğu; 0 ise yok (2–5).
  final int dropCapLines;

  bool get isFlow => columns > 1 || dropCapLines > 0;

  /// Fotoğrafa bağlı otomatik metnin (künye, tarih, şehir) kaynağı olan yuva.
  /// Null: sayfadaki ilk dolu fotoğraf.
  final String? photo;

  /// Sıralı otomatik metinlerde ([rankedAutoFills]) kaçıncı öğe, 1'den.
  final int? rank;

  /// Sosyal şablonda, kullanıcı albümde yazdıysa alınan metin (karar 41).
  final AlbumSource? source;
}

/// İçindekiler: albümde başlığı yazılmış sayfaları sırayla, sayfa numarasıyla
/// listeler. Her satır [rowHeight] yüksekliğinde; sığmayan satırlar basılmaz.
/// Kullanıcı düzenlemez, sayfa başlıkları değişince kendiliğinden güncellenir.
class ContentsElement extends TemplateElement {
  const ContentsElement({
    required super.id,
    required super.box,
    super.when,
    required this.numberStyle,
    required this.titleStyle,
    this.subtitleStyle,
    required this.rowHeight,
    required this.numberWidth,
    this.ruleColor,
    this.placeholder,
  });

  final String numberStyle;
  final String titleStyle;

  /// Null: alt satır basılmaz.
  final String? subtitleStyle;
  final double rowHeight;

  /// Sayfa numarası sütununun genişliği.
  final double numberWidth;

  /// Satırların altındaki ince çizgi; null ise çizgi yok.
  final String? ruleColor;

  /// Hiç başlık yokken editörde görünen ipucu; **basılmaz**.
  final LocalizedText? placeholder;

  int get maxRows => (box.h / rowHeight + 1e-6).floor();
}

/// Pul ve damganın iç metinleri için sayfa motorunun kullandığı stil adları
/// (`page_styles.json` içinde tanımlı olmalı; doğrulayıcı kontrol eder).
abstract final class EngineStyles {
  static const String stampCaption = 'stampCaption';
  static const String stampNumber = 'stampNumber';
  static const String postmark = 'postmark';
  static const String stampDisplay = 'stampDisplay';
  static const String stampBig = 'stampBig';
  static const String stampLabel = 'stampLabel';
  static const String handNote = 'handNote';
  static const String masthead = 'boothMasthead';
}

/// Pul: tırtıklı kağıt + fotoğraf + başlık + numara + isteğe bağlı posta damgası.
///
/// İç yerleşimi (fotoğraf alanı, başlık bandı, damga konumu) sayfa motoru [box]'tan
/// hesaplar. Kullanıcı içeriği şu anahtarlarla eşleşir: fotoğraf `id`, başlık
/// `id.caption`, numara `id.number`, damga `id.postmark`.
class StampElement extends TemplateElement {
  const StampElement({
    required super.id,
    required super.box,
    super.when,
    this.edge = StampEdge.perforated,
    this.paper = 'card',
    this.postmark = true,
    this.style = StampStyle.classic,
    this.cut = false,
  });

  /// Çevresine kesik kesim çizgisi çizilir (pul tabakası, karar 33).
  final bool cut;

  final StampEdge edge;

  /// Şablondaki varsayılan tip; kullanıcı pul pul değiştirebilir.
  final StampStyle style;

  /// Kağıt rengi (palet adı).
  final String paper;

  /// Damga varsayılan olarak açık mı (kullanıcı kapatabilir).
  final bool postmark;

  String get captionKey => '$id.caption';
  String get numberKey => '$id.number';
  String get postmarkKey => '$id.postmark';

  /// Sayfadaki bütün pulların ortak baskı yazıları.
  static const String parAvionKey = 'stamp.parAvion';
  static const String fromLabelKey = 'stamp.fromLabel';
  static const String toLabelKey = 'stamp.toLabel';

  /// Çizilecek tip: sayfadaki seçim (`IssuePage.stampStyles`), yoksa şablondaki.
  StampStyle styleIn(Map<String, String> chosen) =>
      StampStyle.values.where((v) => v.name == chosen[id]).firstOrNull ?? style;

  /// Biniş kartı pulunda "nereden" metni.
  String get fromKey => '$id.from';

  /// Fotoğrafın şehri (biniş kartında "nereye", minimal pulda yer). Kullanıcı değiştirebilir.
  String get cityKey => '$id.city';

  /// Fotoğraf tarihinden otomatik: gün, ay adı, yıl.
  String get dayKey => '$id.day';
  String get monthKey => '$id.month';
  String get yearKey => '$id.year';
}

/// Photobooth şeridi (karar 34): alt alta 4 kare, altta başlık ve tarih. Kareler
/// `id.1` … `id.4` anahtarlarıyla fotoğraf alır; tarih ve yer ilk kareden gelir.
class BoothElement extends TemplateElement {
  const BoothElement({
    required super.id,
    required super.box,
    super.when,
    this.style = BoothStyle.classic,
    this.cut = false,
    this.frames = frameCount,
  });

  /// En çok kare sayısı; tabakadaki şeritler hep bu kadardır.
  static const int frameCount = 4;

  /// Şeritteki kare sayısı (1–4); kısa şerit aynı genişlikte, daha kısadır (karar 42).
  final int frames;

  /// [frames] karelik şeridin yüksekliği (mm), [width] genişliğinde. 4 karelik
  /// şeridin oranı 44:172; her eksik kare bir kare adımı (kare + aralık) kısaltır.
  static double heightFor(double width, int frames) {
    final s = width / 33;
    return width * 172 / 44 - (frameCount - frames) * 29.5 * s;
  }

  /// Şablondaki varsayılan stil; kullanıcı şerit şerit değiştirebilir.
  final BoothStyle style;

  /// Çevresine kesik kesim çizgisi çizilir (şerit tabakası).
  final bool cut;

  /// [i]. karenin fotoğraf anahtarı (1'den başlar).
  String frameKey(int i) => '$id.$i';
  List<String> get frameKeys => [for (var i = 1; i <= frames; i++) frameKey(i)];

  String get captionKey => '$id.caption';
  String get numberKey => '$id.number';
  String get cityKey => '$id.city';

  /// Klasik yerleşimde bir karenin kenarı (mm): şerit genişliği eksi iki kenar payı.
  /// Kadraj ekranının baskı çözünürlüğü uyarısı için.
  double get frameSideMm => box.w * 28 / 33;

  /// İlk karenin tarihinden otomatik: gün, ay numarası, ay adı, kısa ay adı, yıl.
  String get dayKey => '$id.day';
  String get monthNumberKey => '$id.monthNumber';
  String get monthKey => '$id.month';
  String get monthShortKey => '$id.monthShort';
  String get yearKey => '$id.year';

  /// Bilet stilinin etiketi ("Kabin · 3 poz"), kare sayısına göre.
  String get ticketKey => '$id.ticket';

  /// Sayfadaki bütün şeritlerin ortak baskı yazıları.
  static const String mastheadKey = 'booth.masthead';

  /// Çizilecek stil: sayfadaki seçim (`IssuePage.boothStyles`), yoksa şablondaki.
  BoothStyle styleIn(Map<String, String> chosen) =>
      BoothStyle.values.where((v) => v.name == chosen[id]).firstOrNull ?? style;
}

/// Tek başına posta damgası (ör. arka kapakta dekoratif). Şehir ve tarih derginin
/// fotoğraflarından dolar.
class PostmarkElement extends TemplateElement {
  const PostmarkElement({required super.id, required super.box, super.when});
}

/// Düz çizgi: kutunun yüksekliği 0 ise yatay, genişliği 0 ise dikey.
class RuleElement extends TemplateElement {
  const RuleElement({
    required super.id,
    required super.box,
    super.when,
    this.color = 'line',
    this.weightPt = 0.5,
    this.style = RuleStyle.solid,
  });

  final String color;
  final double weightPt;
  final RuleStyle style;
}

/// Öğenin ne zaman çizileceği. İki biçim:
/// - `{"toggle": "ticket", "on": true}`: sayfa anahtarına göre. Anahtarın varsayılanı
///   şablonun `toggles` alanındadır; kullanıcı sayfada değiştirir.
/// - `{"filled": "km"}`: o metin alanı doluysa (ör. rakam hesaplanamadıysa etiketi de
///   gizlemek için).
@immutable
class ElementCondition {
  const ElementCondition({this.toggle, this.filled, this.on = true})
    : assert((toggle == null) != (filled == null));

  factory ElementCondition.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    final toggle = r.optString('toggle');
    final filled = r.optString('filled');
    if ((toggle == null) == (filled == null)) {
      throw JsonFormatException(
        path,
        'toggle ya da filled alanlarından biri gerekli',
      );
    }
    return ElementCondition(
      toggle: toggle,
      filled: filled,
      on: r.optBool('on', true),
    );
  }

  final String? toggle;

  /// Metin alanı kimliği.
  final String? filled;
  final bool on;

  /// [texts]: sayfanın çözülmüş metinleri.
  bool matches(Map<String, bool> toggles, Map<String, String> texts) =>
      switch (toggle) {
        final t? => (toggles[t] ?? false),
        null => (texts[filled]?.trim().isNotEmpty ?? false),
      } ==
      on;
}

/// Yapı taşı (karar 23): kutuyu dolduran çapraz şerit deseni (ör. hava postası kenarı).
/// Renkler sırayla tekrar eder; her şerit [stripeMm] genişliğinde.
class StripesElement extends TemplateElement {
  const StripesElement({
    required super.id,
    required super.box,
    super.when,
    required this.colors,
    this.stripeMm = 3,
    this.angle = -45,
  });

  /// Palet adları.
  final List<String> colors;
  final double stripeMm;

  /// Şeritlerin yatayla açısı (derece).
  final double angle;
}

/// Yapı taşı (karar 23): dolgulu ve/veya çerçeveli kutu. [notchAt] verilirse üst ve alt
/// kenarda bilet çentikleri açılır (kutunun solundan mm).
class BoxElement extends TemplateElement {
  const BoxElement({
    required super.id,
    required super.box,
    super.when,
    this.fill,
    this.stroke,
    this.strokePt = 0.5,
    this.dashed = false,
    this.notchAt,
    this.notchRadius = 3,
  });

  /// Palet adı; null ise dolgu yok.
  final String? fill;

  /// Palet adı; null ise çerçeve yok.
  final String? stroke;
  final double strokePt;

  /// Çerçeve kesik çizgi mi.
  final bool dashed;
  final double? notchAt;
  final double notchRadius;
}

/// Gradyanın biçimi: kenardan kenara ya da kutunun ortasından dışa.
enum GradientShape { linear, radial }

/// Doğrusal gradyanın ilk durağının olduğu kenar.
enum GradientEdge { top, bottom, left, right }

/// Gradyan durağı: palet rengi, saydamlığı ve konumu (0 başlangıç, 1 bitiş).
@immutable
class GradientStop {
  const GradientStop({required this.color, this.opacity = 1, required this.at});

  factory GradientStop.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    return GradientStop(
      color: r.string('color'),
      opacity: r.optNumber('opacity', 1),
      at: r.number('at'),
    );
  }

  final String color;
  final double opacity;
  final double at;
}

/// Yapı taşı: renk geçişi. Fotoğraf üstündeki yazının okunması için karartma
/// (doğrusal, saydama doğru) ya da Yılımız'daki ışımalar (dairesel).
///
/// Doğrusalda ilk durak [from] kenarında, son durak karşı kenarda. Dairesel olanın
/// merkezi kutunun ortası, yarıçapı kısa kenarın yarısı; son durağın ötesi son
/// durağın rengidir. Kutu dışına çizilmez.
class GradientElement extends TemplateElement {
  const GradientElement({
    required super.id,
    required super.box,
    super.when,
    this.shape = GradientShape.linear,
    this.from = GradientEdge.bottom,
    required this.stops,
    this.centerX,
    this.centerY,
    this.radius,
  });

  final GradientShape shape;
  final GradientEdge from;
  final List<GradientStop> stops;

  /// Dairesel geçişin merkezi ve yarıçapı (tuval biriminde, sayfaya göre). Verilmezse
  /// kutunun ortası ve kısa kenarın yarısı. Merkez kutunun dışında olabilir: sayfanın
  /// köşesinden taşan ışıma böyle çizilir; çizim yine kutuyla sınırlıdır.
  final double? centerX;
  final double? centerY;
  final double? radius;
}

/// Yapı taşı (karar 23): elle yazmak için yatay satır çizgileri. İlk çizgi kutunun
/// tepesinden [spacingMm] aşağıda.
class LinesElement extends TemplateElement {
  const LinesElement({
    required super.id,
    required super.box,
    super.when,
    required this.spacingMm,
    this.color = 'line',
    this.weightPt = 0.5,
  });

  final double spacingMm;
  final String color;
  final double weightPt;
}

/// Bir sayfa ya da sosyal görsel düzeni (TEMPLATES_AND_PRINT.md §4).
@immutable
class Template {
  const Template({
    required this.id,
    required this.name,
    required this.kind,
    required this.format,
    required this.family,
    required this.background,
    required this.elements,
    this.toggles = const {},
  });

  factory Template.fromJson(Object? json, String path) {
    final r = JsonReader(json, path);
    final id = r.string('id');
    return Template(
      id: id,
      name: LocalizedText.fromJson(r.raw('name'), '$path.name'),
      kind: r.enumValue('kind', TemplateKind.values),
      format: r.enumValue('format', CanvasFormat.values),
      family: r.optString('family') ?? id,
      background: r.optString('background') ?? 'paper',
      elements: r.list('elements', TemplateElement.fromJson),
      toggles: r.has('toggles')
          ? r.map('toggles', (v, p) {
              if (v is bool) return v;
              throw JsonFormatException(p, 'true ya da false bekleniyordu');
            })
          : const {},
    );
  }

  final String id;
  final LocalizedText name;
  final TemplateKind kind;
  final CanvasFormat format;

  /// Varyantları gruplar (karar 10): `stamps_2`, `stamps_4` → `stamps`.
  final String family;

  /// Zemin rengi (palet adı).
  final String background;
  final List<TemplateElement> elements;

  /// Sayfa anahtarları ve varsayılanları (ör. `ticket: true`). Kullanıcının seçimi
  /// sayfada saklanır (`IssuePage.toggles`).
  final Map<String, bool> toggles;

  /// Kullanıcı içeriğinin bağlanabileceği tüm anahtarlar (pulların alt anahtarları dahil).
  List<String> get contentKeys => [
    for (final e in elements)
      ...switch (e) {
        StampElement() => [e.id, e.captionKey, e.numberKey, e.postmarkKey],
        BoothElement() => [...e.frameKeys, e.captionKey, e.cityKey],
        _ => [e.id],
      },
  ];
}
