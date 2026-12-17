import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../design_system/foundations/text_case.dart';
import '../design_system/tokens/app_palette.dart';
import '../domain/issue/issue.dart';
import '../domain/template/template.dart';
import 'album_stats.dart';

/// Otomatik metinlerin dile bağlı biçimleri.
///
/// Derginin dilinden kurulur (arayüz dilinden bağımsız olabilir). Tarih biçimleri `intl`
/// verisini kullanır: uygulamada `GlobalMaterialLocalizations` yükler, testlerde
/// `initializeDateFormatting()` çağrılır.
class PageStrings {
  PageStrings(this.languageCode)
    : _l10n = lookupAppLocalizations(Locale(languageCode));

  final String languageCode;
  final AppLocalizations _l10n;

  Locale get locale => Locale(languageCode);

  /// "Sayı 03 · Eylül 2026".
  String issueLine(int number, DateTime date) => _l10n.pageIssueLine(
    number.toString().padLeft(2, '0'),
    DateFormat.yMMMM(languageCode).format(date),
  );

  /// "Bu sayıda: 3 şehir, 47 fotoğraf."
  String coverSummary({required int cities, required int photos}) => cities == 0
      ? _l10n.pageCoverSummaryPhotos(photos)
      : _l10n.pageCoverSummary(cities, photos);

  /// "Zine ile yapıldı".
  String get appCredit => _l10n.pageAppCredit(_l10n.appTitle);

  /// Pul tiplerinin sabit baskı yazıları (karar 32).
  String get stampParAvion => _l10n.pageStampParAvion;
  String get stampFrom => _l10n.pageStampFrom;
  String get stampTo => _l10n.pageStampTo;

  /// Photobooth şeritlerinin sabit baskı yazıları (karar 34).
  String boothTicket(int frames) => _l10n.pageBoothTicket(frames);
  String get boothMasthead => _l10n.pageBoothMasthead;

  /// "Şub" (noktasız kısa ay adı).
  String monthShort(DateTime d) =>
      DateFormat.MMM(languageCode).format(d).replaceAll('.', '');

  /// "No. 024".
  String stampNumber(int number) =>
      _l10n.pageStampNumber(number.toString().padLeft(3, '0'));

  /// "14 Eylül 2026".
  String photoDate(DateTime date) =>
      DateFormat.yMMMMd(languageCode).format(date);

  /// Tarih aralığı: "04–07 KAS", aylar farklıysa "28 EKİ–03 KAS", tek günse "04 KAS".
  String dateRange(DateTime first, DateTime last) {
    String day(DateTime d) => d.day.toString().padLeft(2, '0');
    String month(DateTime d) =>
        DateFormat.MMM(languageCode).format(d).replaceAll('.', '');
    final sameDay =
        first.year == last.year &&
        first.month == last.month &&
        first.day == last.day;
    final sameMonth = first.year == last.year && first.month == last.month;
    final text = sameDay
        ? '${day(first)} ${month(first)}'
        : sameMonth
        ? '${day(first)}–${day(last)} ${month(last)}'
        : '${day(first)} ${month(first)}–${day(last)} ${month(last)}';
    return AppTextCase.upper(text, locale);
  }

  /// Damga tarihi: "06 KAS 26".
  /// "Kış 2026". Aralık–Şubat kış, Mart–Mayıs ilkbahar, Haziran–Ağustos yaz,
  /// Eylül–Kasım sonbahar. Yıl, tarihin kendi yılıdır.
  String season(DateTime date) => _l10n.pageSeason(switch (date.month) {
    12 || 1 || 2 => 'winter',
    >= 3 && <= 5 => 'spring',
    >= 6 && <= 8 => 'summer',
    _ => 'autumn',
  }, date.year.toString());

  String photoCountLine(int count) => _l10n.pagePhotoCount(count);
  String cityCountLine(int count) => _l10n.pageCityCount(count);

  /// "01 · Alfama, 21.40". Saat noktayla ayrılır (dergi künyesi geleneği).
  String photoLabel(int number, {String? city, DateTime? time}) {
    final where = [
      ?city,
      if (time != null) DateFormat('HH.mm', languageCode).format(time),
    ].join(', ');
    final n = number.toString().padLeft(2, '0');
    return where.isEmpty ? n : '$n · $where';
  }

  /// Binlik ayraçlı tam sayı: "1.140" (TR), "1,140" (EN).
  String integer(int n) => NumberFormat.decimalPattern(languageCode).format(n);

  /// Saat, künyedeki gibi noktalı: "06.40".
  String time(DateTime t) => DateFormat('HH.mm', languageCode).format(t);

  /// Ay adı: "Ağustos".
  String month(DateTime d) => DateFormat.MMMM(languageCode).format(d);

  /// Gün ve ay: "14 Ağustos".
  String dayMonth(DateTime d) => DateFormat.MMMMd(languageCode).format(d);

  /// "1. gün".
  String tripDay(int day) => _l10n.pageTripDay(day);

  /// "96 fotoğraf · 5 gün"; gün bilgisi yoksa yalnızca "96 fotoğraf".
  String cityStats(CityStat c) => c.days == 0
      ? _l10n.pagePhotoCount(c.photos)
      : _l10n.pageCityStats(c.photos, c.days);

  String postmarkDate(DateTime date) {
    final month = DateFormat.MMM(languageCode).format(date).replaceAll('.', '');
    final day = date.day.toString().padLeft(2, '0');
    final year = (date.year % 100).toString().padLeft(2, '0');
    return AppTextCase.upper('$day $month $year', locale);
  }
}

/// Yuvaya yerleşmiş fotoğraf ve dosya bilgisi.
@immutable
class ResolvedPhoto {
  const ResolvedPhoto(this.fill, this.asset);

  final PhotoFill fill;
  final PhotoAsset asset;
}

/// İçindekiler satırı.
@immutable
class ContentsEntry {
  const ContentsEntry({
    required this.pageNumber,
    required this.title,
    this.subtitle,
  });

  final int pageNumber;
  final String title;
  final String? subtitle;

  @override
  bool operator ==(Object other) =>
      other is ContentsEntry &&
      other.pageNumber == pageNumber &&
      other.title == title &&
      other.subtitle == subtitle;

  @override
  int get hashCode => Object.hash(pageNumber, title, subtitle);
}

/// Damganın iki satırı. İkisi de boşsa yalnızca halkalar çizilir.
@immutable
class PostmarkText {
  const PostmarkText({this.city, this.date});

  final String? city;
  final String? date;
}

/// Bir sayfanın çizilmeye hazır içeriği: hangi anahtarda hangi metin, hangi yuvada hangi
/// fotoğraf. Sayfa motoru yalnızca bunu ve şablonu görür.
@immutable
class PageContent {
  const PageContent({
    required this.languageCode,
    this.texts = const {},
    this.placeholders = const {},
    this.photos = const {},
    this.stampStyles = const {},
    this.boothStyles = const {},
    this.postmarks = const {},
    this.toggles = const {},
    this.contents = const [],
    this.contentsPlaceholders = const {},
    this.textColors = const {},
  });

  /// Metin önceliği: kullanıcının yazdığı (boş da olsa) → otomatik değer → şablon
  /// varsayılanı. [firstStampNumber] bu sayfadaki ilk pulun dergideki sırası.
  factory PageContent.resolve({
    required Issue issue,
    required IssuePage page,
    required Template template,
    required PageStrings strings,
    int firstStampNumber = 1,
    int? pageNumber,
    Template? Function(String templateId)? templateOf,
  }) {
    final lang = strings.languageCode;
    final texts = <String, String>{};
    final placeholders = <String, String>{};
    final photos = <String, ResolvedPhoto>{};
    final postmarks = <String, PostmarkText>{};
    final stampStyles = <String, StampStyle>{};
    final boothStyles = <String, BoothStyle>{};
    var boothNumber = 1;
    final contentsPlaceholders = <String, String>{};
    // Şablonun varsayılanları, üstüne kullanıcının seçimi (yalnızca şablonun anahtarları).
    final toggles = {
      for (final e in template.toggles.entries)
        e.key: page.toggles[e.key] ?? e.value,
    };

    for (final e in template.elements) {
      for (final key in e is BoothElement ? e.frameKeys : [e.id]) {
        final fill = page.photos[key];
        final asset = fill == null ? null : issue.photos[fill.photoId];
        if (fill != null && asset != null) {
          photos[key] = ResolvedPhoto(fill, asset);
        }
      }
    }

    // Sayfadaki ilk dolu fotoğraf: alt yazının tarih/şehir kaynağı.
    final firstPhoto = [
      for (final e in template.elements)
        if (e is PhotoSlotElement && photos[e.id] != null) photos[e.id]!.asset,
    ].firstOrNull;

    late final stats = AlbumStats(issue);

    String resolve(String key, String? auto, String? fallback) =>
        page.texts[key] ?? auto ?? fallback ?? '';

    var stampNumber = firstStampNumber;
    for (final e in template.elements) {
      switch (e) {
        case TextFieldElement():
          final source = switch (e.photo) {
            final slot? => photos[slot]?.asset,
            null => firstPhoto,
          };
          final auto = switch (e.autoFill) {
            null => null,
            AutoFill.issueTitle => issue.title,
            AutoFill.issueLine => strings.issueLine(
              issue.number,
              issue.createdAt.toLocal(),
            ),
            AutoFill.issueNumber => issue.number.toString().padLeft(2, '0'),
            AutoFill.coverSummary => _coverSummary(issue, strings),
            AutoFill.photoDate => switch (source?.takenAt) {
              final d? => strings.photoDate(d),
              null => null,
            },
            AutoFill.photoCity => source?.city,
            AutoFill.appCredit => strings.appCredit,
            AutoFill.dateRange => _dateRange(issue, strings),
            AutoFill.photoCount =>
              issue.photos.isEmpty ? null : issue.photos.length.toString(),
            AutoFill.cityCount => switch (_cityCount(issue)) {
              0 => null,
              final n => n.toString(),
            },
            AutoFill.pageNumber => pageNumber?.toString().padLeft(2, '0'),
            AutoFill.season => strings.season(_seasonDate(issue)),
            AutoFill.photoCountLine =>
              issue.photos.isEmpty
                  ? null
                  : strings.photoCountLine(issue.photos.length),
            AutoFill.cityCountLine => switch (_cityCount(issue)) {
              0 => null,
              final n => strings.cityCountLine(n),
            },
            AutoFill.photoLabel => switch (source) {
              final p? => strings.photoLabel(
                _photoNumber(issue, p.id),
                city: p.city,
                time: p.takenAt,
              ),
              null => null,
            },
            AutoFill.distanceKm => switch (stats.distanceKm) {
              final km? => strings.integer(km),
              null => null,
            },
            AutoFill.earliestTime => switch (stats.earliestTime) {
              final t? => strings.time(t),
              null => null,
            },
            AutoFill.latestTime => switch (stats.latestTime) {
              final t? => strings.time(t),
              null => null,
            },
            AutoFill.dayCount => stats.dayCount?.toString(),
            AutoFill.photoDay => source?.takenAt?.day.toString(),
            AutoFill.photoMonth => switch (source?.takenAt) {
              final d? => strings.month(d),
              null => null,
            },
            AutoFill.tripDay => switch (source?.takenAt) {
              final d? => switch (stats.tripDayOf(d)) {
                final n? => strings.tripDay(n),
                null => null,
              },
              null => null,
            },
            AutoFill.topMonth => switch (stats.topMonth) {
              (final m, _)? => strings.month(m),
              null => null,
            },
            AutoFill.topMonthCountLine => switch (stats.topMonth) {
              (_, final n)? => strings.photoCountLine(n),
              null => null,
            },
            AutoFill.busiestDay => switch (stats.busiestDay) {
              (final d, _)? => strings.dayMonth(d),
              null => null,
            },
            AutoFill.busiestDayCountLine => switch (stats.busiestDay) {
              (_, final n)? => strings.photoCountLine(n),
              null => null,
            },
            // Fotoğraf yoksa albümün oluşturulduğu yıl.
            AutoFill.albumYear => _year(issue, stats).toString(),
            AutoFill.nextYear => (_year(issue, stats) + 1).toString(),
            AutoFill.photoDayMonth => switch (source?.takenAt) {
              final d? => strings.dayMonth(d),
              null => null,
            },
            AutoFill.topCity => stats.cityAt(e.rank ?? 0)?.city,
            AutoFill.topCityLine => switch (stats.cityAt(e.rank ?? 0)) {
              final c? => strings.cityStats(c),
              null => null,
            },
          };
          final text = resolve(e.id, auto, e.defaultText?.resolve(lang));
          texts[e.id] = text;
          if (text.isEmpty && e.placeholder != null) {
            placeholders[e.id] = e.placeholder!.resolve(lang);
          }
        case StampElement():
          stampStyles[e.id] =
              StampStyle.values
                  .where((v) => v.name == page.stampStyles[e.id])
                  .firstOrNull ??
              e.style;
          texts[StampElement.parAvionKey] = strings.stampParAvion;
          texts[StampElement.fromLabelKey] = strings.stampFrom;
          texts[StampElement.toLabelKey] = strings.stampTo;
          texts[e.captionKey] = resolve(e.captionKey, null, null);
          texts[e.fromKey] = resolve(e.fromKey, null, null);
          // Minimal, biniş kartı ve gece pullarının otomatik bilgileri (karar 32).
          final taken = photos[e.id]?.asset.takenAt;
          texts[e.dayKey] = taken == null ? '' : taken.day.toString();
          texts[e.monthKey] = taken == null ? '' : strings.month(taken);
          texts[e.yearKey] = taken == null ? '' : taken.year.toString();
          texts[e.cityKey] = resolve(e.cityKey, photos[e.id]?.asset.city, null);
          texts[e.numberKey] = resolve(
            e.numberKey,
            strings.stampNumber(stampNumber++),
            null,
          );
          // Fotoğrafsız pula damga basılmaz.
          final asset = photos[e.id]?.asset;
          if (asset != null && (page.toggles[e.postmarkKey] ?? e.postmark)) {
            postmarks[e.id] = PostmarkText(
              city: asset.city,
              date: switch (asset.takenAt) {
                final d? => strings.postmarkDate(d),
                null => null,
              },
            );
          }
        case BoothElement():
          boothStyles[e.id] = e.styleIn(page.boothStyles);
          texts[e.ticketKey] = strings.boothTicket(e.frames);
          texts[BoothElement.mastheadKey] = strings.boothMasthead;
          texts[StampElement.parAvionKey] = strings.stampParAvion;
          texts[e.captionKey] = resolve(e.captionKey, null, null);
          // Tarih ve yer şeridin ilk dolu karesinden (karar 34).
          final first = [
            for (final k in e.frameKeys)
              if (photos[k] != null) photos[k]!.asset,
          ].firstOrNull;
          final taken = first?.takenAt;
          texts[e.dayKey] = taken == null ? '' : taken.day.toString();
          texts[e.monthNumberKey] = taken == null ? '' : taken.month.toString();
          texts[e.monthKey] = taken == null ? '' : strings.month(taken);
          texts[e.monthShortKey] = taken == null
              ? ''
              : strings.monthShort(taken);
          texts[e.yearKey] = taken == null ? '' : taken.year.toString();
          texts[e.cityKey] = resolve(e.cityKey, first?.city, null);
          texts[e.numberKey] = strings.stampNumber(boothNumber++);
        case PostmarkElement():
          postmarks[e.id] = _issuePostmark(issue, strings);
        case ContentsElement():
          if (e.placeholder case final p?) {
            contentsPlaceholders[e.id] = p.resolve(lang);
          }
        case PhotoSlotElement() ||
            RuleElement() ||
            StripesElement() ||
            BoxElement() ||
            GradientElement() ||
            LinesElement():
          break;
      }
    }

    final hasContents = template.elements.any((e) => e is ContentsElement);
    return PageContent(
      languageCode: lang,
      texts: texts,
      placeholders: placeholders,
      photos: photos,
      postmarks: postmarks,
      stampStyles: stampStyles,
      boothStyles: boothStyles,
      toggles: toggles,
      contents: hasContents && templateOf != null
          ? contentsOf(issue, templateOf)
          : const [],
      contentsPlaceholders: contentsPlaceholders,
      textColors: {
        for (final e in template.elements)
          if (e is TextFieldElement)
            if (page.textColors[e.id] case final c?
                when AppPalette.textChoices.contains(c))
              e.id: c,
      },
    );
  }

  final String languageCode;

  /// Basılacak metin, anahtara göre (boş olabilir).
  final Map<String, String> texts;

  /// Metni boş alanların editör ipucu (basılmaz).
  final Map<String, String> placeholders;

  /// Yuva kimliği → fotoğraf. Boş yuva yoktur.
  final Map<String, ResolvedPhoto> photos;

  /// Pul ya da damga öğesi kimliği → damga metni. Kapalı damga yoktur.
  final Map<String, PostmarkText> postmarks;

  /// Pul kimliği → çizilecek tip (kullanıcının seçimi ya da şablonun varsayılanı).
  final Map<String, StampStyle> stampStyles;

  /// Şerit kimliği → çizilecek photobooth stili.
  final Map<String, BoothStyle> boothStyles;

  /// Sayfa anahtarlarının geçerli değerleri (koşullu öğeler için).
  final Map<String, bool> toggles;

  /// İçindekiler satırları (yalnızca şablonda içindekiler varsa dolu).
  final List<ContentsEntry> contents;

  /// İçindekiler öğesi kimliği → boşken editör ipucu (basılmaz).
  final Map<String, String> contentsPlaceholders;

  /// Metin alanı kimliği → kullanıcının seçtiği renk (stilin renginin yerine).
  final Map<String, String> textColors;

  static int _cityCount(Issue issue) => {
    for (final p in issue.photos.values)
      if (p.city != null) p.city!,
  }.length;

  /// Fotoğrafın albümdeki sırası (1'den), sayfalara ilk girdiği yere göre.
  static int _photoNumber(Issue issue, String photoId) {
    final seen = <String>{};
    for (final page in issue.pages) {
      for (final fill in page.photos.values) {
        if (!issue.photos.containsKey(fill.photoId)) continue;
        if (seen.add(fill.photoId) && fill.photoId == photoId) {
          return seen.length;
        }
      }
    }
    return seen.length + 1;
  }

  /// Fotoğraf tarihlerinin ortancası; tarih yoksa albümün oluşturulma tarihi.
  static DateTime _seasonDate(Issue issue) {
    final dates = [
      for (final p in issue.photos.values)
        if (p.takenAt != null) p.takenAt!,
    ]..sort();
    return dates.isEmpty ? issue.createdAt.toLocal() : dates[dates.length ~/ 2];
  }

  static int _year(Issue issue, AlbumStats stats) =>
      stats.year ?? issue.createdAt.toLocal().year;

  static String? _dateRange(Issue issue, PageStrings strings) {
    DateTime? first;
    DateTime? last;
    for (final p in issue.photos.values) {
      final t = p.takenAt;
      if (t == null) continue;
      if (first == null || t.isBefore(first)) first = t;
      if (last == null || t.isAfter(last)) last = t;
    }
    if (first == null || last == null) return null;
    return strings.dateRange(first, last);
  }

  static String? _coverSummary(Issue issue, PageStrings strings) {
    if (issue.photos.isEmpty) return null;
    final cities = {
      for (final p in issue.photos.values)
        if (p.city != null) p.city!,
    };
    return strings.coverSummary(
      cities: cities.length,
      photos: issue.photos.length,
    );
  }

  /// Tek başına damga (arka kapak): en çok geçen şehir ve en son tarih.
  /// **Varsayım:** 7. adımda kullanıcı değiştirebilecek.
  static PostmarkText _issuePostmark(Issue issue, PageStrings strings) {
    final counts = <String, int>{};
    DateTime? latest;
    for (final p in issue.photos.values) {
      if (p.city != null) counts[p.city!] = (counts[p.city!] ?? 0) + 1;
      final t = p.takenAt;
      if (t != null && (latest == null || t.isAfter(latest))) latest = t;
    }
    String? city;
    for (final e in counts.entries) {
      if (city == null || e.value > counts[city]!) city = e.key;
    }
    return PostmarkText(
      city: city,
      date: latest == null ? null : strings.postmarkDate(latest),
    );
  }
}

/// Dergideki pul numaraları sayfalar boyunca sürer: [pageIndex]'teki ilk pulun numarası.
/// [templateOf] sayfa şablonunu verir (bilinmeyen şablon pul saymaz).
/// Albümde başlığı yazılmış sayfalar, sırayla. Başlık, şablonda `toc: title` olan
/// metin alanına kullanıcının yazdığı metindir; boşsa sayfa listelenmez. İçindekiler
/// sayfalarının kendisi listelenmez.
List<ContentsEntry> contentsOf(
  Issue issue,
  Template? Function(String templateId) templateOf,
) {
  final entries = <ContentsEntry>[];
  for (final (i, page) in issue.pages.indexed) {
    final t = templateOf(page.templateId);
    if (t == null || t.elements.any((e) => e is ContentsElement)) continue;
    String? textOf(TocRole role) {
      for (final e in t.elements) {
        if (e is TextFieldElement && e.toc == role) {
          final v = page.texts[e.id]?.trim();
          return v == null || v.isEmpty ? null : v;
        }
      }
      return null;
    }

    final title = textOf(TocRole.title);
    if (title == null) continue;
    entries.add(
      ContentsEntry(
        pageNumber: i + 1,
        title: title,
        subtitle: textOf(TocRole.subtitle),
      ),
    );
  }
  return entries;
}

int firstStampNumber(
  Issue issue,
  int pageIndex,
  Template? Function(String templateId) templateOf,
) {
  var count = 0;
  for (final page in issue.pages.take(pageIndex)) {
    final t = templateOf(page.templateId);
    if (t != null) count += t.elements.whereType<StampElement>().length;
    // Sayfaya eklenen pullar şablondakilerin ardından numaralanır (karar 38).
    count += page.stickers.where((s) => s.kind == StickerKind.stamp).length;
  }
  return count + 1;
}
