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
  /// **'ZineBooth'**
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
  /// **'Pul tabakaları ve pul tipleri'**
  String get customizeStampsBody;

  /// Özelleştir: photobooth stilleri bölümü.
  ///
  /// In tr, this message translates to:
  /// **'Photobooth stilleri'**
  String get customizePhotobooth;

  /// Photobooth stillerinde neler ayarlanır.
  ///
  /// In tr, this message translates to:
  /// **'Şerit tabakaları ve stiller'**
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

  /// No description provided for @cropTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kadrajı ayarla'**
  String get cropTitle;

  /// No description provided for @cropDone.
  ///
  /// In tr, this message translates to:
  /// **'Bitti'**
  String get cropDone;

  /// No description provided for @cropHint.
  ///
  /// In tr, this message translates to:
  /// **'Sürükle, iki parmakla yakınlaştır'**
  String get cropHint;

  /// No description provided for @cropReset.
  ///
  /// In tr, this message translates to:
  /// **'Sıfırla'**
  String get cropReset;

  /// No description provided for @cropReplace.
  ///
  /// In tr, this message translates to:
  /// **'Değiştir'**
  String get cropReplace;

  /// No description provided for @cropLowRes.
  ///
  /// In tr, this message translates to:
  /// **'Bu kadar yakında baskıda bulanık çıkabilir'**
  String get cropLowRes;

  /// No description provided for @pageStampParAvion.
  ///
  /// In tr, this message translates to:
  /// **'PAR AVION'**
  String get pageStampParAvion;

  /// No description provided for @pageStampFrom.
  ///
  /// In tr, this message translates to:
  /// **'Nereden'**
  String get pageStampFrom;

  /// No description provided for @pageStampTo.
  ///
  /// In tr, this message translates to:
  /// **'Nereye'**
  String get pageStampTo;

  /// No description provided for @stampStyleTitle.
  ///
  /// In tr, this message translates to:
  /// **'Pul tipi'**
  String get stampStyleTitle;

  /// No description provided for @stampStyleSame.
  ///
  /// In tr, this message translates to:
  /// **'Hepsi aynı tip'**
  String get stampStyleSame;

  /// No description provided for @stampStyleOne.
  ///
  /// In tr, this message translates to:
  /// **'Pul {number}'**
  String stampStyleOne(int number);

  /// No description provided for @stampStyleClassic.
  ///
  /// In tr, this message translates to:
  /// **'Klasik'**
  String get stampStyleClassic;

  /// No description provided for @stampStyleAirmail.
  ///
  /// In tr, this message translates to:
  /// **'Hava postası'**
  String get stampStyleAirmail;

  /// No description provided for @stampStyleRound.
  ///
  /// In tr, this message translates to:
  /// **'Yuvarlak'**
  String get stampStyleRound;

  /// No description provided for @stampStyleSticker.
  ///
  /// In tr, this message translates to:
  /// **'Sticker'**
  String get stampStyleSticker;

  /// No description provided for @stampStyleMinimal.
  ///
  /// In tr, this message translates to:
  /// **'Minimal'**
  String get stampStyleMinimal;

  /// No description provided for @stampStyleBoarding.
  ///
  /// In tr, this message translates to:
  /// **'Biniş kartı'**
  String get stampStyleBoarding;

  /// No description provided for @stampStyleNight.
  ///
  /// In tr, this message translates to:
  /// **'Gece'**
  String get stampStyleNight;

  /// No description provided for @stampStyleRiso.
  ///
  /// In tr, this message translates to:
  /// **'Riso'**
  String get stampStyleRiso;

  /// No description provided for @editorStampFrom.
  ///
  /// In tr, this message translates to:
  /// **'Nereden'**
  String get editorStampFrom;

  /// No description provided for @editorStampCity.
  ///
  /// In tr, this message translates to:
  /// **'Şehir'**
  String get editorStampCity;

  /// No description provided for @stampStylesBody.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraflarından çıkartma kâğıdına basılacak pul tabakaları yap.'**
  String get stampStylesBody;

  /// No description provided for @stampPreviewCaption.
  ///
  /// In tr, this message translates to:
  /// **'Moda'**
  String get stampPreviewCaption;

  /// No description provided for @stampPreviewCity.
  ///
  /// In tr, this message translates to:
  /// **'İstanbul'**
  String get stampPreviewCity;

  /// No description provided for @cropRemove.
  ///
  /// In tr, this message translates to:
  /// **'Kaldır'**
  String get cropRemove;

  /// No description provided for @sheetsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Pul tabakalarım'**
  String get sheetsTitle;

  /// No description provided for @sheetsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraflarını pul yap, çıkartma kâğıdına bas, kesip yapıştır.'**
  String get sheetsEmpty;

  /// No description provided for @sheetNew.
  ///
  /// In tr, this message translates to:
  /// **'Yeni tabaka'**
  String get sheetNew;

  /// No description provided for @sheetNameLabel.
  ///
  /// In tr, this message translates to:
  /// **'Tabaka adı'**
  String get sheetNameLabel;

  /// No description provided for @sheetNameHint.
  ///
  /// In tr, this message translates to:
  /// **'ör. Yaz pulları'**
  String get sheetNameHint;

  /// No description provided for @sheetSize.
  ///
  /// In tr, this message translates to:
  /// **'Pul boyutu'**
  String get sheetSize;

  /// No description provided for @sheetSizeSmall.
  ///
  /// In tr, this message translates to:
  /// **'Küçük · 20'**
  String get sheetSizeSmall;

  /// No description provided for @sheetSizeMedium.
  ///
  /// In tr, this message translates to:
  /// **'Orta · 12'**
  String get sheetSizeMedium;

  /// No description provided for @sheetSizeLarge.
  ///
  /// In tr, this message translates to:
  /// **'Büyük · 6'**
  String get sheetSizeLarge;

  /// No description provided for @sheetChoosePhotos.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğrafları seç'**
  String get sheetChoosePhotos;

  /// No description provided for @sheetMeta.
  ///
  /// In tr, this message translates to:
  /// **'{count} pul · {pages} sayfa'**
  String sheetMeta(int count, int pages);

  /// No description provided for @sheetAddStamps.
  ///
  /// In tr, this message translates to:
  /// **'Pul ekle'**
  String get sheetAddStamps;

  /// No description provided for @sheetPdfFileName.
  ///
  /// In tr, this message translates to:
  /// **'{title} - pul tabakası'**
  String sheetPdfFileName(String title);

  /// No description provided for @sheetDeleteTitle.
  ///
  /// In tr, this message translates to:
  /// **'Tabakayı sil'**
  String get sheetDeleteTitle;

  /// No description provided for @sheetDeleteBody.
  ///
  /// In tr, this message translates to:
  /// **'“{title}” silinecek. Galerindeki fotoğraflar etkilenmez. Bu işlem geri alınamaz.'**
  String sheetDeleteBody(String title);

  /// No description provided for @sheetPrintHint.
  ///
  /// In tr, this message translates to:
  /// **'Çıkartma kâğıdına %100 ölçekle bas, kesik çizgilerden kes.'**
  String get sheetPrintHint;

  /// No description provided for @sheetDefaultName.
  ///
  /// In tr, this message translates to:
  /// **'Pul tabakası {number}'**
  String sheetDefaultName(int number);

  /// No description provided for @sheetEditHint.
  ///
  /// In tr, this message translates to:
  /// **'Pulu düzenlemek için üstüne dokun ya da basılı tut.'**
  String get sheetEditHint;

  /// No description provided for @sheetRemoveStamp.
  ///
  /// In tr, this message translates to:
  /// **'Pulu kaldır'**
  String get sheetRemoveStamp;

  /// No description provided for @sheetStampEdit.
  ///
  /// In tr, this message translates to:
  /// **'Pul {number}, düzenle'**
  String sheetStampEdit(int number);

  /// No description provided for @sheetStampEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Boş pul {number}, fotoğraf ekle'**
  String sheetStampEmpty(int number);

  /// No description provided for @sheetCrop.
  ///
  /// In tr, this message translates to:
  /// **'Kadraj'**
  String get sheetCrop;

  /// No description provided for @pageBoothTicket.
  ///
  /// In tr, this message translates to:
  /// **'Kabin · {count} poz'**
  String pageBoothTicket(int count);

  /// Baskı: gazete stili photobooth şeridinin manşeti.
  ///
  /// In tr, this message translates to:
  /// **'Kabin Postası'**
  String get pageBoothMasthead;

  /// No description provided for @boothStylesBody.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraflarından photobooth şeritleri yap, çıkartma kâğıdına bas, kesip yapıştır.'**
  String get boothStylesBody;

  /// No description provided for @boothSheetsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Şerit tabakalarım'**
  String get boothSheetsTitle;

  /// No description provided for @boothSheetsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraflarını seç; her dördü bir photobooth şeridi olsun.'**
  String get boothSheetsEmpty;

  /// No description provided for @boothStyleTitle.
  ///
  /// In tr, this message translates to:
  /// **'Şerit stili'**
  String get boothStyleTitle;

  /// No description provided for @boothStyleClassic.
  ///
  /// In tr, this message translates to:
  /// **'Klasik'**
  String get boothStyleClassic;

  /// No description provided for @boothStyleBooth.
  ///
  /// In tr, this message translates to:
  /// **'Kabin'**
  String get boothStyleBooth;

  /// No description provided for @boothStyleFilm.
  ///
  /// In tr, this message translates to:
  /// **'Film'**
  String get boothStyleFilm;

  /// No description provided for @boothStyleTicket.
  ///
  /// In tr, this message translates to:
  /// **'Bilet'**
  String get boothStyleTicket;

  /// No description provided for @boothStylePop.
  ///
  /// In tr, this message translates to:
  /// **'Pop'**
  String get boothStylePop;

  /// No description provided for @boothStyleNight.
  ///
  /// In tr, this message translates to:
  /// **'Gece'**
  String get boothStyleNight;

  /// No description provided for @boothStyleInstant.
  ///
  /// In tr, this message translates to:
  /// **'Anlık'**
  String get boothStyleInstant;

  /// No description provided for @boothStyleRiso.
  ///
  /// In tr, this message translates to:
  /// **'Riso'**
  String get boothStyleRiso;

  /// No description provided for @boothStyleNewspaper.
  ///
  /// In tr, this message translates to:
  /// **'Gazete'**
  String get boothStyleNewspaper;

  /// No description provided for @boothStyleAirmail.
  ///
  /// In tr, this message translates to:
  /// **'Hava postası'**
  String get boothStyleAirmail;

  /// No description provided for @boothStyleSparkle.
  ///
  /// In tr, this message translates to:
  /// **'Parıltı'**
  String get boothStyleSparkle;

  /// No description provided for @boothSheetDefaultName.
  ///
  /// In tr, this message translates to:
  /// **'Şerit tabakası {number}'**
  String boothSheetDefaultName(int number);

  /// No description provided for @boothSheetMeta.
  ///
  /// In tr, this message translates to:
  /// **'{count} şerit · {pages} sayfa'**
  String boothSheetMeta(int count, int pages);

  /// No description provided for @boothAddStrips.
  ///
  /// In tr, this message translates to:
  /// **'Şerit ekle'**
  String get boothAddStrips;

  /// No description provided for @boothEditHint.
  ///
  /// In tr, this message translates to:
  /// **'Şeridi düzenlemek için üstüne dokun ya da basılı tut. Her dört fotoğraf bir şerit olur.'**
  String get boothEditHint;

  /// No description provided for @boothPdfFileName.
  ///
  /// In tr, this message translates to:
  /// **'{title} - photobooth şeritleri'**
  String boothPdfFileName(String title);

  /// No description provided for @boothStripOne.
  ///
  /// In tr, this message translates to:
  /// **'Şerit {number}'**
  String boothStripOne(int number);

  /// No description provided for @boothStripEdit.
  ///
  /// In tr, this message translates to:
  /// **'Şerit {number}, düzenle'**
  String boothStripEdit(int number);

  /// No description provided for @boothStripEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Boş şerit {number}, fotoğraf ekle'**
  String boothStripEmpty(int number);

  /// No description provided for @boothCaption.
  ///
  /// In tr, this message translates to:
  /// **'Şerit başlığı'**
  String get boothCaption;

  /// No description provided for @boothFrames.
  ///
  /// In tr, this message translates to:
  /// **'Kareler'**
  String get boothFrames;

  /// No description provided for @boothFrame.
  ///
  /// In tr, this message translates to:
  /// **'Kare {number}, kadrajı düzenle'**
  String boothFrame(int number);

  /// No description provided for @boothFrameEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Boş kare {number}, fotoğraf ekle'**
  String boothFrameEmpty(int number);

  /// No description provided for @boothRemoveStrip.
  ///
  /// In tr, this message translates to:
  /// **'Şeridi kaldır'**
  String get boothRemoveStrip;

  /// No description provided for @settingsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Ayarlar'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In tr, this message translates to:
  /// **'Dil'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In tr, this message translates to:
  /// **'Sistem dili'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageHint.
  ///
  /// In tr, this message translates to:
  /// **'Yeni albümler bu dille başlar. Mevcut albümlerin dili değişmez.'**
  String get settingsLanguageHint;

  /// No description provided for @settingsAbout.
  ///
  /// In tr, this message translates to:
  /// **'Hakkında'**
  String get settingsAbout;

  /// No description provided for @settingsPrivacy.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğrafların yalnızca bu cihazda saklanır, hiçbir yere gönderilmez.'**
  String get settingsPrivacy;

  /// Dil adı her dilde kendi yazımıyla gösterilir.
  ///
  /// In tr, this message translates to:
  /// **'Türkçe'**
  String get settingsLanguageTurkish;

  /// Dil adı her dilde kendi yazımıyla gösterilir.
  ///
  /// In tr, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @stickerAdd.
  ///
  /// In tr, this message translates to:
  /// **'Pul ya da şerit ekle'**
  String get stickerAdd;

  /// No description provided for @stickerAddTitle.
  ///
  /// In tr, this message translates to:
  /// **'Sayfaya ekle'**
  String get stickerAddTitle;

  /// No description provided for @stickerStamp.
  ///
  /// In tr, this message translates to:
  /// **'Pul'**
  String get stickerStamp;

  /// No description provided for @stickerBooth.
  ///
  /// In tr, this message translates to:
  /// **'Photobooth şeridi'**
  String get stickerBooth;

  /// No description provided for @stickerEdit.
  ///
  /// In tr, this message translates to:
  /// **'Düzenle'**
  String get stickerEdit;

  /// No description provided for @stickerDone.
  ///
  /// In tr, this message translates to:
  /// **'Bitti'**
  String get stickerDone;

  /// No description provided for @stickerRemove.
  ///
  /// In tr, this message translates to:
  /// **'Kaldır'**
  String get stickerRemove;

  /// No description provided for @stickerSize.
  ///
  /// In tr, this message translates to:
  /// **'Boyut'**
  String get stickerSize;

  /// No description provided for @stickerSizeSmall.
  ///
  /// In tr, this message translates to:
  /// **'Küçük'**
  String get stickerSizeSmall;

  /// No description provided for @stickerSizeMedium.
  ///
  /// In tr, this message translates to:
  /// **'Orta'**
  String get stickerSizeMedium;

  /// No description provided for @stickerSizeLarge.
  ///
  /// In tr, this message translates to:
  /// **'Büyük'**
  String get stickerSizeLarge;

  /// No description provided for @stickerDragHint.
  ///
  /// In tr, this message translates to:
  /// **'Sürükle, iki parmakla döndür'**
  String get stickerDragHint;

  /// No description provided for @stickerSelect.
  ///
  /// In tr, this message translates to:
  /// **'Eklenen öğe, seçmek için dokun'**
  String get stickerSelect;

  /// No description provided for @stickerSelected.
  ///
  /// In tr, this message translates to:
  /// **'Seçili öğe, taşımak için sürükle'**
  String get stickerSelected;

  /// No description provided for @stickerFrame.
  ///
  /// In tr, this message translates to:
  /// **'Kare {number}'**
  String stickerFrame(int number);

  /// No description provided for @stickerStraighten.
  ///
  /// In tr, this message translates to:
  /// **'Düzelt'**
  String get stickerStraighten;

  /// No description provided for @stickerRemoved.
  ///
  /// In tr, this message translates to:
  /// **'Öğe silindi'**
  String get stickerRemoved;

  /// No description provided for @stickerUndo.
  ///
  /// In tr, this message translates to:
  /// **'Geri al'**
  String get stickerUndo;

  /// No description provided for @stickerTrash.
  ///
  /// In tr, this message translates to:
  /// **'Silmek için buraya bırak'**
  String get stickerTrash;

  /// Albümde arka kapaktan önceki boş kutu ve şablon seçicinin başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa ekle'**
  String get albumAddPage;

  /// Şablon seçicide başlığın altındaki açıklama.
  ///
  /// In tr, this message translates to:
  /// **'Yeni sayfa boş eklenir'**
  String get albumAddPageHint;

  /// Sayfa menüsü: sayfayı içeriğiyle kopyalar.
  ///
  /// In tr, this message translates to:
  /// **'Kopyala'**
  String get albumPageDuplicate;

  /// Sayfa menüsü: sayfayı siler.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get albumPageDelete;

  /// Sayfa silinince çıkan bildirim.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa silindi'**
  String get albumPageDeleted;

  /// Silinen sayfayı geri getiren düğme.
  ///
  /// In tr, this message translates to:
  /// **'Geri al'**
  String get albumUndo;

  /// Ekran okuyucu eylemi: sayfayı bir öne taşır.
  ///
  /// In tr, this message translates to:
  /// **'Öne taşı'**
  String get albumMoveEarlier;

  /// Ekran okuyucu eylemi: sayfayı bir arkaya taşır.
  ///
  /// In tr, this message translates to:
  /// **'Arkaya taşı'**
  String get albumMoveLater;

  /// Taşınabilir sayfanın ekran okuyucu ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Taşımak için basılı tutup sürükle'**
  String get albumPageHint;

  /// Albümü .zinebooth dosyası olarak yedekler.
  ///
  /// In tr, this message translates to:
  /// **'Yedekle'**
  String get albumBackup;

  /// Yedekle seçeneğinin açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraflar ve sayfalar tek dosyada. Dosyalar\'a ya da iCloud Drive\'a kaydet.'**
  String get albumBackupHint;

  /// Yedek dosyası hazırlanırken çıkan bildirim.
  ///
  /// In tr, this message translates to:
  /// **'Yedek hazırlanıyor…'**
  String get albumBackupPreparing;

  /// Yedek dosyası yazılamadı.
  ///
  /// In tr, this message translates to:
  /// **'Yedek hazırlanamadı. Tekrar dene.'**
  String get albumBackupFailed;

  /// Bir .zinebooth dosyasından albüm geri yükler.
  ///
  /// In tr, this message translates to:
  /// **'Yedekten aç'**
  String get albumRestore;

  /// Yedek açılırken çıkan bildirim.
  ///
  /// In tr, this message translates to:
  /// **'Yedek açılıyor…'**
  String get albumRestoring;

  /// Geri yükleme tamamlandı.
  ///
  /// In tr, this message translates to:
  /// **'{title} yedekten açıldı'**
  String albumRestored(String title);

  /// Yedek dosyası okunamadı.
  ///
  /// In tr, this message translates to:
  /// **'Bu dosya açılamadı. ZineBooth yedeği olduğundan emin ol.'**
  String get albumRestoreFailed;

  /// Albümün paylaş menüsünün başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Paylaş'**
  String get shareTitle;

  /// Paylaş menüsünde bölüm başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Sosyal medya'**
  String get shareSocialSection;

  /// Paylaş menüsünde bölüm başlığı.
  ///
  /// In tr, this message translates to:
  /// **'Baskı'**
  String get sharePrintSection;

  /// Dikey 9:16 sosyal görsel.
  ///
  /// In tr, this message translates to:
  /// **'Story'**
  String get shareStoryTitle;

  /// Story seçeneğinin açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Instagram ve TikTok için dikey görseller'**
  String get shareStoryBody;

  /// 4:5 sosyal görsel.
  ///
  /// In tr, this message translates to:
  /// **'Gönderi'**
  String get sharePostTitle;

  /// Gönderi seçeneğinin açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Akış için 4:5 görseller'**
  String get sharePostBody;

  /// Albüm sayfalarından çok görselli gönderi.
  ///
  /// In tr, this message translates to:
  /// **'Kaydırmalı gönderi'**
  String get shareCarouselTitle;

  /// Kaydırmalı gönderinin açıklaması ve ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Açık dergi, sonra sayfalar tek tek. Instagram hepsini almazsa Fotoğraflar\'a kaydedip oradan seç.'**
  String get shareCarouselBody;

  /// Sosyal ekranının açıklaması.
  ///
  /// In tr, this message translates to:
  /// **'Düzenlemek için dokun. Değişiklik yalnızca bu görsele uygulanır, albüm değişmez.'**
  String get socialHint;

  /// Sosyal önizlemenin VoiceOver ipucu.
  ///
  /// In tr, this message translates to:
  /// **'Düzenlemek için dokun'**
  String get socialEditHint;

  /// Gösterilen sosyal görseli paylaşır.
  ///
  /// In tr, this message translates to:
  /// **'Bunu paylaş'**
  String get socialShareOne;

  /// Bütün sosyal görselleri paylaşır.
  ///
  /// In tr, this message translates to:
  /// **'Hepsi ({count})'**
  String socialShareAll(int count);

  /// Sosyal görseller hazırlanırken buton metni.
  ///
  /// In tr, this message translates to:
  /// **'Hazırlanıyor…'**
  String get socialPreparing;

  /// Sosyal görsel yazılamadı.
  ///
  /// In tr, this message translates to:
  /// **'Görsel hazırlanamadı. Tekrar dene.'**
  String get socialFailed;

  /// Sayfa menüsünde tek sayfayı PNG olarak paylaşır.
  ///
  /// In tr, this message translates to:
  /// **'Görsel olarak paylaş'**
  String get pageShareImage;

  /// No description provided for @stickerBoothFramesHint.
  ///
  /// In tr, this message translates to:
  /// **'1–4 fotoğraf seç; şerit seçtiğin kadar kare olur.'**
  String get stickerBoothFramesHint;

  /// No description provided for @boardBackground.
  ///
  /// In tr, this message translates to:
  /// **'Arka plan'**
  String get boardBackground;

  /// No description provided for @boardShare.
  ///
  /// In tr, this message translates to:
  /// **'Paylaş'**
  String get boardShare;

  /// No description provided for @customizeBoards.
  ///
  /// In tr, this message translates to:
  /// **'Sayfalarım'**
  String get customizeBoards;

  /// No description provided for @customizeBoardsBody.
  ///
  /// In tr, this message translates to:
  /// **'Story ya da gönderi boyutunda sayfa yap; pulları ve şeritleri istediğin yere koy, paylaş.'**
  String get customizeBoardsBody;

  /// No description provided for @boardsBody.
  ///
  /// In tr, this message translates to:
  /// **'Arka planını seç, pul ve şerit ekle; sürükle, döndür, boyutunu değiştir. Bitince story ya da gönderi olarak paylaş.'**
  String get boardsBody;

  /// No description provided for @boardNew.
  ///
  /// In tr, this message translates to:
  /// **'Yeni sayfa'**
  String get boardNew;

  /// No description provided for @boardsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz sayfa yok.'**
  String get boardsEmpty;

  /// No description provided for @boardDelete.
  ///
  /// In tr, this message translates to:
  /// **'Sayfayı sil'**
  String get boardDelete;

  /// No description provided for @boardMeta.
  ///
  /// In tr, this message translates to:
  /// **'{format} · {count, plural, =0{boş} other{{count} öğe}}'**
  String boardMeta(String format, int count);

  /// No description provided for @boardStory.
  ///
  /// In tr, this message translates to:
  /// **'Story'**
  String get boardStory;

  /// No description provided for @boardPost.
  ///
  /// In tr, this message translates to:
  /// **'Gönderi'**
  String get boardPost;

  /// No description provided for @boardDefaultName.
  ///
  /// In tr, this message translates to:
  /// **'Sayfa {number}'**
  String boardDefaultName(int number);

  /// No description provided for @boardNameHint.
  ///
  /// In tr, this message translates to:
  /// **'Örn. Kapadokya hafta sonu'**
  String get boardNameHint;

  /// No description provided for @boardFormat.
  ///
  /// In tr, this message translates to:
  /// **'Boyut'**
  String get boardFormat;

  /// No description provided for @boardCreate.
  ///
  /// In tr, this message translates to:
  /// **'Oluştur'**
  String get boardCreate;

  /// No description provided for @stampSingle.
  ///
  /// In tr, this message translates to:
  /// **'Tek pul yap'**
  String get stampSingle;

  /// No description provided for @stampSingleBody.
  ///
  /// In tr, this message translates to:
  /// **'Tek bir pul, story ya da gönderi olarak paylaşmak için.'**
  String get stampSingleBody;

  /// No description provided for @boothSingle.
  ///
  /// In tr, this message translates to:
  /// **'Tek şerit yap'**
  String get boothSingle;

  /// No description provided for @boothSingleBody.
  ///
  /// In tr, this message translates to:
  /// **'1–4 karelik tek bir şerit, story ya da gönderi olarak paylaşmak için.'**
  String get boothSingleBody;

  /// No description provided for @itemDeleted.
  ///
  /// In tr, this message translates to:
  /// **'“{title}” silindi'**
  String itemDeleted(String title);

  /// No description provided for @undoCancel.
  ///
  /// In tr, this message translates to:
  /// **'İptal et'**
  String get undoCancel;

  /// No description provided for @selectionCancel.
  ///
  /// In tr, this message translates to:
  /// **'Seçimi kapat'**
  String get selectionCancel;

  /// No description provided for @selectionCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} seçili'**
  String selectionCount(int count);

  /// No description provided for @selectionShare.
  ///
  /// In tr, this message translates to:
  /// **'Seçilenleri paylaş'**
  String get selectionShare;

  /// No description provided for @selectionDelete.
  ///
  /// In tr, this message translates to:
  /// **'Seçilenleri sil'**
  String get selectionDelete;

  /// No description provided for @selectionStart.
  ///
  /// In tr, this message translates to:
  /// **'Seç'**
  String get selectionStart;

  /// No description provided for @selectionDeleted.
  ///
  /// In tr, this message translates to:
  /// **'{count} öğe silindi'**
  String selectionDeleted(int count);

  /// No description provided for @selectionDeleteTitle.
  ///
  /// In tr, this message translates to:
  /// **'{count} öğeyi sil'**
  String selectionDeleteTitle(int count);

  /// No description provided for @selectionDeleteBody.
  ///
  /// In tr, this message translates to:
  /// **'Seçilen {count} öğe silinecek. Galerindeki fotoğraflar etkilenmez.'**
  String selectionDeleteBody(int count);

  /// No description provided for @sheetsPdfFileName.
  ///
  /// In tr, this message translates to:
  /// **'Tabakalar'**
  String get sheetsPdfFileName;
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
