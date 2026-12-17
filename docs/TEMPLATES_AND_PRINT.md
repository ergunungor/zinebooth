# [UYGULAMA ADI]: Şablonlar ve Baskı

Şablon tasarlarken, PDF üretirken ya da baskıyla ilgili herhangi bir şey yaparken bu dosyaya uyulur.

---

## 1. Görsel dil

Kağıt, posta ve eski dergi estetiği. Daha önce hazırlanmış "Perfora" mockup'ı referanstır.

### Renkler (başlangıç paleti, token olarak tanımlanır)

| Token | Değer | Kullanım |
|---|---|---|
| paper | `#F5EFE3` | Ana zemin, kağıt |
| card | `#FFFDF8` | Pul kağıdı, kartlar |
| ink | `#2A2420` | Ana metin, posta damgası |
| inkMuted | `#6B625A` | İkincil metin |
| line | `#D9CFBF` | Çizgiler, çerçeveler |
| postalRed | `#C8432B` | Vurgu, birincil aksiyon |
| postalBlue | `#2E5A87` | İkincil vurgu |
| kraft | `#C9A57A` | Alternatif kağıt tonu |

### Tipografi

| Rol | Font | Not |
|---|---|---|
| Display, dergi başlıkları | Instrument Serif | Kapak logosu, sayfa başlıkları |
| Arayüz ve gövde | Inter | Uygulama arayüzü, uzun metin |
| El yazısı notlar | Caveat | Sayfalardaki küçük notlar (eski temalar) |

Temaların kendi fontları (karar 28; hepsi OFL, sabit kalınlıklı TTF, ekran ve PDF aynı dosya):

| Tema | Başlık | Metin | Etiket |
|---|---|---|---|
| Yaşam | Libre Caslon Display | Libre Caslon Text (düz, italik) | Hanken Grotesk |
| Sanat | Bodoni Moda (400, italik, 600) | Hanken Grotesk | Hanken Grotesk |
| Yılımız | Archivo Expanded (800, 900) | Figtree | Instrument Serif italik (dilekler, notlar, mektup; el yazısı yerine) |

Bir ailenin hangi kalınlık ve italikleri olduğu `AppFonts.faces`'te; şablon stili yalnızca dosyası olanı kullanabilir (doğrulama).

- Fontlar uygulamaya gömülür ve PDF'e de gömülür. Türkçe karakterler (ç, ğ, ı, İ, ö, ş, ü) hem ekranda hem PDF'te test edilir.
- Arayüz dili sade ve modern; asıl karakter dergi sayfalarında.

---

## 2. Sayfa ölçüleri

- **Sayfa boyutu:** A5, 148 × 210 mm, dikey.
- **Güvenli alan:** Her kenardan **10 mm** içeride. Önemli metin ve yüzler bu alanın dışına taşmaz.
- **Taşma payı (bleed):** 3 mm. Sadece okuma PDF'inin matbaa için hazırlanan sürümünde kullanılır.
- **Çözünürlük:** Fotoğraflar baskıda **300 DPI** hedefler. A5 tam sayfa için bu yaklaşık 1748 × 2480 piksel demek.
- **Düşük çözünürlük uyarısı:** Bir fotoğraf yuvasındaki fotoğrafın etkin çözünürlüğü 200 DPI'ın altına düşerse kullanıcıya küçük bir uyarı gösterilir ("Bu fotoğraf baskıda bulanık çıkabilir"). **Varsayım:** eşik 200 DPI.
- **Renk:** RGB ile çalışılır. Ekrandaki renklerin baskıda biraz farklı çıkabileceği kabul edilir. Palet, baskıda iyi duran tonlardan seçilir.

### Ev ve fotokopici baskısı için kritik kural

Ev yazıcıları ve fotokopi makinelerinin çoğu kağıdın kenarına kadar basamaz, kenarlarda birkaç milimetrelik basılamayan bir alan kalır. Bu yüzden:
- **Metin, yüz ve önemli her şey güvenli alanın içinde kalır.** Basılamayan kenar şeridine yalnızca fotoğraf ya da zemin düşer.
- **Kenara kadar fotoğraf (karar 25):** Fotoğraf, kutu ve şerit öğeleri kenara kadar uzanabilir. Güvenli alanı aştıkları her kenarda 3 mm taşma payının sonuna kadar gitmek zorundadırlar (kenardan birkaç mm içeride biten fotoğraf baskıda beyaz şerit bırakır). Doğrulayıcı bunu denetler.
- Ekranda ve ev baskısında taşma payı sayfa kenarında kesilir; ev yazıcısı fotoğrafın en dış birkaç mm'sini basamaz, bu kabul edilir. Matbaa PDF'i taşma payıyla basılır.
- Fotoğrafın üstüne metin yazılabilir; metin yine güvenli alanda kalır ve editörde fotoğraftan önce dokunulur.

### Sosyal biçimler

Sosyal şablonlar aynı şablon modelini ve aynı çizim motorunu kullanır; çıktı PDF değil PNG'dir. İç birim 1 birim = 10 piksel (genişlik 108 birim = 1080 px).

| Biçim | Oran | Piksel | Güvenli alan (birim) |
|---|---|---|---|
| Story / Reels / TikTok | 9:16 | 1080 × 1920 | üst 25, alt 34, sol 6, sağ 12 |
| Gönderi | 4:5 | 1080 × 1350 | her kenar 6 |
| Kare | 1:1 | 1080 × 1080 | her kenar 6 |

Güvenli alanlar 2026-12-17'de doğrulandı: Instagram story üst ve altta ~250 px, TikTok üst 108, alt 320, sol 60, sağ 120 px (beğeni ve yorum düğmeleri) ister. Story değerleri ikisini birden karşılar. Resmî piksel şablonu yayımlanmadığı için değerler arayüz değiştikçe gözden geçirilir.

---

## 3. PDF türleri

### Okuma PDF'i
- Sayfalar okuma sırasına göre: kapak, 2, 3, ..., arka kapak.
- Her PDF sayfası bir A5 sayfa.
- Telefonda okumak, paylaşmak ya da matbaada bastırmak için.

### Kitapçık (booklet) PDF'i
- Her PDF sayfası, **yatay bir A4** kağıdın bir yüzü. Üzerinde yan yana iki A5 sayfa var.
- Sayfalar **baskı sırasına** dizilir: Çift taraflı basılıp, üst üste konulup, ortadan katlanınca sayfalar doğru sırada okunur.
- Toplam sayfa sayısı `N`, 4'ün katı olmalıdır (bkz. `PRODUCT.md` bölüm 6).

**Dizilim kuralı** (`N` toplam sayfa, sayfalar 1'den `N`'ye numaralı, `k` = 0, 1, ..., N/4 − 1 her bir A4 yaprak):

| A4 yaprak `k` | Sol | Sağ |
|---|---|---|
| Ön yüz | `N − 2k` | `1 + 2k` |
| Arka yüz | `2 + 2k` | `N − 1 − 2k` |

Örnek, `N = 8`:
- Yaprak 1 ön: **8 | 1**, arka: **2 | 7**
- Yaprak 2 ön: **6 | 3**, arka: **4 | 5**

Bu mantık ayrı, saf (UI'dan bağımsız) bir fonksiyon olarak yazılır ve **birim testlerle** doğrulanır (N = 4, 8, 12, 16).

**Baskı ayarı:** A4, çift taraflı, **kısa kenardan çevirme**, %100 ölçek ("sayfaya sığdır" kapalı). Bu bilgiler uygulamadaki baskı rehberinde de yazar.

**Uygulamadaki karşılığı (karar 30):**
- Dizilim `lib/core/pdf/booklet_order.dart` (saf fonksiyon, testli), PDF `lib/core/pdf/booklet_pdf.dart`.
- Her PDF sayfası yatay A4 (297 × 210 mm); iki A5 sayfa ortada yan yana, katlama çizgisi tam ortada. Her sayfa kendi kesim alanında kırpılır; taşma payına uzanan öğe komşu sayfaya geçmez. Sayfalar okuma PDF'iyle ve ekranla aynı çizim fonksiyonundan gelir.
- Sayfa sayısı 4'ün katı değilse eksikler **arka kapaktan hemen önce** notlar sayfasıyla tamamlanır (albüm arka kapakla bitmiyorsa sona). Notlar sayfası temanın `notes` alanından; yoksa ortak `notes` şablonu (noktalı kâğıt). Notlar sayfası kullanıcının ekleyebileceği sayfalarda görünmez.
- Katlamada iç sayfaların taşmasını dengeleme (creep) yapılmaz; sayfa sayısı az.
- Paylaş butonu alttan menü açar: **Okuma PDF'i** ya da **Baskı kitapçığı**. Kitapçıkta önce baskı rehberi (yaprak sayısı, eklenecek notlar sayfası, fotokopiciye söylenecekler), sonra paylaşım sayfası.
- **Doğrulanmadı:** gerçek baskı. Fotokopicide çift taraflı basılıp katlanarak sıra ve ön-arka hizası kontrol edilmeli.

---

## 4. Şablon modeli

Bir şablon şunları tanımlar:
- **id** ve görünen ad (iki dilde)
- **Tür:** kapak, iç sayfa, arka kapak
- **Fotoğraf yuvaları:** Sayfa içindeki konum ve boyut (sayfaya oranla ya da milimetre cinsinden), şekil (dikdörtgen, pul, şerit karesi), çerçeve stili
- **Metin alanları:** Konum, stil (token), varsayılan metin, otomatik dolum kaynağı (ör. posta damgası için tarih ve şehir)
- **Süslemeler:** Posta damgası, washi bant, tırtıklı kenar, çizgiler gibi dekoratif öğeler
- **Arka plan:** Kağıt rengi ya da dokusu

Metin alanlarının dergi özellikleri (karar 26): `columns` (1–3 sütun, metin sütundan sütuna akar), `dropCap` (2–5 satırlık büyük ilk harf), `toc` (`title`/`subtitle`: içindekiler sayfasında listelenir), `photo` (künye, tarih ve şehir bu yuvanın fotoğrafından dolar). `contents` öğesi içindekileri çizer: satır yüksekliğine göre kutuya sığdığı kadar satır, sayfa numarası, başlık, alt satır. Kullanıcı her metnin rengini baskıya uygun 6 renkten seçebilir (`IssuePage.textColors`).

Şablonlar veri dosyalarında tanımlanır. Bir şablon, ekranda ve PDF'te **aynı modelden** çizilir.

---

## 5. MVP şablonları

### Kapak
- Büyük dergi başlığı (Instrument Serif), dergi logosu gibi
- "Sayı 03" ve tarih
- Tek büyük kapak fotoğrafı
- 1–3 kısa kapak yazısı. Otomatik öneri: "Bu sayıda: 3 şehir, 47 fotoğraf."

### Tam sayfa fotoğraf
- Güvenli alan içinde tek büyük fotoğraf
- İsteğe bağlı küçük bir alt yazı

### Kolaj
- 2, 3 ve 4 fotoğraflık birer düzen (her biri ayrı bir şablon ya da bir şablonun varyantı)
- İsteğe bağlı başlık

### Pul sayfası
- Sayfaya yerleşmiş **2, 4 ya da 6 pul** (varyant)
- Her pul:
  - Tırtıklı kenar (perforasyon), kağıt rengi zemin
  - İçinde fotoğraf
  - Altında kısa başlık ve küçük bir numara ("No. 024")
  - Üzerinde, isteğe bağlı **posta damgası:** daire içinde şehir ve tarih, yanında dalgalı çizgiler. Otomatik dolar.
- Pullar hafif rastgele açılarla yerleştirilebilir (−3° ile +3° arası). **Varsayım:** açı şablonda sabit tanımlı, her açılışta değişmez.
- **Pul tipleri (karar 32):** klasik, hava postası, yuvarlak, sticker, minimal, biniş kartı, gece, riso. Görsel: `docs/concept/stamps/`. Şablonda `"style"` ile varsayılan verilir; kullanıcı sayfa ayarlarından hepsini birden ya da pul pul değiştirir. Otomatik bilgiler fotoğraftan gelir: minimalde gün, ay ve şehir; biniş kartında "nereye" (şehir), "nereden" kullanıcının yazdığı; gecede yıl ve ay. Barkod pul numarasından sabit üretilir.
- **Pul tabakası (karar 33):** dikey A4 çıkartma kâğıdı, 8 mm kenar, taşma payı yok. Küçük 20, orta 12, büyük 6 pul; pullar düz, aralarında 6 mm, her birinin 2 mm dışında kesik kesim çizgisi. %100 ölçekle basılır.
- **Photobooth şerit tabakası (karar 34):** dikey A4 çıkartma kâğıdı, 8 mm kenar, taşma payı yok. tek sıra 4 şerit, her biri 44×172 mm, sayfanın üstüne yaslı, aralarında 6 mm, 2 mm dışında kesik kesim çizgisi. Şerit oranı (~1:3,9) dört kare artı başlık bandından gelir; değişirse stil çizimleri (`booth_styles.dart`, 33 mm genişliğe göre ölçekli) yeniden kontrol edilmeli. Kabin, Gazete ve Riso fotoğrafları baskıda da dönüştürülmüş basılır.

### Photobooth sayfası
- **1 ya da 2 dikey şerit** (varyant)
- Her şerit: alt alta **4 kare** fotoğraf, beyaz ya da siyah çerçeve, altında tarih ve kısa yazı
- Klasik fotoğraf kabini şeridi hissi

### Metin sayfası
- Bir alıntı ya da kısa bir yazı
- Büyük tipografi, isteğe bağlı küçük bir fotoğraf

### Notlar sayfası
- Çizgili ya da noktalı, el ile yazmak için
- Sayfa sayısını 4'ün katına tamamlamak için de kullanılır

### Arka kapak
- Küçük bir fotoğraf ya da sadece renk
- Dergi adı, sayı ve dekoratif bir posta damgası
- İsteğe bağlı küçük not: "[UYGULAMA ADI] ile yapıldı"

### Tema: Hava Postası (karar 22)
Görsel: `docs/concept/album_templates.png`, uygulamadaki çizim `docs/concept/airmail_pages.png`. Kırmızı-lacivert çapraz şerit (`postalRed`, `card`, `postalBlue`), pullar, damgalar, Caveat el yazısı notlar. Şablonlar `airmail_*`, aile `airmail`. Açılış sırası:

1. **Kapak:** üst ve alt şerit, büyük başlık, sayı satırı ve "PAR AVION", büyük pul, el yazısı not.
2. **Bilet + fotoğraf:** "Yolculuk bileti" kutusu (çentikli, kesik ayraçlı), kullanıcının yazdığı rota (ör. `IST → LIS`), tarih aralığı, fotoğraf ve şehir sayısı otomatik. `ticket` anahtarı kapatılınca bilet yerine not alanı gelir; seyahat dışı albümler için.
3. **4 pul** ve kısa not.
4. **Tam fotoğraf**, üstünde damga, altında not.
5. **2 pul** ve yanında satırlı not alanı.
6. **6 pul.**
7. **Büyük pul** ve not.
8. **Zarf (arka kapak):** kesik çerçeveli pul yeri, damga, "Alıcı" ve satırlı adres, başlık, şeritler.

İç sayfalarda sağ altta iki haneli sayfa numarası. Şeritler ve bütün öğeler güvenli alanın içindedir; kenara taşan şerit artık mümkün (karar 25) ama baskı testinden sonra değerlendirilecek.

### Tema: Yaşam (karar 26, 28)
Görsel: `docs/concept/magazine_page_types.png` 1. satır, çıktı `docs/concept/living_theme_render.png`. Kinfolk/Cereal gibi bağımsız yaşam dergisi: zarif serif, sakin ritim, kırık beyaz kağıt. Mevsim temasının yerini aldı; şablon kimlikleri (`seasons_*`, aile `seasons`) korundu, eski albümler kendiliğinden yeni görünüme geçer. Fotoğraflı sayfalar kenara kadar ve aralıksız (karar 25); fotoğraf üstündeki yazılar için kenarlarda hafif karartma (`gradient`), ortadaki başlık bandı yalnızca başlık yazılmışsa çizilir. Açılış (8 sayfa):

1. **Kapak:** tam sayfa fotoğraf, beyaz dergi logosu (albüm adı), sayı ve mevsim, italik kapak cümlesi, sağ altta fotoğraf/şehir sayısı.
2. **İçindekiler.**
3. **Tam sayfa:** isteğe bağlı başlık ve künye (bölüm açılışının sol sayfası).
4. **Yazı:** üstte albüm adı ve "1. gün", başlık, italik giriş, iki sütunlu metin (büyük ilk harf), alıntı ve küçük fotoğraf.
5. **Dörtlü.** 6. **Rakamlarla:** üstte fotoğraf; mesafe, en erken/en geç saat, fotoğraf, şehir, gün. 7. **İkili.** 8. **Arka kapak.**

Ayrıca eklenebilen: **Altılı**. Yeni albüme eklenemeyen ama eski albümler için duran: Bir büyük üç küçük, Liste.

### Tema: Sanat (karar 28)
Görsel: `docs/concept/magazine_page_types.png` 2. satır, çıktı `docs/concept/art_theme_render.png`. i-D/Apartamento gibi cesur sanat dergisi: dev Bodoni rakamlar, kalın başlıklar, siyah, beyaz ve fotoğrafın renkleri. Şablonlar `art_*`, aile `art`. Açılış (8 sayfa): **Kapak** (beyaz dev başlık, italik cümle, büyük sayı numarası, karartmalı), **Gün açılışı** (fotoğrafın günü dev rakamla, ay ve kaçıncı gün, italik cümle, altta iki fotoğraf), **İkili**, **Tam sayfa**, **Dörtlü**, **Rakamlarla** (iki sütun), **Altılı**, **Arka kapak** (siyah zemin).

### Tema: Yılımız (karar 29)
Görsel: `docs/concept/new_year_wrapped_bright.png` ve `new_year_pages.png`, çıktı `docs/concept/our_year_render.png`. Sevgiliye ya da arkadaşa hediye edilen "yıl özeti" albümü (Wrapped havası). Gece laciverti zemin (`night`), beyaz yazı, tek vurgu parlak kırmızı (`flare`); köşelerden taşan kırmızı ve mavi halkalı ışımalar (dairesel `gradient`, merkezi sayfa dışında olabilir). Her sayfanın üstünde albüm adı çerçeveli etiket olarak ("DENİZ & EGE"); isim bir kez yazılır. Şablonlar `year_*`, aile `year`. Açılış (12 sayfa, sırası değiştirilebilir; mektup varsayılan olarak sonda):

1. **Kapak:** albümün yılı, halkalı yuvarlak fotoğraf (`shape: circle`), "Bizim yılımız", fotoğraf sayısı.
2. **Rakamlarla yılımız:** fotoğraf, gün, şehir, kilometre; en çok fotoğraf çekilen gün.
3. **Yılın ayı:** en çok fotoğraf çekilen ay, dört fotoğraf.
4. **Gittiğimiz yerler:** en çok fotoğraflanan dört şehir sırayla (fotoğraf ve gün sayısı); fotoğrafı kullanıcı seçer. "En sevdiğimiz yerler" bu sayfayla birleşti.
5. **Yılın kareleri:** kenara kadar altı fotoğraf, ortada "Top 6".
6. **Beraber yediklerimiz:** bir büyük, dört küçük fotoğraf.
7. **Yılın fotoğrafı:** tam sayfa, çekildiği gün ve bir cümle.
8. **Ay ay:** on iki ay için birer fotoğraf (ay adlı yuvalar; kullanıcı seçer).
9. **Bu yılın ilkleri:** notlu, eğik üç polaroid.
10. **Dileklerimiz:** bir sonraki yıl büyük, dört numaralı dilek.
11. **Mektup:** iki polaroid, hitap, mektup, imza.
12. **Arka kapak.**

Fotoğraf yokken yıl, albümün oluşturulduğu yıldır. Koyu zemin bol mürekkep ister: fotoğraf baskısı ya da dijital baskı önerilir, ev yazıcısında koyulaşabilir.

### Rakamlar (Yaşam, Sanat, Yılımız)
Yalnızca albüme eklenen fotoğraflardan hesaplanır, galerinin tamamından değil (albüm "bizim" fotoğraflarımız). Bilgisi olmayan fotoğraf o rakama katılmaz; hesaplanamayan rakam boş kalır ve etiketi de gizlenir (`when: {filled}`). Mesafe kuş uçuşudur, gerçek yoldan kısadır. Yüzde kullanılmaz (Türkçe ek sayıya göre değişir); "47 fotoğraf" gibi sayı yazılır.

---

## 6. Kontrol listesi (her şablon ve PDF değişikliğinde)

- Ekrandaki sayfa ile PDF'teki sayfa aynı mı?
- Metinler ve yüzler güvenli alanın içinde mi?
- Türkçe karakterler PDF'te doğru mu?
- Fotoğraflar 300 DPI'a yakın mı, düşük çözünürlük uyarısı doğru çalışıyor mu?
- Kitapçık PDF'i basılıp katlandığında sayfa sırası doğru mu?
- **Gerçek baskı testi:** Önemli değişikliklerden sonra PDF bir yazıcıda ya da fotokopicide basılıp kontrol edilir. Bu kontrolü Ergün yapar; sen neyin kontrol edileceğini listele.
