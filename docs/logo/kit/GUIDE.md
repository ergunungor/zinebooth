# ZineBooth logo: kullanım kılavuzu

**Fikir:** Z harfinin çaprazı bir fotoğraf kabini şeridi, içinde üç kare. Zine ve Booth tek işarette.

## Dosyalar

| Dosya | Ne için |
|---|---|
| `symbol.svg` | Ana sembol, kırmızı, şeffaf zemin |
| `symbol-small.svg` | 16–32 px için kalın çizim (kareler büyük) |
| `app-icon-1024.svg` / `png/app-icon-1024.png` | iOS ve Android ikon kaynağı, köşesiz tam kare (sistem kendisi yuvarlar) |
| `app-icon-rounded.svg` | Sunum ve web için yuvarlak köşeli ikon |
| `lockup-horizontal.svg` | Sembol + yazı, yatay (varsayılan) |
| `lockup-horizontal-reversed.svg` | Koyu zemin üstünde |
| `lockup-stacked.svg` | Sembol üstte, yazı altta |
| `wordmark.svg` | Yalnız yazı |
| `lockups/` | Siyah ve beyaz tek renk yatay logo, 1200 px PNG |
| `web/` | favicon.ico/svg, apple-touch-icon, 192/512, maskable, webmanifest, `<head>` parçası |
| `slides/`, `board.html` | Sunum ve örnek kullanımlar |

## Renkler

| Ad | HEX | RGB | Kullanım |
|---|---|---|---|
| Kırmızı | `#C8102E` | 200, 16, 46 | Sembol, ikon zemini |
| Krem | `#F4EEE3` | 244, 238, 227 | İkonda Z, açık zemin |
| Mürekkep | `#1A1A1A` | 26, 26, 26 | Yazı, koyu zemin |

Baskı için kırmızının en yakın Pantone karşılığı 186 C civarıdır; matbaada prova ile doğrulanmalı. CMYK değerleri baskı profiline göre matbaada çıkarılmalı.

## Yazı

"ZineBooth" yazısı Archivo Expanded ExtraBold ile dizildi ve şekle çevrildi; dosyalarda canlı font yok. Archivo SIL Open Font License ile dağıtılıyor, logo kullanımına izin veriyor.

## Kurallar

- **Boşluk:** Logonun çevresinde en az Z'nin üst çubuğu kalınlığı kadar (sembol yüksekliğinin 1/6'sı) boş alan bırak.
- **En küçük boy:** Sembol 24 px altında `symbol-small.svg`; yatay logo en az 96 px genişlik.
- **Zemin:** Açık zeminde kırmızı sembol + mürekkep yazı; koyu zeminde kırmızı sembol + krem yazı; kırmızı zeminde krem sembol.
- **Tek renk:** Siyah ya da beyaz sürüm; kareler her zaman boş (delik) kalır.

## Yapma

- Kareleri kaldırıp düz bir Z kullanma. Düz, tek başına bir Z yanlış bir sembolle karıştırılabilir; işaret yalnızca şeritle birlikte ZineBooth'tur.
- Açıyı, kalınlığı ya da kare sayısını değiştirme.
- Gölge, gradyan, kontur ekleme; logoyu döndürme veya esnetme.
- Kırmızı sembolü kırmızıya yakın ya da çok desenli bir zemine koyma.

## Açık işler

- Marka tescil ve görsel benzerlik araması yapılmadı.
- İkonlar henüz uygulamaya (iOS `AppIcon`, Android `mipmap`) yerleştirilmedi.
- Pantone/CMYK değerleri baskı provasıyla doğrulanmadı.
