import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/issue/issue.dart';
import '../domain/template/album_theme.dart';
import '../domain/template/template.dart';
import '../backup/album_backup.dart';
import 'issue_store.dart';
import 'photo_image_cache.dart';
import 'template_catalog.dart';

enum LibraryStatus { loading, ready, failed }

/// Uygulamanın dergileri ve onlara bağlı servisler (DECISIONS.md, karar 6).
///
/// Değişiklikler [update] ile gelir: liste hemen güncellenir, diske kısa bir gecikmeyle
/// yazılır (art arda gelen düzenlemeler tek kayda iner). Uygulama arka plana geçerken ve
/// editörden çıkarken [flush] çağrılır.
class IssueLibrary extends ChangeNotifier {
  IssueLibrary({
    required this.openStore,
    this.bundle,
    PhotoImageCache? photos,
    this.saveDelay = const Duration(milliseconds: 400),
  }) : photos = photos ?? PhotoImageCache();

  /// Depoyu açar (uygulamada [IssueStore.open], testlerde geçici klasör).
  final Future<IssueStore> Function() openStore;

  /// Şablon dosyalarının okunduğu bundle (null: uygulamanınki).
  final AssetBundle? bundle;
  final Duration saveDelay;

  /// Ekran önizlemeleri.
  final PhotoImageCache photos;

  LibraryStatus _status = LibraryStatus.loading;
  LibraryStatus get status => _status;

  late IssueStore _store;
  IssueStore get store => _store;

  late TemplateCatalog _catalog;
  TemplateCatalog get catalog => _catalog;

  List<Issue> _issues = const [];

  /// Son düzenlenen önce.
  List<Issue> get issues => _issues;

  /// Albümler (pul tabakaları hariç); listeler, ana sayfa ve sayı numarası bunu kullanır.
  List<Issue> get albums => [
    for (final i in _issues)
      if (!i.isSheet) i,
  ];

  /// Pul tabakaları (karar 33), son düzenlenen önce.
  List<Issue> get sheets => [
    for (final i in _issues)
      if (i.kind == IssueKind.stampSheet) i,
  ];

  /// Photobooth şerit tabakaları (karar 34).
  List<Issue> get boothSheets => [
    for (final i in _issues)
      if (i.kind == IssueKind.boothSheet) i,
  ];

  /// Serbest sosyal sayfalar (karar 42), son düzenlenen önce.
  List<Issue> get boards => [
    for (final i in _issues)
      if (i.kind == IssueKind.board) i,
  ];

  List<IssueLoadFailure> _failures = const [];
  List<IssueLoadFailure> get failures => _failures;

  /// Son kayıt hatası; arayüz bildirir. Başarılı kayıt temizler.
  Object? _saveError;
  Object? get saveError => _saveError;

  /// Son kaydı başarısız olan dergiler; [retrySaves] yeniden yazar.
  final Set<String> _unsaved = {};

  final Map<String, Timer> _timers = {};
  final Map<String, Future<void>> _writes = {};

  /// Yeni albümlerdeki pulların tipi (Özelleştir > Pul stilleri, karar 32).
  StampStyle _defaultStampStyle = StampStyle.classic;
  StampStyle get defaultStampStyle => _defaultStampStyle;

  static const String _stampStylePref = 'defaultStampStyle';

  Future<void> setDefaultStampStyle(StampStyle style) async {
    if (style == _defaultStampStyle) return;
    _defaultStampStyle = style;
    notifyListeners();
    final prefs = {...await _store.readPrefs(), _stampStylePref: style.name};
    await _store.writePrefs(prefs);
  }

  /// Arayüz dili (Ayarlar, karar 35): `tr`, `en` ya da null (cihaz dili). Yeni albümler
  /// arayüz diliyle başlar; mevcut albümlerin baskı dili değişmez.
  String? _languageCode;
  String? get languageCode => _languageCode;

  static const String _languagePref = 'language';

  Future<void> setLanguageCode(String? code) async {
    if (code == _languageCode) return;
    _languageCode = code;
    notifyListeners();
    final prefs = {...await _store.readPrefs()};
    if (code == null) {
      prefs.remove(_languagePref);
    } else {
      prefs[_languagePref] = code;
    }
    await _store.writePrefs(prefs);
  }

  /// Yeni şerit tabakalarının stili (Özelleştir > Photobooth stilleri, karar 34).
  BoothStyle _defaultBoothStyle = BoothStyle.classic;
  BoothStyle get defaultBoothStyle => _defaultBoothStyle;

  static const String _boothStylePref = 'defaultBoothStyle';

  Future<void> setDefaultBoothStyle(BoothStyle style) async {
    if (style == _defaultBoothStyle) return;
    _defaultBoothStyle = style;
    notifyListeners();
    final prefs = {...await _store.readPrefs(), _boothStylePref: style.name};
    await _store.writePrefs(prefs);
  }

  /// [template]'teki pulların hepsi [style]; şablonun kendi tipiyle aynıysa yazılmaz.
  static Map<String, String> _stampStyles(
    Template? template,
    StampStyle style,
  ) => {
    for (final e
        in template?.elements.whereType<StampElement>() ??
            const <StampElement>[])
      if (e.style != style) e.id: style.name,
  };

  /// Pul tabakası şablonları, küçükten büyüğe (karar 33).
  static const List<String> sheetTemplates = [
    'sheet_small',
    'sheet_medium',
    'sheet_large',
  ];

  /// Yeni pul tabakası: tek boş sayfa, bütün pullar [style] tipinde. Hemen kaydedilir.
  Future<Issue> createSheet({
    required String title,
    required String languageCode,
    required String templateId,
    required StampStyle style,
  }) async {
    final now = DateTime.now().toUtc();
    final sheet = Issue(
      id: LocalId.next(),
      title: title.trim(),
      number: sheets.length + 1,
      languageCode: languageCode,
      createdAt: now,
      updatedAt: now,
      kind: IssueKind.stampSheet,
      pages: [_sheetPage(templateId, style)],
    );
    await _store.save(sheet);
    _issues = [sheet, ..._issues];
    notifyListeners();
    return sheet;
  }

  IssuePage _sheetPage(String templateId, StampStyle style) => IssuePage(
    id: LocalId.next(),
    templateId: templateId,
    stampStyles: _stampStyles(_catalog[templateId], style),
  );

  /// Fotoğrafları tabakanın boş pullarına sırayla yerleştirir; yer kalmazsa aynı
  /// boyutta yeni sayfa açar. Yeni sayfanın pulları ilk pulun tipini alır.
  void fillSheet(String issueId, List<PhotoFill> fills) {
    final sheet = byId(issueId);
    if (sheet == null || sheet.pages.isEmpty || fills.isEmpty) return;
    final first = sheet.pages.first;
    final template = _catalog[first.templateId];
    final stamps =
        template?.elements.whereType<StampElement>().toList() ??
        const <StampElement>[];
    if (stamps.isEmpty) return;
    final style = stamps.first.styleIn(first.stampStyles);
    final pages = [...sheet.pages];
    final queue = [...fills];
    var p = 0;
    while (queue.isNotEmpty) {
      if (p == pages.length) pages.add(_sheetPage(first.templateId, style));
      final page = pages[p];
      final photos = {...page.photos};
      for (final e in stamps) {
        if (queue.isEmpty) break;
        if (!photos.containsKey(e.id)) photos[e.id] = queue.removeAt(0);
      }
      pages[p] = page.copyWith(photos: photos);
      p++;
    }
    update(sheet.copyWith(pages: pages));
  }

  /// Tabakadan bir pulu çıkarır; boşalan sayfa (tek sayfa değilse) silinir.
  void removeSheetStamp(String issueId, int pageIndex, String slot) {
    final sheet = byId(issueId);
    if (sheet == null || pageIndex >= sheet.pages.length) return;
    final page = sheet.pages[pageIndex];
    final photos = {...page.photos}..remove(slot);
    final pages = [...sheet.pages];
    if (photos.isEmpty && pages.length > 1) {
      pages.removeAt(pageIndex);
    } else {
      pages[pageIndex] = page.copyWith(photos: photos);
    }
    update(sheet.copyWith(pages: pages));
  }

  /// Yeni serbest sayfa (karar 42): [backgroundId] arka plan şablonuyla tek boş
  /// sayfa. [stickers] verilirse sayfa onlarla açılır (tek pul / tek şerit).
  Future<Issue> createBoard({
    required String title,
    required String languageCode,
    required String backgroundId,
    List<PageSticker> stickers = const [],
    Map<String, PhotoFill> photos = const {},
    Map<String, PhotoAsset> assets = const {},
    Map<String, String> stampStyles = const {},
    Map<String, String> boothStyles = const {},
  }) async {
    final now = DateTime.now().toUtc();
    final board = Issue(
      id: LocalId.next(),
      title: title.trim(),
      number: boards.length + 1,
      languageCode: languageCode,
      createdAt: now,
      updatedAt: now,
      kind: IssueKind.board,
      photos: assets,
      pages: [
        IssuePage(
          id: LocalId.next(),
          templateId: backgroundId,
          stickers: stickers,
          photos: photos,
          stampStyles: stampStyles,
          boothStyles: boothStyles,
        ),
      ],
    );
    await _store.save(board);
    _issues = [board, ..._issues];
    notifyListeners();
    return board;
  }

  /// Serbest sayfanın arka planını değiştirir; nesneler ve yazılar korunur.
  void setBoardBackground(String issueId, String backgroundId) {
    final board = byId(issueId);
    if (board == null || board.pages.isEmpty) return;
    update(
      board.copyWith(
        pages: [board.pages.first.copyWith(templateId: backgroundId)],
      ),
    );
  }

  /// Photobooth şerit tabakası şablonu (karar 34).
  static const String boothSheetTemplate = 'booth_sheet';

  /// Yeni şerit tabakası: tek boş sayfa, bütün şeritler [style]. Hemen kaydedilir.
  Future<Issue> createBoothSheet({
    required String title,
    required String languageCode,
    required BoothStyle style,
  }) async {
    final now = DateTime.now().toUtc();
    final sheet = Issue(
      id: LocalId.next(),
      title: title.trim(),
      number: boothSheets.length + 1,
      languageCode: languageCode,
      createdAt: now,
      updatedAt: now,
      kind: IssueKind.boothSheet,
      pages: [_boothPage(style)],
    );
    await _store.save(sheet);
    _issues = [sheet, ..._issues];
    notifyListeners();
    return sheet;
  }

  List<BoothElement> get _boothStrips =>
      _catalog[boothSheetTemplate]?.elements
          .whereType<BoothElement>()
          .toList() ??
      const [];

  IssuePage _boothPage(BoothStyle style) => IssuePage(
    id: LocalId.next(),
    templateId: boothSheetTemplate,
    boothStyles: {
      for (final e in _boothStrips)
        if (e.style != style) e.id: style.name,
    },
  );

  /// Fotoğrafları dörder dörder boş şeritlere yerleştirir; son şeritte artan kareler boş
  /// kalır. Yer kalmazsa yeni sayfa açılır; yeni şeritler ilk şeridin stilini alır.
  void fillBoothSheet(String issueId, List<PhotoFill> fills) {
    final sheet = byId(issueId);
    final strips = _boothStrips;
    if (sheet == null || sheet.pages.isEmpty || fills.isEmpty) return;
    if (strips.isEmpty) return;
    final style = strips.first.styleIn(sheet.pages.first.boothStyles);
    final pages = [...sheet.pages];
    final queue = [...fills];
    var p = 0;
    while (queue.isNotEmpty) {
      if (p == pages.length) pages.add(_boothPage(style));
      final page = pages[p];
      final photos = {...page.photos};
      for (final e in strips) {
        if (queue.isEmpty) break;
        if (e.frameKeys.any(photos.containsKey)) continue;
        for (final key in e.frameKeys) {
          if (queue.isEmpty) break;
          photos[key] = queue.removeAt(0);
        }
      }
      pages[p] = page.copyWith(photos: photos);
      p++;
    }
    update(sheet.copyWith(pages: pages));
  }

  /// Tabakadan bir şeridi (kareleri, başlığı, yeri) çıkarır; boşalan sayfa (tek sayfa
  /// değilse) silinir.
  void removeBoothStrip(String issueId, int pageIndex, String stripId) {
    final sheet = byId(issueId);
    final strip = _boothStrips.where((e) => e.id == stripId).firstOrNull;
    if (sheet == null || strip == null || pageIndex >= sheet.pages.length) {
      return;
    }
    final page = sheet.pages[pageIndex];
    final photos = {...page.photos}
      ..removeWhere((k, _) => strip.frameKeys.contains(k));
    final texts = {...page.texts}
      ..remove(strip.captionKey)
      ..remove(strip.cityKey);
    final pages = [...sheet.pages];
    if (photos.isEmpty && pages.length > 1) {
      pages.removeAt(pageIndex);
    } else {
      pages[pageIndex] = page.copyWith(photos: photos, texts: texts);
    }
    update(sheet.copyWith(pages: pages));
  }

  /// Depoyu açar ve dergileri okur. Açılamazsa tekrar çağrılabilir ("Tekrar dene").
  Future<void> init() async {
    if (_status != LibraryStatus.loading) {
      _status = LibraryStatus.loading;
      notifyListeners();
    }
    try {
      _store = await openStore();
      _catalog = await TemplateCatalog.load(bundle);
      final listing = await _store.list();
      _issues = listing.issues;
      _failures = listing.failures;
      final prefs = await _store.readPrefs();
      _defaultStampStyle =
          StampStyle.values
              .where((v) => v.name == prefs[_stampStylePref])
              .firstOrNull ??
          StampStyle.classic;
      final language = prefs[_languagePref];
      _languageCode = language is String ? language : null;
      _defaultBoothStyle =
          BoothStyle.values
              .where((v) => v.name == prefs[_boothStylePref])
              .firstOrNull ??
          BoothStyle.classic;
      _status = LibraryStatus.ready;
    } catch (e, s) {
      debugPrint('Kütüphane açılamadı: $e\n$s');
      _status = LibraryStatus.failed;
    }
    notifyListeners();
  }

  /// Sıradaki sayı numarası: okunabilen dergilerin en büyüğünün bir fazlası.
  ///
  /// Bellekteki listeden hesaplanır, diske gitmez (formu bekletmemek için).
  int get nextIssueNumber {
    var max = 0;
    for (final i in albums) {
      if (i.number > max) max = i.number;
    }
    return max + 1;
  }

  Issue? byId(String id) {
    for (final i in _issues) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// Yeni dergi: temanın başlangıç sayfalarıyla açılır (karar 22). Tema bulunmazsa
  /// kapak ve arka kapakla başlar (PRODUCT.md §4). Hemen kaydedilir.
  Future<Issue> create({
    required String title,
    required String languageCode,
    String themeId = AlbumTheme.classicId,
  }) async {
    final now = DateTime.now().toUtc();
    final theme = _catalog.theme(themeId);
    final templateIds =
        theme?.startPages ??
        [
          for (final kind in const [TemplateKind.cover, TemplateKind.back])
            _catalog.ofKind(kind).first.id,
        ];
    final issue = Issue(
      id: LocalId.next(),
      title: title.trim(),
      number: nextIssueNumber,
      languageCode: languageCode,
      createdAt: now,
      updatedAt: now,
      themeId: theme?.id ?? AlbumTheme.classicId,
      pages: [
        for (final templateId in templateIds)
          IssuePage(
            id: LocalId.next(),
            templateId: templateId,
            stampStyles: _stampStyles(_catalog[templateId], _defaultStampStyle),
          ),
      ],
    );
    try {
      await _store.save(issue);
    } catch (e) {
      _saveError = e;
      notifyListeners();
      rethrow;
    }
    _issues = [issue, ..._issues];
    notifyListeners();
    return issue;
  }

  /// Dergiyi değiştirir; düzenleme zamanı güncellenir, kayıt kısa bir gecikmeyle yapılır.
  void update(Issue issue) {
    final updated = issue.copyWith(updatedAt: DateTime.now().toUtc());
    _issues = [
      updated,
      for (final i in _issues)
        if (i.id != issue.id) i,
    ];
    _timers[issue.id]?.cancel();
    _timers[issue.id] = Timer(saveDelay, () => _write(issue.id));
    notifyListeners();
  }

  /// Kapak ve arka kapak sabittir: taşınmaz, kopyalanmaz, silinmez (karar 39).
  bool isFixedPage(Issue issue, int index) {
    final kind = _catalog[issue.pages[index].templateId]?.kind;
    return kind == TemplateKind.cover || kind == TemplateKind.back;
  }

  /// Sayfaların taşınabildiği aralık (dahil); taşınabilir sayfa yoksa null.
  (int, int)? movableRange(Issue issue) {
    int? first;
    int? last;
    for (var i = 0; i < issue.pages.length; i++) {
      if (isFixedPage(issue, i)) continue;
      first ??= i;
      last = i;
    }
    return first == null ? null : (first, last!);
  }

  /// Yeni sayfanın yeri: arka kapaktan hemen önce (arka kapak yoksa en sonda).
  int insertIndex(Issue issue) {
    final back = issue.pages.lastIndexWhere(
      (p) => _catalog[p.templateId]?.kind == TemplateKind.back,
    );
    return back < 0 ? issue.pages.length : back;
  }

  /// Albüme boş bir sayfa ekler (arka kapaktan önce); eklenen sayfanın sırasını döndürür.
  int addPage(String issueId, String templateId) {
    final issue = byId(issueId)!;
    final index = insertIndex(issue);
    final page = IssuePage(
      id: LocalId.next(),
      templateId: templateId,
      stampStyles: _stampStyles(_catalog[templateId], _defaultStampStyle),
    );
    update(issue.copyWith(pages: [...issue.pages]..insert(index, page)));
    return index;
  }

  /// Sayfayı içeriğiyle hemen arkasına kopyalar (fotoğraf dosyaları paylaşılır).
  void duplicatePage(String issueId, int index) {
    final issue = byId(issueId)!;
    if (isFixedPage(issue, index)) return;
    final copy = issue.pages[index].copyWith(id: LocalId.next());
    update(issue.copyWith(pages: [...issue.pages]..insert(index + 1, copy)));
  }

  /// Sayfayı siler ve geri almak için döndürür. Fotoğraf dosyaları hemen silinmez:
  /// kullanılmayanları [IssueStore.removeUnusedPhotos] sonra temizler.
  IssuePage? removePage(String issueId, int index) {
    final issue = byId(issueId)!;
    if (isFixedPage(issue, index)) return null;
    final page = issue.pages[index];
    update(issue.copyWith(pages: [...issue.pages]..removeAt(index)));
    return page;
  }

  /// Silinen sayfayı eski yerine geri koyar.
  void restorePage(String issueId, int index, IssuePage page) {
    final issue = byId(issueId);
    if (issue == null) return;
    final at = index.clamp(0, issue.pages.length);
    update(issue.copyWith(pages: [...issue.pages]..insert(at, page)));
  }

  /// Sayfayı [to] sırasına taşır; hedef taşınabilir aralığa sıkıştırılır.
  void movePage(String issueId, int from, int to) {
    final issue = byId(issueId)!;
    final range = movableRange(issue);
    if (range == null || isFixedPage(issue, from)) return;
    final target = to.clamp(range.$1, range.$2);
    if (target == from) return;
    final pages = [...issue.pages];
    pages.insert(target, pages.removeAt(from));
    update(issue.copyWith(pages: pages));
  }

  /// Bekleyen bütün kayıtları hemen yapar.
  Future<void> flush() async {
    final ids = _timers.keys.toList();
    for (final t in _timers.values) {
      t.cancel();
    }
    _timers.clear();
    await Future.wait([for (final id in ids) _write(id)]);
  }

  /// Kaydedilemeyen dergileri yeniden yazar. Bekleyen bir şey yoksa hatayı temizler.
  Future<void> retrySaves() async {
    final ids = _unsaved.toList();
    if (ids.isEmpty) {
      if (_saveError != null) {
        _saveError = null;
        notifyListeners();
      }
      return;
    }
    await Future.wait([for (final id in ids) _write(id)]);
  }

  /// Aynı derginin kayıtları sırayla yapılır; her kayıt o anki en son hâli yazar.
  Future<void> _write(String id) {
    _timers.remove(id);
    final previous = _writes[id] ?? Future<void>.value();
    final next = previous.then((_) async {
      final issue = byId(id);
      if (issue == null) return;
      try {
        await _store.save(issue);
        _unsaved.remove(id);
        if (_saveError != null && _unsaved.isEmpty) {
          _saveError = null;
          notifyListeners();
        }
      } catch (e) {
        _unsaved.add(id);
        _saveError = e;
        notifyListeners();
      }
    });
    _writes[id] = next;
    return next.whenComplete(() {
      if (identical(_writes[id], next)) _writes.remove(id);
    });
  }

  /// Albümü [target] dosyasına yedekler (karar 40). Bekleyen kayıt önce yazılır.
  Future<File> exportBackup(String issueId, File target) async {
    await flush();
    return AlbumBackup.export(
      store: _store,
      issue: byId(issueId)!,
      target: target,
    );
  }

  /// Yedeği yeni bir albüm olarak ekler ve döndürür (her zaman kopya, karar 40).
  /// Okunamazsa [BackupFormatException]; listede değişiklik olmaz.
  Future<Issue> importBackup(File source) async {
    final issue = await AlbumBackup.import(store: _store, source: source);
    _issues = [issue, ..._issues]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();
    return issue;
  }

  /// Listeden çıkarır, diskte bırakır: kaydırarak silmede "Geri al" süresince.
  /// Kalıcı silme sonra [delete] ile; uygulama bu arada kapanırsa kayıt geri gelir.
  Issue? hide(String id) {
    final issue = byId(id);
    if (issue == null) return null;
    _issues = [
      for (final i in _issues)
        if (i.id != id) i,
    ];
    notifyListeners();
    return issue;
  }

  /// [hide] ile çıkarılanı listeye geri koyar.
  void unhide(Issue issue) {
    if (byId(issue.id) != null) return;
    _issues = [issue, ..._issues]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    notifyListeners();
  }

  /// Dergiyi ve fotoğraflarını siler (onayı arayüz alır).
  Future<void> delete(String id) async {
    _timers.remove(id)?.cancel();
    _unsaved.remove(id);
    await _writes[id];
    await _store.delete(id);
    photos.evictPrefix('$id/');
    _issues = [
      for (final i in _issues)
        if (i.id != id) i,
    ];
    notifyListeners();
  }

  /// Önizleme önbelleğinin anahtarı.
  static String photoKey(String issueId, String photoId) => '$issueId/$photoId';

  @override
  void dispose() {
    for (final t in _timers.values) {
      t.cancel();
    }
    super.dispose();
  }
}
