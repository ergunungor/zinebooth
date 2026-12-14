import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// Geçici uygulama adı. Uygulama adı belli olunca değişir; çevrilmez.
  ///
  /// In tr, this message translates to:
  /// **'Zine'**
  String get appTitle;

  /// Yüklenirken butonun VoiceOver değeri.
  ///
  /// In tr, this message translates to:
  /// **'Yükleniyor'**
  String get commonLoading;

  /// Metin alanındaki temizle ikonunun VoiceOver etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Temizle'**
  String get commonClear;

  /// Sheet'in kapat ikonu ve scrim'in VoiceOver etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Kapat'**
  String get commonClose;

  /// Yalnızca geliştirme sürümünde görünen fotoğraf metadata deneme ekranı.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf denemesi'**
  String get devPhotoProbe;

  /// Yalnızca geliştirme sürümünde görünen galeri ekranının adı.
  ///
  /// In tr, this message translates to:
  /// **'Tasarım sistemi'**
  String get devGallery;

  /// Mevsim temasının kapağında albümün mevsimi ve yılı. Örn. "Kış 2026".
  ///
  /// In tr, this message translates to:
  /// **'{season, select, winter{Kış} spring{İlkbahar} summer{Yaz} autumn{Sonbahar} other{}} {year}'**
  String pageSeason(String season, String year);

  /// Kapak istatistiği: albümdeki fotoğraf sayısı. Sayfada büyük harfle basılır.
  ///
  /// In tr, this message translates to:
  /// **'{count} fotoğraf'**
  String pagePhotoCount(int count);

  /// Kapak istatistiği: fotoğraflardaki farklı şehir sayısı.
  ///
  /// In tr, this message translates to:
  /// **'{count} şehir'**
  String pageCityCount(int count);

  /// Kapakta ve arka kapakta dergi sayısı ve tarihi. Örn. "Sayı 03 · Eylül 2026". Sayfada büyük harfle basılır.
  ///
  /// In tr, this message translates to:
  /// **'Sayı {number} · {date}'**
  String pageIssueLine(String number, String date);

  /// Kapaktaki otomatik özet satırı.
  ///
  /// In tr, this message translates to:
  /// **'Bu sayıda: {cities} şehir, {photos} fotoğraf.'**
  String pageCoverSummary(int cities, int photos);

  /// Kapaktaki özet, fotoğrafların hiçbirinde şehir yokken.
  ///
  /// In tr, this message translates to:
  /// **'Bu sayıda: {photos} fotoğraf.'**
  String pageCoverSummaryPhotos(int photos);

  /// Arka kapaktaki küçük not. Büyük harfle basılır.
  ///
  /// In tr, this message translates to:
  /// **'{app} ile yapıldı'**
  String pageAppCredit(String app);

  /// Pulun köşesindeki sıra numarası, örn. "No. 024".
  ///
  /// In tr, this message translates to:
  /// **'No. {number}'**
  String pageStampNumber(String number);

  /// Yalnızca geliştirme sürümünde görünen şablon önizleme ekranının adı.
  ///
  /// In tr, this message translates to:
  /// **'Şablon önizleme'**
  String get devTemplatePreview;

  /// İşlemden vazgeçme butonu.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get commonCancel;

  /// "Daha fazla" ikonunun VoiceOver etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Seçenekler'**
  String get commonOptions;

  /// Yeni albüm sheet'indeki ad alanının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Albüm adı'**
  String get newIssueNameLabel;

  /// Ad alanının ipucu.
  ///
  /// In tr, this message translates to:
  /// **'ör. Lizbon'**
  String get newIssueNameHint;

  /// Ad alanının altındaki açıklama.
  ///
  /// In tr, this message translates to:
  /// **'Sayı numarası otomatik verilir: {number}.'**
  String newIssueNameHelper(String number);

  /// Yeni dergiyi oluşturan buton.
  ///
  /// In tr, this message translates to:
  /// **'Oluştur'**
  String get newIssueCreate;

  /// Dergi silme sheet'inin başlığı ve butonu.
  ///
  /// In tr, this message translates to:
  /// **'Albümü sil'**
  String get deleteIssueTitle;

  /// Dergi silme onayı.
  ///
  /// In tr, this message translates to:
  /// **'“{title}” ve bütün sayfaları silinecek. Galerindeki fotoğraflar etkilenmez. Bu işlem geri alınamaz.'**
  String deleteIssueBody(String title);

  /// Sekme çubuğu: ana sayfa.
  ///
  /// In tr, this message translates to:
  /// **'Ana sayfa'**
  String get tabHome;

  /// Sekme çubuğu: albüm listesi.
  ///
  /// In tr, this message translates to:
  /// **'Albümler'**
  String get tabAlbums;

  /// Sekme çubuğu: pul ve photobooth stilleri.
  ///
  /// In tr, this message translates to:
  /// **'Özelleştir'**
  String get tabCustomize;

  /// "+" butonunun VoiceOver etiketi, boş durum butonu ve yeni albüm sheet başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Yeni albüm'**
  String get newAlbum;

  /// Başarısız bir işlemi yeniden deneyen eylem.
  ///
  /// In tr, this message translates to:
  /// **'Tekrar dene'**
  String get commonRetry;

  /// Henüz hazır olmayan özellik etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Yakında'**
  String get commonSoon;

  /// Yükleme göstergesinin VoiceOver etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Albümlerin açılıyor'**
  String get libraryLoading;

  /// Kütüphane okunamadığında başlık.
  ///
  /// In tr, this message translates to:
  /// **'Albümlerin açılamadı'**
  String get libraryFailedTitle;

  /// Kütüphane okunamadığında açıklama.
  ///
  /// In tr, this message translates to:
  /// **'Bir sorun albümlerinin okunmasını engelledi. Tekrar dene; düzelmezse uygulamayı kapatıp yeniden aç.'**
  String get libraryFailedBody;

  /// Kayıt hatasında alttaki kalıcı uyarı.
  ///
  /// In tr, this message translates to:
  /// **'Değişikliklerin kaydedilemedi. Cihazında yer olduğundan emin ol.'**
  String get saveFailed;

  /// Ana sayfa başlığı; üstünde ay ve yıl yazar.
  ///
  /// In tr, this message translates to:
  /// **'Bu ay'**
  String get homeThisMonth;

  /// Son düzenlenen albüm kartının üst etiketi (büyük harfle).
  ///
  /// In tr, this message translates to:
  /// **'Devam et'**
  String get homeContinue;

  /// Kitapçık baskısı için sayfa sayısı 4'ün katı olmalı; eksik sayfa sayısı.
  ///
  /// In tr, this message translates to:
  /// **'Baskı için {count} sayfa daha ekle'**
  String homePrintHint(int count);

  /// Sayfa sayısı 4'ün katıyken kartta yazar.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa sayısı baskıya uygun'**
  String get homePrintReady;

  /// Hiç albüm yokken ana sayfa başlığı.
  ///
  /// In tr, this message translates to:
  /// **'İlk albümünü oluştur'**
  String get homeEmptyTitle;

  /// Hiç albüm yokken ana sayfa açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraflarını sayfalara yerleştir, pul ve damgalarla süsle, sonra dergi olarak bastır.'**
  String get homeEmptyBody;

  /// Albümler sekmesinin başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Albümlerin'**
  String get albumsTitle;

  /// Hiç albüm yokken Albümler sekmesindeki başlık.
  ///
  /// In tr, this message translates to:
  /// **'Henüz bir albümün yok'**
  String get albumsEmptyTitle;

  /// Hiç albüm yokken Albümler sekmesindeki açıklama.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraflarından ilk albümünü oluştur, sonra onu dergi olarak bastır.'**
  String get albumsEmptyBody;

  /// Albüm kartında adın altındaki bilgi. "Sayı" basılı dergideki sayı numarasıdır.
  ///
  /// In tr, this message translates to:
  /// **'Sayı {number} · {pages} sayfa'**
  String albumMeta(String number, int pages);

  /// Bozuk dosyası olan albümler için not.
  ///
  /// In tr, this message translates to:
  /// **'{count} albüm açılamadı.'**
  String albumsLoadFailures(int count);

  /// Özelleştir sekmesinin açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Pullarının ve photobooth sayfalarının görünümünü burada ayarlayacaksın. Albümlerindeki sayfalar bu stilleri kullanır.'**
  String get customizeBody;

  /// Özelleştir: pul stilleri bölümü.
  ///
  /// In tr, this message translates to:
  /// **'Pul stilleri'**
  String get customizeStamps;

  /// Pul stillerinde neler ayarlanır.
  ///
  /// In tr, this message translates to:
  /// **'Kenar, kağıt rengi, posta damgası'**
  String get customizeStampsBody;

  /// Özelleştir: photobooth stilleri bölümü.
  ///
  /// In tr, this message translates to:
  /// **'Photobooth stilleri'**
  String get customizePhotobooth;

  /// Photobooth stillerinde neler ayarlanır.
  ///
  /// In tr, this message translates to:
  /// **'Şerit düzeni, çerçeve, tarih'**
  String get customizePhotoboothBody;

  /// Geri butonu.
  ///
  /// In tr, this message translates to:
  /// **'Geri'**
  String get commonBack;

  /// Kaydet butonu.
  ///
  /// In tr, this message translates to:
  /// **'Kaydet'**
  String get commonSave;

  /// Yeni albüm formunda tema seçicinin başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Tema'**
  String get newAlbumTheme;

  /// Albüm kartı VoiceOver ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Albümü açar'**
  String get albumOpenHint;

  /// Sayfa küçük resminin etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa {number}'**
  String albumPageLabel(int number);

  /// Kapak sayfasının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Kapak'**
  String get albumCoverLabel;

  /// Arka kapak sayfasının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Arka kapak'**
  String get albumBackLabel;

  /// Büyük sayfa ekranında sayfa sırası.
  ///
  /// In tr, this message translates to:
  /// **'{current} / {total}'**
  String editorPageOf(int current, int total);

  /// Sayfanın aç/kapa seçenekleri.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa ayarları'**
  String get editorPageSettings;

  /// Boş fotoğraf yuvası.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf seç'**
  String get editorChoosePhoto;

  /// Dolu fotoğraf yuvası.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğrafı değiştir'**
  String get editorReplacePhoto;

  /// Metin alanı.
  ///
  /// In tr, this message translates to:
  /// **'Metni düzenle'**
  String get editorEditText;

  /// Metin düzenleme alanının etiketi.
  ///
  /// In tr, this message translates to:
  /// **'Metin'**
  String get editorTextLabel;

  /// Metin düzenlerken renk seçicinin başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Yazı rengi'**
  String get editorTextColor;

  /// Şablonun kendi rengine dönme seçeneği.
  ///
  /// In tr, this message translates to:
  /// **'Şablondaki'**
  String get editorColorDefault;

  /// Koyu metin rengi.
  ///
  /// In tr, this message translates to:
  /// **'Mürekkep'**
  String get colorInk;

  /// Açık metin rengi.
  ///
  /// In tr, this message translates to:
  /// **'Kırık beyaz'**
  String get colorCard;

  /// Posta kırmızısı.
  ///
  /// In tr, this message translates to:
  /// **'Kırmızı'**
  String get colorPostalRed;

  /// Posta mavisi.
  ///
  /// In tr, this message translates to:
  /// **'Lacivert'**
  String get colorPostalBlue;

  /// Kraft kağıt rengi.
  ///
  /// In tr, this message translates to:
  /// **'Kraft'**
  String get colorKraft;

  /// Soluk metin rengi.
  ///
  /// In tr, this message translates to:
  /// **'Gri'**
  String get colorInkMuted;

  /// Pulun altındaki başlık.
  ///
  /// In tr, this message translates to:
  /// **'Pul başlığı'**
  String get editorStampCaption;

  /// Fotoğraf içe aktarılamadığında.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf eklenemedi. Başka bir fotoğraf dene.'**
  String get editorPhotoFailed;

  /// Ayarsız sayfa.
  ///
  /// In tr, this message translates to:
  /// **'Bu sayfanın ayarı yok.'**
  String get editorNoSettings;

  /// Bilet anahtarı.
  ///
  /// In tr, this message translates to:
  /// **'Yolculuk bileti'**
  String get toggleTicket;

  /// Bilet anahtarının açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Kapatırsan yerine bir not alanı gelir.'**
  String get toggleTicketHelp;

  /// Pulun damga anahtarı.
  ///
  /// In tr, this message translates to:
  /// **'Pul {number} damgası'**
  String togglePostmark(int number);

  /// Albüm ekranının sağ üstündeki paylaş butonunun VoiceOver etiketi. Basım PDF'ini hazırlayıp paylaşım sayfasını açar.
  ///
  /// In tr, this message translates to:
  /// **'PDF olarak paylaş'**
  String get albumSharePdf;

  /// PDF üretilirken paylaş butonunun yerindeki yükleniyor göstergesinin VoiceOver etiketi.
  ///
  /// In tr, this message translates to:
  /// **'PDF hazırlanıyor'**
  String get albumPdfPreparing;

  /// PDF üretimi başarısız olduğunda alt kısımda çıkan kısa mesaj.
  ///
  /// In tr, this message translates to:
  /// **'PDF hazırlanamadı. Tekrar dene.'**
  String get albumPdfFailed;

  /// Paylaşılan PDF dosyasının adı (uzantısız).
  ///
  /// In tr, this message translates to:
  /// **'{title} · Sayı {number}'**
  String albumPdfFileName(String title, String number);

  /// Albümün kaçıncı günü, gün açılışı sayfasında. Sayfada büyük harfle basılabilir.
  ///
  /// In tr, this message translates to:
  /// **'{day}. gün'**
  String pageTripDay(int day);

  /// Bir şehrin satırı: kaç fotoğraf, kaç gün. Gün yoksa yalnızca fotoğraf satırı kullanılır.
  ///
  /// In tr, this message translates to:
  /// **'{photos} fotoğraf · {days} gün'**
  String pageCityStats(int photos, int days);

  /// Paylaş menüsü: okuma PDF seçeneği
  ///
  /// In tr, this message translates to:
  /// **'Okuma PDF\'i'**
  String get pdfReadingTitle;

  /// Okuma PDF açıklaması
  ///
  /// In tr, this message translates to:
  /// **'Sayfa sayfa; ekranda okumak ve göndermek için.'**
  String get pdfReadingBody;

  /// Paylaş menüsü: kitapçık seçeneği
  ///
  /// In tr, this message translates to:
  /// **'Baskı kitapçığı'**
  String get pdfBookletTitle;

  /// Kitapçık açıklaması
  ///
  /// In tr, this message translates to:
  /// **'A4\'e bas, ortadan katla, zımbala: A5 bir dergi olur.'**
  String get pdfBookletBody;

  /// Kitapçık öncesi rehber başlığı
  ///
  /// In tr, this message translates to:
  /// **'Baskı rehberi'**
  String get printGuideTitle;

  /// Kaç yaprak basılacağı
  ///
  /// In tr, this message translates to:
  /// **'{sheets, plural, =1{1 A4 yaprak, çift taraflı} other{{sheets} A4 yaprak, çift taraflı}}'**
  String printGuideSheets(int sheets);

  /// Eklenecek notlar sayfası
  ///
  /// In tr, this message translates to:
  /// **'{count, plural, =1{Sayfa sayısı 4\'ün katı olsun diye arka kapaktan önce 1 notlar sayfası eklenecek.} other{Sayfa sayısı 4\'ün katı olsun diye arka kapaktan önce {count} notlar sayfası eklenecek.}}'**
  String printGuideNotes(int count);

  /// Rehber alt başlığı
  ///
  /// In tr, this message translates to:
  /// **'Fotokopiciye şunu söyle'**
  String get printGuideTell;

  /// Baskı ayarları
  ///
  /// In tr, this message translates to:
  /// **'A4, çift taraflı, kısa kenardan çevir, %100 ölçek (sayfaya sığdır kapalı).'**
  String get printGuideSettings;

  /// Katlama adımı
  ///
  /// In tr, this message translates to:
  /// **'Sonra yaprakları sırasıyla üst üste koy, ortadan katla ve sırtından zımbala.'**
  String get printGuideFold;

  /// Rehberdeki ana buton
  ///
  /// In tr, this message translates to:
  /// **'Kitapçık PDF\'ini hazırla'**
  String get printGuideCreate;

  /// Kitapçık PDF dosya adı
  ///
  /// In tr, this message translates to:
  /// **'{title} · Sayı {number} · Kitapçık'**
  String albumBookletFileName(String title, String number);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
