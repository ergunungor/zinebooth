// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'ZineBooth';

  @override
  String get commonLoading => 'Loading';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonClose => 'Close';

  @override
  String pageSeason(String season, String year) {
    String _temp0 = intl.Intl.selectLogic(season, {
      'winter': 'Winter',
      'spring': 'Spring',
      'summer': 'Summer',
      'autumn': 'Autumn',
      'other': '',
    });
    return '$_temp0 $year';
  }

  @override
  String pagePhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String pageCityCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cities',
      one: '1 city',
    );
    return '$_temp0';
  }

  @override
  String pageIssueLine(String number, String date) {
    return 'Issue $number · $date';
  }

  @override
  String pageCoverSummary(int cities, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      cities,
      locale: localeName,
      other: '$cities cities',
      one: '1 city',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos photos',
      one: '1 photo',
    );
    return 'In this issue: $_temp0, $_temp1.';
  }

  @override
  String pageCoverSummaryPhotos(int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos photos',
      one: '1 photo',
    );
    return 'In this issue: $_temp0.';
  }

  @override
  String pageAppCredit(String app) {
    return 'Made with $app';
  }

  @override
  String pageStampNumber(String number) {
    return 'No. $number';
  }

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonOptions => 'Options';

  @override
  String get newIssueNameLabel => 'Album name';

  @override
  String get newIssueNameHint => 'e.g. Lisbon';

  @override
  String newIssueNameHelper(String number) {
    return 'The issue number is set automatically: $number.';
  }

  @override
  String get newIssueCreate => 'Create';

  @override
  String get deleteIssueTitle => 'Delete album';

  @override
  String deleteIssueBody(String title) {
    return '“$title” and all its pages will be deleted. Photos in your library aren\'t affected. This can\'t be undone.';
  }

  @override
  String get tabHome => 'Home';

  @override
  String get tabAlbums => 'Albums';

  @override
  String get tabCustomize => 'Custom';

  @override
  String get newAlbum => 'New album';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonSoon => 'Coming soon';

  @override
  String get libraryLoading => 'Opening your albums';

  @override
  String get libraryFailedTitle => 'Your albums couldn\'t be opened';

  @override
  String get libraryFailedBody =>
      'Something stopped your albums from loading. Try again, and if it keeps happening, close and reopen the app.';

  @override
  String get saveFailed =>
      'Your changes couldn\'t be saved. Make sure your device has free space.';

  @override
  String get homeThisMonth => 'This month';

  @override
  String get homeContinue => 'Continue';

  @override
  String homePrintHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count more pages to print',
      one: 'Add 1 more page to print',
    );
    return '$_temp0';
  }

  @override
  String get homePrintReady => 'Page count is ready to print';

  @override
  String get homeEmptyTitle => 'Start your first album';

  @override
  String get homeEmptyBody =>
      'Place your photos on pages, add stamps and postmarks, then print it as a zine.';

  @override
  String get albumsTitle => 'Your albums';

  @override
  String get albumsEmptyTitle => 'You don\'t have an album yet';

  @override
  String get albumsEmptyBody =>
      'Turn your photos into your first album, then print it as a zine.';

  @override
  String albumMeta(String number, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages',
      one: '1 page',
    );
    return 'Issue $number · $_temp0';
  }

  @override
  String albumsLoadFailures(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count albums couldn\'t be opened.',
      one: '1 album couldn\'t be opened.',
    );
    return '$_temp0';
  }

  @override
  String get customizeBody =>
      'Set how your stamps and photobooth pages look. Pages in your albums use these styles.';

  @override
  String get customizeStamps => 'Stamp styles';

  @override
  String get customizeStampsBody => 'Stamp sheets and stamp types';

  @override
  String get customizePhotobooth => 'Photobooth styles';

  @override
  String get customizePhotoboothBody => 'Strip sheets and styles';

  @override
  String get commonBack => 'Back';

  @override
  String get commonSave => 'Save';

  @override
  String get newAlbumTheme => 'Theme';

  @override
  String get albumOpenHint => 'Opens the album';

  @override
  String albumPageLabel(int number) {
    return 'Page $number';
  }

  @override
  String get albumCoverLabel => 'Cover';

  @override
  String get albumBackLabel => 'Back cover';

  @override
  String editorPageOf(int current, int total) {
    return '$current / $total';
  }

  @override
  String get editorPageSettings => 'Page settings';

  @override
  String get editorChoosePhoto => 'Choose photo';

  @override
  String get editorReplacePhoto => 'Replace photo';

  @override
  String get editorEditText => 'Edit text';

  @override
  String get editorTextLabel => 'Text';

  @override
  String get editorTextColor => 'Text colour';

  @override
  String get editorColorDefault => 'Template';

  @override
  String get colorInk => 'Ink';

  @override
  String get colorCard => 'Off-white';

  @override
  String get colorPostalRed => 'Red';

  @override
  String get colorPostalBlue => 'Navy';

  @override
  String get colorKraft => 'Kraft';

  @override
  String get colorInkMuted => 'Grey';

  @override
  String get editorStampCaption => 'Stamp caption';

  @override
  String get editorPhotoFailed => 'Couldn\'t add the photo. Try another one.';

  @override
  String get editorNoSettings => 'This page has no settings.';

  @override
  String get toggleTicket => 'Boarding pass';

  @override
  String get toggleTicketHelp => 'Turn it off to get a note area instead.';

  @override
  String togglePostmark(int number) {
    return 'Stamp $number postmark';
  }

  @override
  String get albumSharePdf => 'Share as PDF';

  @override
  String get albumPdfPreparing => 'Preparing PDF';

  @override
  String get albumPdfFailed => 'Couldn\'t prepare the PDF. Try again.';

  @override
  String albumPdfFileName(String title, String number) {
    return '$title · Issue $number';
  }

  @override
  String pageTripDay(int day) {
    return 'Day $day';
  }

  @override
  String pageCityStats(int photos, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos photos',
      one: '1 photo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get pdfReadingTitle => 'Reading PDF';

  @override
  String get pdfReadingBody =>
      'Page by page, for reading on screen and sending.';

  @override
  String get pdfBookletTitle => 'Print booklet';

  @override
  String get pdfBookletBody => 'Print on A4, fold in half, staple: an A5 zine.';

  @override
  String get printGuideTitle => 'Print guide';

  @override
  String printGuideSheets(int sheets) {
    String _temp0 = intl.Intl.pluralLogic(
      sheets,
      locale: localeName,
      other: '$sheets A4 sheets, double-sided',
      one: '1 A4 sheet, double-sided',
    );
    return '$_temp0';
  }

  @override
  String printGuideNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'To make the page count a multiple of 4, $count notes pages will be added before the back cover.',
      one: 'To make the page count a multiple of 4, 1 notes page will be added before the back cover.',
    );
    return '$_temp0';
  }

  @override
  String get printGuideTell => 'Tell the print shop';

  @override
  String get printGuideSettings =>
      'A4, double-sided, flip on the short edge, 100% scale (fit to page off).';

  @override
  String get printGuideFold =>
      'Then stack the sheets in order, fold them in half and staple along the spine.';

  @override
  String get printGuideCreate => 'Prepare booklet PDF';

  @override
  String albumBookletFileName(String title, String number) {
    return '$title · Issue $number · Booklet';
  }

  @override
  String get cropTitle => 'Adjust framing';

  @override
  String get cropDone => 'Done';

  @override
  String get cropHint => 'Drag, pinch to zoom';

  @override
  String get cropReset => 'Reset';

  @override
  String get cropReplace => 'Replace';

  @override
  String get cropLowRes => 'May print blurry at this zoom';

  @override
  String get pageStampParAvion => 'PAR AVION';

  @override
  String get pageStampFrom => 'From';

  @override
  String get pageStampTo => 'To';

  @override
  String get stampStyleTitle => 'Stamp type';

  @override
  String get stampStyleSame => 'All the same type';

  @override
  String stampStyleOne(int number) {
    return 'Stamp $number';
  }

  @override
  String get stampStyleClassic => 'Classic';

  @override
  String get stampStyleAirmail => 'Airmail';

  @override
  String get stampStyleRound => 'Round';

  @override
  String get stampStyleSticker => 'Sticker';

  @override
  String get stampStyleMinimal => 'Minimal';

  @override
  String get stampStyleBoarding => 'Boarding pass';

  @override
  String get stampStyleNight => 'Night';

  @override
  String get stampStyleRiso => 'Riso';

  @override
  String get editorStampFrom => 'From';

  @override
  String get editorStampCity => 'City';

  @override
  String get stampStylesBody =>
      'Make stamp sheets from your photos to print on sticker paper.';

  @override
  String get stampPreviewCaption => 'Sunset';

  @override
  String get stampPreviewCity => 'Lisbon';

  @override
  String get cropRemove => 'Remove';

  @override
  String get sheetsTitle => 'My stamp sheets';

  @override
  String get sheetsEmpty =>
      'Turn your photos into stamps, print them on sticker paper, cut and stick.';

  @override
  String get sheetNew => 'New sheet';

  @override
  String get sheetNameLabel => 'Sheet name';

  @override
  String get sheetNameHint => 'e.g. Summer stamps';

  @override
  String get sheetSize => 'Stamp size';

  @override
  String get sheetSizeSmall => 'Small · 20';

  @override
  String get sheetSizeMedium => 'Medium · 12';

  @override
  String get sheetSizeLarge => 'Large · 6';

  @override
  String get sheetChoosePhotos => 'Choose photos';

  @override
  String sheetMeta(int count, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stamps',
      one: '1 stamp',
    );
    String _temp1 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages',
      one: '1 page',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get sheetAddStamps => 'Add stamps';

  @override
  String sheetPdfFileName(String title) {
    return '$title - stamp sheet';
  }

  @override
  String get sheetDeleteTitle => 'Delete sheet';

  @override
  String sheetDeleteBody(String title) {
    return '“$title” will be deleted. Photos in your library aren\'t affected. This can\'t be undone.';
  }

  @override
  String get sheetPrintHint =>
      'Print on sticker paper at 100% scale and cut along the dashed lines.';

  @override
  String sheetDefaultName(int number) {
    return 'Stamp sheet $number';
  }

  @override
  String get sheetEditHint => 'Tap or press and hold a stamp to edit it.';

  @override
  String get sheetRemoveStamp => 'Remove stamp';

  @override
  String sheetStampEdit(int number) {
    return 'Stamp $number, edit';
  }

  @override
  String sheetStampEmpty(int number) {
    return 'Empty stamp $number, add a photo';
  }

  @override
  String get sheetCrop => 'Framing';

  @override
  String pageBoothTicket(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shots',
      one: '1 shot',
    );
    return 'Booth · $_temp0';
  }

  @override
  String get pageBoothMasthead => 'Booth Gazette';

  @override
  String get boothStylesBody =>
      'Turn your photos into photobooth strips to print on sticker paper, cut and stick.';

  @override
  String get boothSheetsTitle => 'My strip sheets';

  @override
  String get boothSheetsEmpty =>
      'Pick your photos; every four become a photobooth strip.';

  @override
  String get boothStyleTitle => 'Strip style';

  @override
  String get boothStyleClassic => 'Classic';

  @override
  String get boothStyleBooth => 'Booth';

  @override
  String get boothStyleFilm => 'Film';

  @override
  String get boothStyleTicket => 'Ticket';

  @override
  String get boothStylePop => 'Pop';

  @override
  String get boothStyleNight => 'Night';

  @override
  String get boothStyleInstant => 'Instant';

  @override
  String get boothStyleRiso => 'Riso';

  @override
  String get boothStyleNewspaper => 'Newspaper';

  @override
  String get boothStyleAirmail => 'Airmail';

  @override
  String get boothStyleSparkle => 'Sparkle';

  @override
  String boothSheetDefaultName(int number) {
    return 'Strip sheet $number';
  }

  @override
  String boothSheetMeta(int count, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count strips',
      one: '1 strip',
    );
    String _temp1 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages pages',
      one: '1 page',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get boothAddStrips => 'Add strips';

  @override
  String get boothEditHint =>
      'Tap or press and hold a strip to edit it. Every four photos make one strip.';

  @override
  String boothPdfFileName(String title) {
    return '$title - photobooth strips';
  }

  @override
  String boothStripOne(int number) {
    return 'Strip $number';
  }

  @override
  String boothStripEdit(int number) {
    return 'Strip $number, edit';
  }

  @override
  String boothStripEmpty(int number) {
    return 'Empty strip $number, add photos';
  }

  @override
  String get boothCaption => 'Strip caption';

  @override
  String get boothFrames => 'Frames';

  @override
  String boothFrame(int number) {
    return 'Frame $number, adjust framing';
  }

  @override
  String boothFrameEmpty(int number) {
    return 'Empty frame $number, add a photo';
  }

  @override
  String get boothRemoveStrip => 'Remove strip';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System language';

  @override
  String get settingsLanguageHint =>
      'New albums start in this language. Existing albums keep theirs.';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsPrivacy =>
      'Your photos are stored only on this device and are never sent anywhere.';

  @override
  String get settingsLanguageTurkish => 'Türkçe';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get stickerAdd => 'Add stamp or strip';

  @override
  String get stickerAddTitle => 'Add to page';

  @override
  String get stickerStamp => 'Stamp';

  @override
  String get stickerBooth => 'Photobooth strip';

  @override
  String get stickerEdit => 'Edit';

  @override
  String get stickerDone => 'Done';

  @override
  String get stickerRemove => 'Remove';

  @override
  String get stickerSize => 'Size';

  @override
  String get stickerSizeSmall => 'Small';

  @override
  String get stickerSizeMedium => 'Medium';

  @override
  String get stickerSizeLarge => 'Large';

  @override
  String get stickerDragHint => 'Drag, twist with two fingers';

  @override
  String get stickerSelect => 'Added item, tap to select';

  @override
  String get stickerSelected => 'Selected item, drag to move';

  @override
  String stickerFrame(int number) {
    return 'Frame $number';
  }

  @override
  String get stickerStraighten => 'Straighten';

  @override
  String get stickerRemoved => 'Item removed';

  @override
  String get stickerUndo => 'Undo';

  @override
  String get stickerTrash => 'Drop here to delete';

  @override
  String get albumAddPage => 'Add page';

  @override
  String get albumAddPageHint => 'New pages are added empty';

  @override
  String get albumPageDuplicate => 'Duplicate';

  @override
  String get albumPageDelete => 'Delete';

  @override
  String get albumPageDeleted => 'Page deleted';

  @override
  String get albumUndo => 'Undo';

  @override
  String get albumMoveEarlier => 'Move earlier';

  @override
  String get albumMoveLater => 'Move later';

  @override
  String get albumPageHint => 'Press and hold, then drag to move';

  @override
  String get albumBackup => 'Back up';

  @override
  String get albumBackupHint =>
      'Photos and pages in one file. Save it to Files or iCloud Drive.';

  @override
  String get albumBackupPreparing => 'Preparing backup…';

  @override
  String get albumBackupFailed => 'Couldn\'t prepare the backup. Try again.';

  @override
  String get albumRestore => 'Restore from backup';

  @override
  String get albumRestoring => 'Restoring backup…';

  @override
  String albumRestored(String title) {
    return '$title restored';
  }

  @override
  String get albumRestoreFailed =>
      'Couldn\'t open this file. Make sure it\'s a ZineBooth backup.';

  @override
  String get shareTitle => 'Share';

  @override
  String get shareSocialSection => 'Social media';

  @override
  String get sharePrintSection => 'Print';

  @override
  String get shareStoryTitle => 'Story';

  @override
  String get shareStoryBody => 'Vertical images for Instagram and TikTok';

  @override
  String get sharePostTitle => 'Post';

  @override
  String get sharePostBody => '4:5 images for your feed';

  @override
  String get shareCarouselTitle => 'Carousel post';

  @override
  String get shareCarouselBody =>
      'An open spread, then each page. If Instagram doesn\'t take them all, save to Photos and pick them there.';

  @override
  String get socialHint =>
      'Tap to edit. Changes apply to this image only; your album stays the same.';

  @override
  String get socialEditHint => 'Tap to edit';

  @override
  String get socialShareOne => 'Share this';

  @override
  String socialShareAll(int count) {
    return 'All ($count)';
  }

  @override
  String get socialPreparing => 'Preparing…';

  @override
  String get socialFailed => 'Couldn\'t prepare the image. Try again.';

  @override
  String get pageShareImage => 'Share as image';

  @override
  String get stickerBoothFramesHint =>
      'Pick 1–4 photos; the strip gets one frame per photo.';

  @override
  String get boardBackground => 'Background';

  @override
  String get boardShare => 'Share';

  @override
  String get customizeBoards => 'My pages';

  @override
  String get customizeBoardsBody =>
      'Make a story- or post-sized page; place stamps and strips anywhere, then share.';

  @override
  String get boardsBody =>
      'Pick a background, add stamps and strips; drag, rotate and resize them. Share it as a story or post when you\'re done.';

  @override
  String get boardNew => 'New page';

  @override
  String get boardsEmpty => 'No pages yet.';

  @override
  String get boardDelete => 'Delete page';

  @override
  String boardMeta(String format, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'empty',
    );
    return '$format · $_temp0';
  }

  @override
  String get boardStory => 'Story';

  @override
  String get boardPost => 'Post';

  @override
  String boardDefaultName(int number) {
    return 'Page $number';
  }

  @override
  String get boardNameHint => 'e.g. Weekend in Lisbon';

  @override
  String get boardFormat => 'Size';

  @override
  String get boardCreate => 'Create';

  @override
  String get stampSingle => 'Make a single stamp';

  @override
  String get stampSingleBody => 'One stamp, to share as a story or post.';

  @override
  String get boothSingle => 'Make a single strip';

  @override
  String get boothSingleBody =>
      'One strip of 1–4 frames, to share as a story or post.';

  @override
  String itemDeleted(String title) {
    return '“$title” deleted';
  }

  @override
  String get undoCancel => 'Cancel';

  @override
  String get selectionCancel => 'Exit selection';

  @override
  String selectionCount(int count) {
    return '$count selected';
  }

  @override
  String get selectionShare => 'Share selected';

  @override
  String get selectionDelete => 'Delete selected';

  @override
  String get selectionStart => 'Select';

  @override
  String selectionDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items deleted',
      one: '1 item deleted',
    );
    return '$_temp0';
  }

  @override
  String selectionDeleteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count items',
      one: 'Delete 1 item',
    );
    return '$_temp0';
  }

  @override
  String selectionDeleteBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count selected items will be deleted.',
      one: 'The selected item will be deleted.',
    );
    return '$_temp0 Photos in your gallery aren\'t affected.';
  }

  @override
  String get sheetsPdfFileName => 'Sheets';
}
