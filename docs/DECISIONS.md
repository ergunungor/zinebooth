# Teknik kararlar

Ergün'ün onayladığı kararlar (2026-12-08). Bir karar değişirse bu dosya güncellenir.

| # | Konu | Karar |
|---|---|---|
| 1 | Şablon modeli | Şablonlar **JSON asset** dosyalarında, tipli Dart modeline okunur. Ölçüler tuval biriminde: baskıda **milimetre** (A5, 148 × 210), sosyal biçimlerde 1 birim = 10 px (bkz. 13). Ekran, PDF ve PNG yalnızca ölçekler. |
| 2 | PDF üretimi | Ortak **çizim listesi**: model → metin, görsel, yol komutları. Bir çizici Flutter'a, biri `pdf` paketine çizer. Metin satırları bir kez hesaplanır, iki çizici aynı satırları kullanır. Bulanık gölge gibi PDF'te karşılığı olmayan efektler tasarımda kullanılmaz. |
| 3 | Kitapçık dizilimi | UI ve PDF'ten bağımsız **saf Dart fonksiyonu**, birim testli. Notlar sayfasıyla tamamlama da ayrı bir saf fonksiyon. |
| 4 | Fotoğraflar | Seçicinin verdiği dosya **uygulamaya kopyalanır**, ayrıca küçük önizleme üretilir. 2. adımda gerçek iPhone'da doğrulandı (aşağıda). |
| 5 | Yerel saklama | Her dergi bir klasör: `issue.json` + `photos/`. Güvenli yazma ve şema sürümü. Ayarlar `shared_preferences`. |
| 6 | State | `ChangeNotifier` + `InheritedWidget` (iAgree'deki gibi, paketsiz). |
| 7 | Dosya yapısı | `lib/core/` (design_system, domain, data, page_engine, pdf) + `lib/features/`. |
| 8 | Baskıda pul kenarı | Tırtık boyunca ince `line` rengi kontur. İlk baskı testinde `kraft` zeminle karşılaştırılabilir. |
| 9 | Pul özelleştirme | Dikey dilimde yalnızca başlık ve damga aç/kapa. Model kenar tipi ve kağıt rengini baştan taşır. |
| 10 | Varyantlar (A1) | Her varyant ayrı şablon dosyası; ortak `family` alanıyla gruplanır (ör. `stamps_2`, `stamps_4`, `stamps_6` → `stamps`). |
| 11 | Öğe tipleri (B1) | Anlamlı öğeler: `photo`, `text`, `stamp`, `postmark`, `rule`. Motor her birini çizmeyi bilir, ayarlar JSON'dan gelir. Yeni süsleme türü kod ister. Genel yapı taşları için bkz. karar 23. |
| 12 | Sayfa metin stilleri (C3) | Adlandırılmış stiller ayrı JSON dosyasında (`assets/templates/page_styles.json`), boyutlar punto. Şablonlar stile adla başvurur. |
| 13 | Tuval biçimi (D1) | Her şablon bir biçim taşır: `a5` (baskı, PDF), `story` 9:16, `post` 4:5, `square` 1:1 (PNG). Ölçü ve güvenli alan biçimden gelir; motor ve model ortak. |
| 14 | Sosyal içerik kaynağı (R1) | Sosyal içerik derginin bir çıktısıdır; fotoğraf ve bilgiler dergiden gelir. |
| 15 | Sosyal içerik zamanı (S1) | Model şimdi hazır; sosyal şablonlar ve PNG dışa aktarma baskı diliminden hemen sonra (PRODUCT.md §10, faz 3). |
| 16 | Video (V1) | Şimdilik yalnızca durağan görsel. Video PRODUCT.md §11'de "gelecekte". |
| 17 | Ekran önizlemesi (A) | Önizleme dosyası üretilmez; ekran orijinal JPEG'i gereken boyutta çözer. 6. adımda gerçek cihazda 40–50 fotoğrafla ölçülür; yavaşsa native küçük resim (iOS/Android) eklenir. Modeldeki `preview` alanı isteğe bağlı. |
| 18 | Navigasyon | Üç sekme: **Ana sayfa · Albümler · Özelleştir**. Arayüzde "albüm" denir; kodda model adı `Issue` kalır (albüm = dergi/sayı). Her sekme kendi gezinme geçmişini korur. |
| 19 | Sekme düzeni (Öneri 2) | iOS 26 düzeni: solda cam sekme kapsülü, sağda ayrı yuvarlak dolu "+" (yeni albüm). Ana sayfa "Devam et" kartı ve "Son pullar" ile açılır. Görsel: `docs/concept/nav_proposals.png`. |
| 20 | Liquid glass | `liquid_glass_renderer` (sabit sürüm), yalnızca yüzen öğelerde (sekme kapsülü, "+" butonu, ileride üst çubuk). Tek kaynak `AppGlass`; "Saydamlığı Azalt" açıksa ya da renderer desteklemiyorsa yarı opak düz yüzey. Cam yalnızca arayüzdedir, baskıya girmez. |
| 21 | Özelleştir | Pul ve photobooth **stil şablonları** (kenar tipi, kağıt rengi, damga). Dergi sayfaları bu stilleri kullanır. Veri modeli ve editör N2'de ayrıca kararlaştırılır. |
| 22 | Albüm temaları | Tema ayrı bir JSON dosyası (`theme_*.json`, `index.json` → `themes`): ad, açıklama, açılış sayfaları (`startPages`) ve kullanılabilir sayfalar (`pages`). Albüm temasını `issue.json`'da `theme` alanında taşır; alan yoksa `classic`. Alan isteğe bağlı olduğu için şema sürümü artmadı. İlk tema Hava Postası (8 sayfa), sonra Mevsim ve Kolaj Defteri. |
| 23 | Yapı taşları ve sayfa anahtarları | Temaya özel öğe tipi yerine genel yapı taşları: `stripes` (çapraz şerit, ör. hava postası kenarı), `box` (dolgu, düz ya da kesik çerçeve, bilet çentiği), `lines` (yazı satırları). Her öğe `when: {toggle, on}` ile bir sayfa anahtarına bağlanabilir; varsayılan şablonun `toggles` alanında, kullanıcının seçimi `IssuePage.toggles`'da. Örnek: bilet kapatılınca yerine not alanı gelir. Yeni otomatik alanlar: `dateRange`, `photoCount`, `cityCount`, `pageNumber`. |
| 24 | Albüm ekranları (prototip) | Yeni albüm formunda ad + tema (kapak, yazılan adla canlı çizilir; hazır olmayan tema "Yakında"). Oluşturulan albüm hemen açılır. Albüm ekranı sayfaları basılı dergi gibi karşılıklı gösterir (kapak sağda, arka kapak solda tek). Büyük sayfa kaydırılır; dokunma alanları şablon öğelerinden gelir: fotoğraf yuvası ve pul → fotoğraf seç, metin ve pul başlığı → düzenle; sayfa ayarlarında şablon anahtarları ve pul damgaları. Çıkarken kullanılmayan fotoğraflar silinir. Kırpma, sayfa ekleme/silme/sıralama, şehir bulma ve PDF sonraki adımlar. |
| 25 | Kenara kadar fotoğraf | Kullanıcı kararı: gerçek dergi hissi için şart. A5'e 3 mm taşma payı (`CanvasFormat.bleed`). Fotoğraf, kutu ve şerit güvenli alanı aşabilir; aştığı kenarda taşma payının sonuna kadar gitmeli. Metin ve diğer öğeler güvenli alanda. Ekranda sayfa kenarında kesilir. Fotoğraf üstündeki metinler editörde düzenlenebilir (metin hedefleri fotoğrafların üstünde). |
| 26 | Mevsim teması ve dergi metni | Konsepte göre 9 şablon (`seasons_*`), açılışta 8 sayfa / 16 fotoğraf. Fotoğraflı sayfalar kenara kadar ve bitişik, yazılar fotoğrafın üstünde. Yeni yapı taşları: `contents` (otomatik içindekiler), metinde `columns`, `dropCap`, `toc`, `photo`. Yeni otomatik alanlar: `season` (fotoğraf tarihlerinin ortancası), `photoCountLine`, `cityCountLine`, `photoLabel` (künye). Yazı rengi: her metin için ayrı, 6 renklik baskı paleti (`AppPalette.textChoices`) ya da şablondaki renk; `issue.json` sayfasında isteğe bağlı `colors` alanı, şema sürümü artmadı. |
| 27 | Okuma PDF'i | Kesim boyutunda A5, taşma payı yok (matbaa seçeneği sonra). Çizim listesi `pdf` paketiyle vektörel çizilir (`lib/core/pdf/`); her harf ekrandaki konumuna, gömülü fontla (Inter'e düşme kuralı aynı). Fotoğraflar basıldıkları en büyük boyuta göre 300 dpi'ye küçültülür (`flutter_image_compress`, kalite 92); küçük fotoğraf orijinal JPEG olarak, EXIF yönüyle girer. Sayfa düzeni okuma ekranıyla aynı fonksiyondan (`layoutIssuePage`). Albüm ekranının sağ üstünde paylaş butonu: iOS paylaşım sayfası (Dosyalara Kaydet dahil, ayrı indirme yok). |
| 28 | Dergi temaları: Yaşam ve Sanat | Mevsim'in yerine **Yaşam** (kimlikler `seasons_*` korunur) ve yeni **Sanat** (`art_*`). Yeni fontlar: Libre Caslon Display/Text, Hanken Grotesk, Bodoni Moda, Archivo Expanded, Figtree (OFL, Google Fonts statik TTF). Ailenin kalınlık/italikleri `AppFonts.faces`; stil kalınlığı 100–900, doğrulama dosyası olmayanı reddeder. Yeni yapı taşı `gradient` (doğrusal karartma, dairesel ışıma; PDF'te renk shading + luminosity yumuşak maske, bantlanmasız). Koşul `when: {filled: id}`: metin boşsa öğe çizilmez. Yeni otomatik alanlar (`AlbumStats`): `distanceKm`, `earliestTime`, `latestTime`, `dayCount`, `photoDay`, `photoMonth`, `tripDay`, `topMonth`, `topMonthCountLine`, `busiestDay`, `busiestDayCountLine`, `albumYear`, `topCity`/`topCityLine` (`rank` ile), `issueNumber`. Rakamlar yalnızca albümdeki fotoğraflardan. |
| 29 | Yılımız teması | 12 sayfalık hediye "yıl özeti" albümü (`year_*`, `theme_year.json`); kavram ve kararlar `TEMPLATES_AND_PRINT.md`'de. Palete gece renkleri: `night`, `fog`, `flare`, `ember`, `blush`, `glow`, `deepBlue`, `mist` (kullanıcının yazı rengi seçeneklerine girmez). Fotoğraf yuvasında `shape: circle` (ekranda ve PDF'te aynı elips kırpma, PDF'te vektörel). Dairesel `gradient`'e isteğe bağlı `center` ve `radius`: ışıma sayfa köşesinden taşar, çizim yine kutuyla (taşma payı) sınırlı. Yeni otomatik alanlar `nextYear`, `photoDayMonth`; `albumYear` tarihli fotoğraf yoksa albümün oluşturulduğu yıla düşer. Aylara kendiliğinden fotoğraf yerleştirme kapsam dışı. |
| 30 | Kitapçık PDF'i | Kullanıcı seçimi 1A, 2A, 3A. Eksik sayfalar arka kapaktan önce notlar sayfasıyla tamamlanır; her temanın kendi notlar sayfası (`theme_*.json` → `notes`; yoksa ortak `notes`); paylaş butonu Okuma PDF'i / Baskı kitapçığı menüsü açar, kitapçıkta önce baskı rehberi. Yatay A4'e iki A5, aynı çizim fonksiyonu, sayfa başına kesim kırpması (`PdfPagePainter.addSheet`). Creep yok. Ayrıntı: `TEMPLATES_AND_PRINT.md` §3. |
| 31 | Fotoğraf kadrajı | Kullanıcı seçimi 1B, 2A, 3A. İlk kırpma yüze göre: cihazdaki yüz algılama (iOS Vision, Android `FaceDetector`), paket yok, fotoğraf cihazdan çıkmaz; yüz yoksa orta. Dolu yuvaya dokununca tam ekran kadraj düzenleyici (sürükle, iki parmakla 1–5×, merkeze yapışma, sıfırla, değiştir). Yuva hep dolu (zoom ≥ 1). Hesap `PageLayoutEngine.coverRect` ile ekran ve PDF'le ortak (`CropMath`); baskı 200 dpi altına düşünce uyarı. |
| 32 | Pul tipleri | Sekiz tip: klasik, hava postası, yuvarlak, sticker, minimal, biniş kartı, gece, riso (`StampStyle`). Şablonda `style` varsayılanı (yoksa klasik); kullanıcı sayfa ayarlarında seçer: "Hepsi aynı tip" açıkken tek seçim bütün pullara, kapalıyken pul pul (`IssuePage.stampStyles`). Yerleşim `StampGeometry.layoutFor`, çizim `stamp_styles.dart`; ekran ve PDF aynı çizim listesi. Riso'da fotoğraf kendi renginde (seçim 2A). Damga yalnızca klasik, hava postası, yuvarlak ve sticker'da; minimal, biniş kartı ve gece tarih/şehri kendi düzeninde gösterir. Özelleştir > Pul stilleri ekranında seçilen tip yeni albüm ve pul tabakalarının varsayılanıdır (`prefs.json`). Baskı notu: gece ve riso dolu zeminli, fotokopide toner yoğun. |
| 33 | Pul tabakası | Fotoğraflardan çıkartma kâğıdına basılan pul tabakası. Albümle aynı kayıt sistemi, `Issue.kind = stampSheet` (alan yoksa albüm). Dikey A4 (`CanvasFormat.a4`, 8 mm kenar, taşma payı yok), üç boyut: küçük 20, orta 12, büyük 6 pul (`sheet_small/medium/large.json`, `family: sheet`). Her pulun 2 mm dışında kesik kesim çizgisi (`StampElement.cut`); boş pul basılmaz, ekranda yalnızca yeri görünür. Fotoğraflar boş pullara sırayla dolar, yer kalmazsa aynı boyutta yeni sayfa açılır; kaldırılan pulun boşalan sayfası silinir. Pula dokunmak albümdeki düzenleyiciyi açar (kadraj, başlık, tip; kadraj ekranında "Kaldır"). PDF okuma PDF'i olarak paylaşılır. Tabakalar albüm listelerinde, ana sayfada ve sayı numarasında sayılmaz. "Albüme pul sayfası ekle" akışı kaldırıldı. |

## 2. adım sonuçları: seçici ve metadata (gerçek iPhone, 2026-12-08)

- Konum, orijinal fotoğrafta varsa geliyor; fotoğraf izni (`requestFullMetadata`) gerekmiyor.
- Tarih geliyor; çekildiği yerin duvar saati olarak okunuyor.
- Çözünürlük korunuyor (12 MP ve 24 MP küçültülmeden geldi).
- Biçim her zaman JPEG: seçici HEIC'i JPEG'e çeviriyor. `pdf` paketi JPEG'i yeniden kodlamadan gömebildiği için bu uygun.
- Bilgisi olmayan fotoğrafta (internetten/WhatsApp'tan) alanlar boş kalıyor, hata yok.
- Sonuç: `NSPhotoLibraryUsageDescription` gereksiz; 6. adımda kaldırılacak.

## 5. adım notu: fotoğraf yönü

- Flutter, EXIF yönünü (telefon dik tutulmuş) hem görseli çözerken hem ölçüsünü okurken uyguluyor; `widthPx`/`heightPx` ekranda görünen ölçüdür (`test/fixtures/exif_rotated.jpg` ile test edildi).
- **8. adımda dikkat:** PDF'e JPEG yeniden kodlanmadan gömülürken aynı yön uygulanmalı.

## Onaylı paketler (dikey dilim)

`pdf`, `image_picker`, `exif`, `geocoding`, `path_provider`, `share_plus`, `flutter_image_compress` (karar 27), ve localization için `flutter_localizations` + `intl`.

## Diğer

- Paket adı geçici olarak `zine`, bundle id `com.ergunungor.zine`. Uygulama adı belli olunca değişir.
- Sayfa metinlerinde fontta olmayan karakter (ör. `→` Instrument Serif, Caveat ve Libre Caslon'da yok) uygulamayla gelen Inter'e düşer, sistem fontuna değil. PDF çizici de aynı kuralı uygulamalı.
- Büyük harf için `toUpperCase()` yerine dile duyarlı tek bir yardımcı fonksiyon kullanılır.
- Perfora konsept görselleri `docs/concept/` altındadır ve görsel referanstır: albüm (`album.png`), pul oluşturma (`stamp_create.png`), paylaşma (`share.png`). Sekmeler artık kapsamda (karar 18–19); çıkartma siparişi kapsam dışı.
