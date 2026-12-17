// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'ZineBooth';

  @override
  String get commonLoading => 'Yükleniyor';

  @override
  String get commonClear => 'Temizle';

  @override
  String get commonClose => 'Kapat';

  @override
  String pageSeason(String season, String year) {
    String _temp0 = intl.Intl.selectLogic(season, {
      'winter': 'Kış',
      'spring': 'İlkbahar',
      'summer': 'Yaz',
      'autumn': 'Sonbahar',
      'other': '',
    });
    return '$_temp0 $year';
  }

  @override
  String pagePhotoCount(int count) {
    return '$count fotoğraf';
  }

  @override
  String pageCityCount(int count) {
    return '$count şehir';
  }

  @override
  String pageIssueLine(String number, String date) {
    return 'Sayı $number · $date';
  }

  @override
  String pageCoverSummary(int cities, int photos) {
    return 'Bu sayıda: $cities şehir, $photos fotoğraf.';
  }

  @override
  String pageCoverSummaryPhotos(int photos) {
    return 'Bu sayıda: $photos fotoğraf.';
  }

  @override
  String pageAppCredit(String app) {
    return '$app ile yapıldı';
  }

  @override
  String pageStampNumber(String number) {
    return 'No. $number';
  }

  @override
  String get commonCancel => 'Vazgeç';

  @override
  String get commonOptions => 'Seçenekler';

  @override
  String get newIssueNameLabel => 'Albüm adı';

  @override
  String get newIssueNameHint => 'ör. Lizbon';

  @override
  String newIssueNameHelper(String number) {
    return 'Sayı numarası otomatik verilir: $number.';
  }

  @override
  String get newIssueCreate => 'Oluştur';

  @override
  String get deleteIssueTitle => 'Albümü sil';

  @override
  String deleteIssueBody(String title) {
    return '“$title” ve bütün sayfaları silinecek. Galerindeki fotoğraflar etkilenmez. Bu işlem geri alınamaz.';
  }

  @override
  String get tabHome => 'Ana sayfa';

  @override
  String get tabAlbums => 'Albümler';

  @override
  String get tabCustomize => 'Özelleştir';

  @override
  String get newAlbum => 'Yeni albüm';

  @override
  String get commonRetry => 'Tekrar dene';

  @override
  String get commonSoon => 'Yakında';

  @override
  String get libraryLoading => 'Albümlerin açılıyor';

  @override
  String get libraryFailedTitle => 'Albümlerin açılamadı';

  @override
  String get libraryFailedBody =>
      'Bir sorun albümlerinin okunmasını engelledi. Tekrar dene; düzelmezse uygulamayı kapatıp yeniden aç.';

  @override
  String get saveFailed =>
      'Değişikliklerin kaydedilemedi. Cihazında yer olduğundan emin ol.';

  @override
  String get homeThisMonth => 'Bu ay';

  @override
  String get homeContinue => 'Devam et';

  @override
  String homePrintHint(int count) {
    return 'Baskı için $count sayfa daha ekle';
  }

  @override
  String get homePrintReady => 'Sayfa sayısı baskıya uygun';

  @override
  String get homeEmptyTitle => 'İlk albümünü oluştur';

  @override
  String get homeEmptyBody =>
      'Fotoğraflarını sayfalara yerleştir, pul ve damgalarla süsle, sonra dergi olarak bastır.';

  @override
  String get albumsTitle => 'Albümlerin';

  @override
  String get albumsEmptyTitle => 'Henüz bir albümün yok';

  @override
  String get albumsEmptyBody =>
      'Fotoğraflarından ilk albümünü oluştur, sonra onu dergi olarak bastır.';

  @override
  String albumMeta(String number, int pages) {
    return 'Sayı $number · $pages sayfa';
  }

  @override
  String albumsLoadFailures(int count) {
    return '$count albüm açılamadı.';
  }

  @override
  String get customizeBody =>
      'Pullarının ve photobooth sayfalarının görünümünü burada ayarlayacaksın. Albümlerindeki sayfalar bu stilleri kullanır.';

  @override
  String get customizeStamps => 'Pul stilleri';

  @override
  String get customizeStampsBody => 'Pul tabakaları ve pul tipleri';

  @override
  String get customizePhotobooth => 'Photobooth stilleri';

  @override
  String get customizePhotoboothBody => 'Şerit tabakaları ve stiller';

  @override
  String get commonBack => 'Geri';

  @override
  String get commonSave => 'Kaydet';

  @override
  String get newAlbumTheme => 'Tema';

  @override
  String get albumOpenHint => 'Albümü açar';

  @override
  String albumPageLabel(int number) {
    return 'Sayfa $number';
  }

  @override
  String get albumCoverLabel => 'Kapak';

  @override
  String get albumBackLabel => 'Arka kapak';

  @override
  String editorPageOf(int current, int total) {
    return '$current / $total';
  }

  @override
  String get editorPageSettings => 'Sayfa ayarları';

  @override
  String get editorChoosePhoto => 'Fotoğraf seç';

  @override
  String get editorReplacePhoto => 'Fotoğrafı değiştir';

  @override
  String get editorEditText => 'Metni düzenle';

  @override
  String get editorTextLabel => 'Metin';

  @override
  String get editorTextColor => 'Yazı rengi';

  @override
  String get editorColorDefault => 'Şablondaki';

  @override
  String get colorInk => 'Mürekkep';

  @override
  String get colorCard => 'Kırık beyaz';

  @override
  String get colorPostalRed => 'Kırmızı';

  @override
  String get colorPostalBlue => 'Lacivert';

  @override
  String get colorKraft => 'Kraft';

  @override
  String get colorInkMuted => 'Gri';

  @override
  String get editorStampCaption => 'Pul başlığı';

  @override
  String get editorPhotoFailed =>
      'Fotoğraf eklenemedi. Başka bir fotoğraf dene.';

  @override
  String get editorNoSettings => 'Bu sayfanın ayarı yok.';

  @override
  String get toggleTicket => 'Yolculuk bileti';

  @override
  String get toggleTicketHelp => 'Kapatırsan yerine bir not alanı gelir.';

  @override
  String togglePostmark(int number) {
    return 'Pul $number damgası';
  }

  @override
  String get albumSharePdf => 'PDF olarak paylaş';

  @override
  String get albumPdfPreparing => 'PDF hazırlanıyor';

  @override
  String get albumPdfFailed => 'PDF hazırlanamadı. Tekrar dene.';

  @override
  String albumPdfFileName(String title, String number) {
    return '$title · Sayı $number';
  }

  @override
  String pageTripDay(int day) {
    return '$day. gün';
  }

  @override
  String pageCityStats(int photos, int days) {
    return '$photos fotoğraf · $days gün';
  }

  @override
  String get pdfReadingTitle => 'Okuma PDF\'i';

  @override
  String get pdfReadingBody => 'Sayfa sayfa; ekranda okumak ve göndermek için.';

  @override
  String get pdfBookletTitle => 'Baskı kitapçığı';

  @override
  String get pdfBookletBody =>
      'A4\'e bas, ortadan katla, zımbala: A5 bir dergi olur.';

  @override
  String get printGuideTitle => 'Baskı rehberi';

  @override
  String printGuideSheets(int sheets) {
    String _temp0 = intl.Intl.pluralLogic(
      sheets,
      locale: localeName,
      other: '$sheets A4 yaprak, çift taraflı',
      one: '1 A4 yaprak, çift taraflı',
    );
    return '$_temp0';
  }

  @override
  String printGuideNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Sayfa sayısı 4\'ün katı olsun diye arka kapaktan önce $count notlar sayfası eklenecek.',
      one: 'Sayfa sayısı 4\'ün katı olsun diye arka kapaktan önce 1 notlar sayfası eklenecek.',
    );
    return '$_temp0';
  }

  @override
  String get printGuideTell => 'Fotokopiciye şunu söyle';

  @override
  String get printGuideSettings =>
      'A4, çift taraflı, kısa kenardan çevir, %100 ölçek (sayfaya sığdır kapalı).';

  @override
  String get printGuideFold =>
      'Sonra yaprakları sırasıyla üst üste koy, ortadan katla ve sırtından zımbala.';

  @override
  String get printGuideCreate => 'Kitapçık PDF\'ini hazırla';

  @override
  String albumBookletFileName(String title, String number) {
    return '$title · Sayı $number · Kitapçık';
  }

  @override
  String get cropTitle => 'Kadrajı ayarla';

  @override
  String get cropDone => 'Bitti';

  @override
  String get cropHint => 'Sürükle, iki parmakla yakınlaştır';

  @override
  String get cropReset => 'Sıfırla';

  @override
  String get cropReplace => 'Değiştir';

  @override
  String get cropLowRes => 'Bu kadar yakında baskıda bulanık çıkabilir';

  @override
  String get pageStampParAvion => 'PAR AVION';

  @override
  String get pageStampFrom => 'Nereden';

  @override
  String get pageStampTo => 'Nereye';

  @override
  String get stampStyleTitle => 'Pul tipi';

  @override
  String get stampStyleSame => 'Hepsi aynı tip';

  @override
  String stampStyleOne(int number) {
    return 'Pul $number';
  }

  @override
  String get stampStyleClassic => 'Klasik';

  @override
  String get stampStyleAirmail => 'Hava postası';

  @override
  String get stampStyleRound => 'Yuvarlak';

  @override
  String get stampStyleSticker => 'Sticker';

  @override
  String get stampStyleMinimal => 'Minimal';

  @override
  String get stampStyleBoarding => 'Biniş kartı';

  @override
  String get stampStyleNight => 'Gece';

  @override
  String get stampStyleRiso => 'Riso';

  @override
  String get editorStampFrom => 'Nereden';

  @override
  String get editorStampCity => 'Şehir';

  @override
  String get stampStylesBody =>
      'Fotoğraflarından çıkartma kâğıdına basılacak pul tabakaları yap.';

  @override
  String get stampPreviewCaption => 'Moda';

  @override
  String get stampPreviewCity => 'İstanbul';

  @override
  String get cropRemove => 'Kaldır';

  @override
  String get sheetsTitle => 'Pul tabakalarım';

  @override
  String get sheetsEmpty =>
      'Fotoğraflarını pul yap, çıkartma kâğıdına bas, kesip yapıştır.';

  @override
  String get sheetNew => 'Yeni tabaka';

  @override
  String get sheetNameLabel => 'Tabaka adı';

  @override
  String get sheetNameHint => 'ör. Yaz pulları';

  @override
  String get sheetSize => 'Pul boyutu';

  @override
  String get sheetSizeSmall => 'Küçük · 20';

  @override
  String get sheetSizeMedium => 'Orta · 12';

  @override
  String get sheetSizeLarge => 'Büyük · 6';

  @override
  String get sheetChoosePhotos => 'Fotoğrafları seç';

  @override
  String sheetMeta(int count, int pages) {
    return '$count pul · $pages sayfa';
  }

  @override
  String get sheetAddStamps => 'Pul ekle';

  @override
  String sheetPdfFileName(String title) {
    return '$title - pul tabakası';
  }

  @override
  String get sheetDeleteTitle => 'Tabakayı sil';

  @override
  String sheetDeleteBody(String title) {
    return '“$title” silinecek. Galerindeki fotoğraflar etkilenmez. Bu işlem geri alınamaz.';
  }

  @override
  String get sheetPrintHint =>
      'Çıkartma kâğıdına %100 ölçekle bas, kesik çizgilerden kes.';

  @override
  String sheetDefaultName(int number) {
    return 'Pul tabakası $number';
  }

  @override
  String get sheetEditHint =>
      'Pulu düzenlemek için üstüne dokun ya da basılı tut.';

  @override
  String get sheetRemoveStamp => 'Pulu kaldır';

  @override
  String sheetStampEdit(int number) {
    return 'Pul $number, düzenle';
  }

  @override
  String sheetStampEmpty(int number) {
    return 'Boş pul $number, fotoğraf ekle';
  }

  @override
  String get sheetCrop => 'Kadraj';

  @override
  String pageBoothTicket(int count) {
    return 'Kabin · $count poz';
  }

  @override
  String get pageBoothMasthead => 'Kabin Postası';

  @override
  String get boothStylesBody =>
      'Fotoğraflarından photobooth şeritleri yap, çıkartma kâğıdına bas, kesip yapıştır.';

  @override
  String get boothSheetsTitle => 'Şerit tabakalarım';

  @override
  String get boothSheetsEmpty =>
      'Fotoğraflarını seç; her dördü bir photobooth şeridi olsun.';

  @override
  String get boothStyleTitle => 'Şerit stili';

  @override
  String get boothStyleClassic => 'Klasik';

  @override
  String get boothStyleBooth => 'Kabin';

  @override
  String get boothStyleFilm => 'Film';

  @override
  String get boothStyleTicket => 'Bilet';

  @override
  String get boothStylePop => 'Pop';

  @override
  String get boothStyleNight => 'Gece';

  @override
  String get boothStyleInstant => 'Anlık';

  @override
  String get boothStyleRiso => 'Riso';

  @override
  String get boothStyleNewspaper => 'Gazete';

  @override
  String get boothStyleAirmail => 'Hava postası';

  @override
  String get boothStyleSparkle => 'Parıltı';

  @override
  String boothSheetDefaultName(int number) {
    return 'Şerit tabakası $number';
  }

  @override
  String boothSheetMeta(int count, int pages) {
    return '$count şerit · $pages sayfa';
  }

  @override
  String get boothAddStrips => 'Şerit ekle';

  @override
  String get boothEditHint =>
      'Şeridi düzenlemek için üstüne dokun ya da basılı tut. Her dört fotoğraf bir şerit olur.';

  @override
  String boothPdfFileName(String title) {
    return '$title - photobooth şeritleri';
  }

  @override
  String boothStripOne(int number) {
    return 'Şerit $number';
  }

  @override
  String boothStripEdit(int number) {
    return 'Şerit $number, düzenle';
  }

  @override
  String boothStripEmpty(int number) {
    return 'Boş şerit $number, fotoğraf ekle';
  }

  @override
  String get boothCaption => 'Şerit başlığı';

  @override
  String get boothFrames => 'Kareler';

  @override
  String boothFrame(int number) {
    return 'Kare $number, kadrajı düzenle';
  }

  @override
  String boothFrameEmpty(int number) {
    return 'Boş kare $number, fotoğraf ekle';
  }

  @override
  String get boothRemoveStrip => 'Şeridi kaldır';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsLanguage => 'Dil';

  @override
  String get settingsLanguageSystem => 'Sistem dili';

  @override
  String get settingsLanguageHint =>
      'Yeni albümler bu dille başlar. Mevcut albümlerin dili değişmez.';

  @override
  String get settingsAbout => 'Hakkında';

  @override
  String get settingsPrivacy =>
      'Fotoğrafların yalnızca bu cihazda saklanır, hiçbir yere gönderilmez.';

  @override
  String get settingsLanguageTurkish => 'Türkçe';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get stickerAdd => 'Pul ya da şerit ekle';

  @override
  String get stickerAddTitle => 'Sayfaya ekle';

  @override
  String get stickerStamp => 'Pul';

  @override
  String get stickerBooth => 'Photobooth şeridi';

  @override
  String get stickerEdit => 'Düzenle';

  @override
  String get stickerDone => 'Bitti';

  @override
  String get stickerRemove => 'Kaldır';

  @override
  String get stickerSize => 'Boyut';

  @override
  String get stickerSizeSmall => 'Küçük';

  @override
  String get stickerSizeMedium => 'Orta';

  @override
  String get stickerSizeLarge => 'Büyük';

  @override
  String get stickerDragHint => 'Sürükle, iki parmakla döndür';

  @override
  String get stickerSelect => 'Eklenen öğe, seçmek için dokun';

  @override
  String get stickerSelected => 'Seçili öğe, taşımak için sürükle';

  @override
  String stickerFrame(int number) {
    return 'Kare $number';
  }

  @override
  String get stickerStraighten => 'Düzelt';

  @override
  String get stickerRemoved => 'Öğe silindi';

  @override
  String get stickerUndo => 'Geri al';

  @override
  String get stickerTrash => 'Silmek için buraya bırak';

  @override
  String get albumAddPage => 'Sayfa ekle';

  @override
  String get albumAddPageHint => 'Yeni sayfa boş eklenir';

  @override
  String get albumPageDuplicate => 'Kopyala';

  @override
  String get albumPageDelete => 'Sil';

  @override
  String get albumPageDeleted => 'Sayfa silindi';

  @override
  String get albumUndo => 'Geri al';

  @override
  String get albumMoveEarlier => 'Öne taşı';

  @override
  String get albumMoveLater => 'Arkaya taşı';

  @override
  String get albumPageHint => 'Taşımak için basılı tutup sürükle';

  @override
  String get albumBackup => 'Yedekle';

  @override
  String get albumBackupHint =>
      'Fotoğraflar ve sayfalar tek dosyada. Dosyalar\'a ya da iCloud Drive\'a kaydet.';

  @override
  String get albumBackupPreparing => 'Yedek hazırlanıyor…';

  @override
  String get albumBackupFailed => 'Yedek hazırlanamadı. Tekrar dene.';

  @override
  String get albumRestore => 'Yedekten aç';

  @override
  String get albumRestoring => 'Yedek açılıyor…';

  @override
  String albumRestored(String title) {
    return '$title yedekten açıldı';
  }

  @override
  String get albumRestoreFailed =>
      'Bu dosya açılamadı. ZineBooth yedeği olduğundan emin ol.';

  @override
  String get shareTitle => 'Paylaş';

  @override
  String get shareSocialSection => 'Sosyal medya';

  @override
  String get sharePrintSection => 'Baskı';

  @override
  String get shareStoryTitle => 'Story';

  @override
  String get shareStoryBody => 'Instagram ve TikTok için dikey görseller';

  @override
  String get sharePostTitle => 'Gönderi';

  @override
  String get sharePostBody => 'Akış için 4:5 görseller';

  @override
  String get shareCarouselTitle => 'Kaydırmalı gönderi';

  @override
  String get shareCarouselBody =>
      'Açık dergi, sonra sayfalar tek tek. Instagram hepsini almazsa Fotoğraflar\'a kaydedip oradan seç.';

  @override
  String get socialHint =>
      'Düzenlemek için dokun. Değişiklik yalnızca bu görsele uygulanır, albüm değişmez.';

  @override
  String get socialEditHint => 'Düzenlemek için dokun';

  @override
  String get socialShareOne => 'Bunu paylaş';

  @override
  String socialShareAll(int count) {
    return 'Hepsi ($count)';
  }

  @override
  String get socialPreparing => 'Hazırlanıyor…';

  @override
  String get socialFailed => 'Görsel hazırlanamadı. Tekrar dene.';

  @override
  String get pageShareImage => 'Görsel olarak paylaş';

  @override
  String get stickerBoothFramesHint =>
      '1–4 fotoğraf seç; şerit seçtiğin kadar kare olur.';

  @override
  String get boardBackground => 'Arka plan';

  @override
  String get boardShare => 'Paylaş';

  @override
  String get customizeBoards => 'Sayfalarım';

  @override
  String get customizeBoardsBody =>
      'Story ya da gönderi boyutunda sayfa yap; pulları ve şeritleri istediğin yere koy, paylaş.';

  @override
  String get boardsBody =>
      'Arka planını seç, pul ve şerit ekle; sürükle, döndür, boyutunu değiştir. Bitince story ya da gönderi olarak paylaş.';

  @override
  String get boardNew => 'Yeni sayfa';

  @override
  String get boardsEmpty => 'Henüz sayfa yok.';

  @override
  String get boardDelete => 'Sayfayı sil';

  @override
  String boardMeta(String format, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe',
      zero: 'boş',
    );
    return '$format · $_temp0';
  }

  @override
  String get boardStory => 'Story';

  @override
  String get boardPost => 'Gönderi';

  @override
  String boardDefaultName(int number) {
    return 'Sayfa $number';
  }

  @override
  String get boardNameHint => 'Örn. Kapadokya hafta sonu';

  @override
  String get boardFormat => 'Boyut';

  @override
  String get boardCreate => 'Oluştur';

  @override
  String get stampSingle => 'Tek pul yap';

  @override
  String get stampSingleBody =>
      'Tek bir pul, story ya da gönderi olarak paylaşmak için.';

  @override
  String get boothSingle => 'Tek şerit yap';

  @override
  String get boothSingleBody =>
      '1–4 karelik tek bir şerit, story ya da gönderi olarak paylaşmak için.';

  @override
  String itemDeleted(String title) {
    return '“$title” silindi';
  }

  @override
  String get undoCancel => 'İptal et';

  @override
  String get selectionCancel => 'Seçimi kapat';

  @override
  String selectionCount(int count) {
    return '$count seçili';
  }

  @override
  String get selectionShare => 'Seçilenleri paylaş';

  @override
  String get selectionDelete => 'Seçilenleri sil';

  @override
  String get selectionStart => 'Seç';

  @override
  String selectionDeleted(int count) {
    return '$count öğe silindi';
  }

  @override
  String selectionDeleteTitle(int count) {
    return '$count öğeyi sil';
  }

  @override
  String selectionDeleteBody(int count) {
    return 'Seçilen $count öğe silinecek. Galerindeki fotoğraflar etkilenmez.';
  }

  @override
  String get sheetsPdfFileName => 'Tabakalar';
}
