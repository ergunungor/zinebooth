# [UYGULAMA ADI]: Claude çalışma rehberi

## Proje

Kullanıcının fotoğraflarını hazır şablonlarla **dergi sayfalarına** dönüştürdüğü bir uygulama. Kullanıcı kendi fotoğraf dergisini (zine) oluşturur: kapak, fotoğraf sayfaları, pul sayfaları, photobooth sayfaları. Sonra bunu **fiziksel bir dergi gibi basılabilecek PDF** olarak dışa aktarır.

- Flutter, iOS öncelikli, Android da desteklenir.
- Diller: **Türkçe ve İngilizce**, baştan itibaren.
- **Backend yok, hesap yok, ödeme yok.** Her şey cihazda çalışır ve cihazda saklanır.
- Çalışma adı: [UYGULAMA ADI] (henüz belli değil).

## Kaynaklar (kodlamadan önce oku)

- `docs/PRODUCT.md`: **Ürünün tek doğru kaynağı.** Kavramlar, kullanıcı akışları, MVP kapsamı, fazlar.
- `docs/TEMPLATES_AND_PRINT.md`: Şablonların tanımı, görsel stil, baskı ölçüleri ve kitapçık (booklet) kuralları. Şablon ya da PDF ile ilgili bir şey yapmadan önce oku.
- `docs/DECISIONS.md`: Onaylanmış teknik kararlar ve paketler.

Çelişki olursa öncelik: kullanıcının son mesajı > `PRODUCT.md` > `TEMPLATES_AND_PRINT.md` > senin tercihin.

## Roller

- **Ben (Ergün):** Product Owner ve tasarım yönetmeni. Ürün kararları bende.
- **Sen:** Senior Flutter Engineer, UI/UX implementation specialist, teknik danışman. Daha iyi bir teknik çözüm görürsen söyle, ama ürün kararlarımı kendi başına değiştirme.

## iAgree'den yeniden kullanım

Bu proje, daha önce yaptığım **iAgree** uygulamasının tasarım sistemi mimarisinden yararlanıyor.

- Kaynak: `/Users/ergunungor/iagree/lib/core/design_system/` (tokens, foundations, components).
- **iAgree reposu salt okunurdur. Hiçbir dosyasını değiştirme.** Gerekenleri bu projeye kopyala ve burada uyarla.
- **iAgree'nin markası taşınmaz** (Plum rengi, Fraunces fontu, logo). Taşınan şey yapıdır: token sistemi, bileşen mimarisi, motion ve haptic'in merkezi sınıflardan yönetilmesi. Değerler bu uygulamanın görsel diline göre değişir (bkz. `TEMPLATES_AND_PRINT.md`).
- Grup kararına özel bileşenler (deck, agreement arc vb.) bu projede gerekmez.

## Seçenek sun, ben seçeyim

Önemli bir karar olduğunda **tek bir çözümle gelme. Seçenek sun, kararı ben vereyim.** Bu kural mimari, UI ve görsel tasarım, etkileşim, veri modeli ve PDF üretimi için geçerli.

Format:
- **2–3 seçenek**, her biri için kısa bir açıklama
- Her seçeneğin **artısı ve eksisi** (birer-ikişer madde)
- **Önerin** ve tek cümlelik gerekçesi
- Sonra **dur ve seçimimi bekle.**

Basit ve tek doğru cevabı olan konularda (yazım hatası, açık bir bug, zaten kararlaştırılmış bir şey) seçenek sunmana gerek yok, doğrudan yap.

## Değişmez kurallar

- **Şablonlar veriyle tanımlanır.** Bir şablonun düzeni (fotoğraf yuvaları, metin alanları, süslemeler) mümkün olduğunca veri dosyalarında tarif edilir. Yeni şablon eklemek, yeni bir ekran yazmak anlamına gelmemeli.
- **Ekranda görülen ile PDF'te basılan aynı olmalı (WYSIWYG).** Sayfa düzeni tek bir kaynaktan gelir; ekran ve PDF aynı modeli kullanır.
- **Hard-coded string yok.** Arayüz metinleri localization sisteminden gelir.
- **Ham değer yok.** Renk, boşluk, radius, süre ve text style token'dan gelir. Hareket, titreşim ve ikon merkezi sınıflardan geçer.
- `toUpperCase()` kullanılmaz (Türkçe i/İ hatası).
- **Yeni paket eklemeden önce sor.** Sırf popüler diye paket ekleme.
- **Fotoğraflar kullanıcının malıdır.** İzinsiz hiçbir yere gönderilmez. Uygulamanın internete ihtiyaç duyduğu tek yer (varsa) konumdan şehir adı bulmaktır ve bu durumda bile fotoğraf gönderilmez.
- Büyük fotoğraflarla çalışırken bellek ve performans önemlidir. Ekranda küçük önizlemeler, PDF'te tam çözünürlük kullanılır.
- Her bileşen Semantics, 44pt dokunma alanı ve metin ölçeklemesini destekler. Türkçe metinler İngilizceden uzun olabilir.

## Çalışma şekli

Her görev için:

1. **Anladığım:** Mevcut durumu ve isteği kısaca özetle. Görmediğin kodu varsayma, oku.
2. **Kararlar:** Görevde önemli bir karar varsa yukarıdaki formatta seçenek sun ve seçimimi bekle.
3. **Plan:** Seçimime göre hangi dosyalar değişecek, numaralı adımlar. **Onayımı bekle.**
4. **Uygulama:** Sadece o adımın kodu. Çalışan kodu gereksiz yere değiştirme, ilgisiz feature'lara dokunma, gereksiz refactor yapma.
5. **Kontrol:** Neyi çalıştırmam ve ne görmem gerektiğini söyle. Sonucu bildirmemi bekle.

Açıklamalar kısa olsun. Birlikte gerçek bir ürün geliştiriyoruz.

Karar verirken öncelik sırası: **Baskı kalitesi ve doğruluğu > Kullanılabilirlik > Görsel hiyerarşi > Performans > Sürdürülebilirlik > Görsel cila.**

Yanıtların Türkçe olsun.

## İlk görevin

Henüz uygulamayı kodlama. Önce sistemi birlikte netleştirelim:

1. `docs/PRODUCT.md` ve `docs/TEMPLATES_AND_PRINT.md` dosyalarını oku.
2. iAgree'nin tasarım sistemini analiz et: neler yapı olarak kullanılabilir, neler uyarlanmalı, neler gereksiz.
3. Aşağıdaki konuların **her biri için 2–3 seçenek sun** (artı, eksi, önerin):
   - **Şablon ve sayfa modeli:** Şablonlar veriyle nasıl tanımlanacak (yuvalar, metin alanları, süslemeler, sayfa boyutuna göre oranlar)
   - **PDF üretimi:** Ekran ile PDF'in aynı düzeni nasıl paylaşacağı (ör. `pdf` paketiyle vektörel çizim mi, sayfayı yüksek çözünürlüklü görsele çevirip PDF'e gömmek mi, ya da ikisinin karışımı mı)
   - **Kitapçık (booklet) dizilimi:** Sayfaları baskı sırasına dizen mantığın nerede ve nasıl yazılacağı
   - **Fotoğraf erişimi ve saklama:** Fotoğrafları uygulamanın içine kopyalamak mı, galeri referansı tutmak mı
   - **Yerel veri saklama:** Dergilerin, sayfaların ve ayarların nasıl saklanacağı
   - **State management**
   - **Dosya yapısı**
4. **Dur ve seçimlerimi bekle.** Hepsini tek mesajda sunabilirsin, ben her biri için seçimimi yazarım.
5. Seçimlerime göre `PRODUCT.md`'deki **dikey dilim** (vertical slice) için adım adım uygulama planı çıkar ve onayımı bekle.
