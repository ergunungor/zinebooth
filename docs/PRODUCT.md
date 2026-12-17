# [UYGULAMA ADI]: Ürün Dokümanı

Bu dosya ürünün tek doğru kaynağıdır. **"Varsayım"** diye işaretli maddeler henüz kesinleşmedi: makul bir varsayılanla uygula, değeri tek bir yerden değiştirilebilir tut ve bu dosyada güncelle.

---

## 1. Vizyon

> **Fotoğraflarını hazır şablonlarla kendi dergine dönüştür, sonra onu gerçek bir dergi gibi bas.**

Kullanıcı telefonundaki fotoğraflardan küçük bir dergi (zine) oluşturur: bir kapak, fotoğraf sayfaları, pul sayfaları, photobooth sayfaları. Bitirdiğinde dergiyi PDF olarak alır. Bu PDF'i herhangi bir fotokopicide bastırıp, katlayıp, zımbalayıp elinde gerçek bir dergi tutabilir.

**Neden fiziksel çıktı önemli:** İlk kullanıcı geri bildirimi şuydu: "Sadece dijital olsa beni çekmez." Uygulamanın asıl değeri, ekranda başlayıp elde biten bir şey üretmesi.

**Görsel his:** Kağıt, posta, eski dergi. Sıcak, estetik, el yapımı hissi veren ama düzenli. Modern bir uygulama arayüzü, içinde basılı bir şeyin hissi.

---

## 2. Hedef kullanıcı

- **Birincil:** Journaling ve scrapbook yapanlar. Estetiğe önem veren, anılarını fiziksel olarak biriktirmeyi seven, defter dolduran kişiler.
- **Tema olarak:** Gezginler. Bir seyahatten sonra o seyahatin dergisini çıkarmak, ürünün en güçlü kullanım senaryolarından biri.
- **Global hedef.** Arayüz Türkçe ve İngilizce.

---

## 3. Temel kavramlar

| Kavram | Açıklama |
|---|---|
| **Dergi (Issue)** | Kullanıcının oluşturduğu bir dergi. Adı, sayı numarası, tarihi ve sayfaları vardır. Örnek: "Lizbon · Sayı 03". |
| **Sayfa** | Derginin bir sayfası. Her sayfa bir şablon kullanır. |
| **Şablon** | Bir sayfanın düzeni: fotoğraf yuvaları, metin alanları, süslemeler. Ayrıntılar `TEMPLATES_AND_PRINT.md`'de. |
| **Fotoğraf yuvası** | Şablondaki fotoğraf yeri. Kullanıcı buraya fotoğraf koyar, kırpar, kaydırır, yakınlaştırır. |
| **Metin alanı** | Şablondaki yazı yeri: başlık, alt başlık, kısa yazı, posta damgası. Bazıları otomatik dolar. |

---

## 4. Kullanıcı akışları

### Uygulama yapısı

Uygulama üç sekmeden oluşur. Sekmeler altta yüzen bir cam çubukta durur, yanında kırmızı yuvarlak "+" düğmesi vardır.

- **Ana sayfa:** Ay başlığının altında, en son düzenlenen albüm için "Devam et" kartı ve baskı için kaç sayfa eksik olduğu görünür. Pulların fotoğrafı olduğunda "Son pullar" şeridi çıkar.
- **Albümler:** Bütün albümler (albüm = dergi), son düzenlenen önce. Buradan albüm açılır ve silinir.
- **Özelleştir:** Pul ve photobooth sayfaları için stil şablonları. Bu stiller albüm sayfalarında seçilir. Şablon düzeni veriyle tanımlıdır; stil yalnızca görünüşü değiştirir.
  - **Sayfalarım:** Story ya da gönderi boyutunda serbest sayfalar. Kullanıcı arka plan seçer (krem kağıt, kraft, gece, posta kırmızısı, hava postası, defter), üstüne istediği kadar pul ve şerit ekler, sürükler, döndürür, büyütüp küçültür; altına isteğe bağlı bir yazı yazar ve sayfayı PNG olarak paylaşır. "Tek pul yap" ve "Tek şerit yap" kısayolları içinde tek bir öğeyle başlayan sayfa açar. Sayfalar albüm gibi yedeklenir.

"+" her sekmeden yeni albüm açar; Özelleştir'deyken oluşturulursa Albümler'e geçilir. Her sekme kendi gezinme geçmişini korur. Cam yalnızca yüzen öğelerde kullanılır ve hiçbir zaman basılmaz.

### Dergi oluşturma
1. Kullanıcı "Yeni dergi" der.
2. Dergiye bir ad verir. Sayı numarası otomatik gelir (her yeni dergi bir öncekinin bir fazlası).
3. Dergi bir **kapak** ve bir **arka kapak** ile başlar.

### Sayfa ekleme ve düzenleme
1. Kullanıcı "Sayfa ekle" der ve şablon seçicide şablonları görür.
2. Seçtiği şablonun yuvalarına galeriden fotoğraf ekler.
3. Fotoğrafı yuvanın içinde kaydırıp yakınlaştırarak kırpar.
4. Metin alanlarını düzenler. Otomatik dolan alanları değiştirebilir.
5. Sayfaları sürükleyerek yeniden sıralar, kopyalar ya da siler.

### Önizleme
Albüm ekranında karşılıklı sayfalar yan yana (spread) gösterilir. Sayfa çevirmeli ayrı bir okuma modu yok (2026-12-17'de kapsamdan çıkarıldı).

### Dışa aktarma
Kullanıcı iki PDF türünden birini seçer (ayrıntılar `TEMPLATES_AND_PRINT.md`'de):
- **Okuma PDF'i:** Sayfalar sırayla. Telefonda okumak, paylaşmak ya da matbaada bastırmak için.
- **Kitapçık PDF'i:** Sayfalar baskı sırasına dizilmiş, her A4 yaprağın iki yüzüne ikişer A5 sayfa. Fotokopicide bastır, katla, zımbala.

Kitapçık PDF'i seçildiğinde uygulama **basit bir baskı rehberi** gösterir: "Fotokopiciye şunu söyle: A4, çift taraflı, kısa kenardan çevir. Sonra ortadan katla ve zımbala."

### Paylaşma ve sosyal içerik
Dergiden Instagram ve TikTok için içerik çıkarılır. Sosyal içerik **derginin bir çıktısıdır**: ayrı bir proje değil, "bu sayıdan story çıkar". Fotoğraflar, damgalar ve sayı bilgisi dergiden gelir.
- **Sosyal şablonlar:** Sosyal biçimlere özel tasarlanmış şablonlar (ör. "Bu ay şimdiye kadar" story'si). Biçimler: story (9:16), gönderi (4:5), kare (1:1), çok görselli kaydırmalı gönderi (carousel).
- **Tek sayfa paylaşma:** Bir dergi sayfasını ya da kapağı görsel olarak paylaşma.
- **Serbest sayfa:** Albümden bağımsız, Özelleştir > Sayfalarım'da yapılan story ya da gönderi (bkz. Uygulama yapısı).
- Çıktı durağan görseldir (PNG). Video şimdilik yok (bkz. bölüm 11).

---

## 5. Otomatik bilgiler

Fotoğrafların içindeki tarih ve konum bilgisi kullanılır:
- **Posta damgası:** Pul sayfalarındaki damgaya fotoğrafın tarihi ve şehri otomatik yazılır. Örnek: "LİZBON · 14 EYL 2026".
- **Kapak yazıları:** Kapakta otomatik özet önerilir. Örnek: "Bu sayıda: 3 şehir, 47 fotoğraf."
- **Dergi tarihi:** Fotoğrafların tarih aralığından önerilir.

Kurallar:
- Kullanıcı her otomatik metni değiştirebilir.
- Konum bilgisi yoksa yalnızca tarih kullanılır. Tarih de yoksa alan boş kalır ya da kullanıcıya sorulur.
- Koordinattan şehir adı bulmak internet gerektirebilir. İnternet yoksa yalnızca tarih kullanılır. Fotoğrafın kendisi hiçbir zaman gönderilmez.

---

## 6. Sayfa sayısı kuralı

- Kullanıcı istediği kadar sayfa ekleyebilir.
- Kitapçık baskısında toplam sayfa sayısı **4'ün katı** olmak zorundadır (kapak ve arka kapak dahil).
- Sayı 4'ün katı değilse, dışa aktarırken uygulama eksik sayfaları tamamlar. **Varsayım:** Boş sayfa yerine dekoratif bir "notlar" sayfası eklenir ve kullanıcı dışa aktarmadan önce bundan haberdar edilir.
- Editörde, kaç sayfa daha eklerse sayının tamamlanacağı küçük bir ipucuyla gösterilir (ör. "1 sayfa daha ekle, dergi tamamlansın").

---

## 7. Veri ve gizlilik

- Her şey cihazda saklanır. Hesap yok, sunucu yok.
- Fotoğraflar hiçbir yere yüklenmez.
- **Varsayım:** Dergi silinirse kullanıcının galerisindeki orijinal fotoğraflar etkilenmez.
- İleride iCloud yedeği eklenebilir (şimdi değil).

---

## 8. MVP kapsamı

### Olacaklar
- Dergi oluşturma, adlandırma, otomatik sayı numarası
- Şablonlar (liste `TEMPLATES_AND_PRINT.md`'de): kapak, tam sayfa fotoğraf, kolaj, pul sayfası, photobooth sayfası, metin sayfası, arka kapak, notlar sayfası
- Fotoğraf ekleme, yuva içinde kırpma (kaydırma ve yakınlaştırma)
- Metin düzenleme
- Otomatik posta damgası ve kapak önerileri
- Sayfa sıralama, kopyalama, silme
- Dergi önizleme (karşılıklı sayfalar)
- Okuma PDF'i ve kitapçık PDF'i
- Baskı rehberi
- Tek sayfayı görsel olarak paylaşma
- Sosyal şablonlar (story, gönderi, kare, carousel) ve PNG olarak dışa aktarma
- Türkçe ve İngilizce

### Olmayacaklar
- Ödeme, abonelik, hesap, bulut
- Baskı siparişi ve kargo
- Kesim makinesi dosyaları, mini yazıcı ölçüleri
- Yapay zeka özellikleri
- Kameradan canlı photobooth çekimi (bkz. bölüm 11)

---

## 9. Dikey dilim (vertical slice)

İlk hedef, uçtan uca çalışan küçük bir dilim:
1. Bir dergi oluştur
2. Üç şablon: **kapak**, **tam sayfa fotoğraf**, **pul sayfası**
3. Fotoğraf ekleme ve kırpma
4. Otomatik posta damgası (tarih; konum varsa şehir)
5. **Okuma PDF'i** ile dışa aktarma
6. PDF'i bastırıp kalitesini gerçekten kontrol etmek

Bu dilimden sonra en kritik test: **PDF'i bir fotokopicide bastırmak.** Renkler, netlik ve kenar boşlukları baskıda doğru çıkıyorsa diğer şablonlara ve kitapçık PDF'ine geçilir.

---

## 10. Geliştirme fazları

1. **Foundation:** Proje, mimari, tema, localization, veri modeli, şablon modeli (sosyal biçimler dahil)
2. **Dikey dilim:** Bölüm 9
3. **Sosyal çıktı:** Sosyal şablonlar, PNG dışa aktarma, paylaşma. Baskı testinden hemen sonra.
4. **Kitapçık:** Kitapçık PDF'i, sayfa sayısı kuralı, baskı rehberi
5. **Şablonların tamamı:** Kolaj, photobooth, metin, arka kapak, notlar
6. **Editör deneyimi:** Sayfa sıralama, otomatik kapak önerileri
7. **Polish:** Localization QA, farklı ekran boyutları, performans (büyük fotoğraflar), erişilebilirlik, baskı testleri

---

## 11. Gelecekte (mimari izin vermeli, şimdi yapma)

- **Canlı photobooth:** Kameradan geri sayımla art arda 4 fotoğraf çekip doğrudan şerit oluşturmak.
- **Şablon paketleri:** Yeni temalar ve stiller, ileride ücretli olabilir.
- **Mini yazıcı ve kesim makinesi çıktıları.**
- **Baskı siparişi.**
- **iCloud yedeği.**
- **Dergiyi bir bağlantıyla dijital olarak paylaşma.**
- **Sticker'lar:** "I ♥ Roma" gibi şehir sticker'ları (şehir fotoğraf konumundan gelir) ve etiketler. Kullanıcı sayfada serbestçe yerleştirir ve döndürür; bunun için sayfaya kullanıcı öğeleri katmanı gerekir (Kolaj Defteri etiketleriyle ortak). Tescilli logoların görünümü kopyalanmaz, kendi tipografimiz kullanılır.
- **Video:** TikTok ve Reels için kısa video (sayfa çevirme animasyonu, müzik). Çizim modeli kare kare çizilebilir tutulur.

Şablonların veriyle tanımlanması, şablon paketlerinin ileride kod değişikliği olmadan eklenebilmesi için önemli.
