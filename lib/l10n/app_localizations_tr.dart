// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appTitle => 'Zine';

  @override
  String get commonLoading => 'Yükleniyor';

  @override
  String get commonClear => 'Temizle';

  @override
  String get commonClose => 'Kapat';

  @override
  String get devPhotoProbe => 'Fotoğraf denemesi';

  @override
  String get devGallery => 'Tasarım sistemi';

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
  String get devTemplatePreview => 'Şablon önizleme';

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
  String get customizeStampsBody => 'Kenar, kağıt rengi, posta damgası';

  @override
  String get customizePhotobooth => 'Photobooth stilleri';

  @override
  String get customizePhotoboothBody => 'Şerit düzeni, çerçeve, tarih';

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
}
