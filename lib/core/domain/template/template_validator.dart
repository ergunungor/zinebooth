import '../../design_system/tokens/app_fonts.dart';
import '../../design_system/tokens/app_palette.dart';
import '../canvas_format.dart';
import 'page_style.dart';
import 'template.dart';

/// Şablonların baskı ve tutarlılık kuralları (TEMPLATES_AND_PRINT.md §2, §6).
///
/// Testlerde tüm şablonlara uygulanır; ileride şablon paketleri yüklenirken de
/// kullanılabilir. Sorun yoksa boş liste döner.
abstract final class TemplateValidator {
  static List<String> validateStyles(PageStyleSheet sheet) => [
    for (final e in sheet.styles.entries) ...[
      if (!AppFonts.byName.containsKey(e.value.font))
        'stil ${e.key}: bilinmeyen font "${e.value.font}"',
      if (!AppPalette.byName.containsKey(e.value.color))
        'stil ${e.key}: bilinmeyen renk "${e.value.color}"',
      if (AppFonts.byName[e.value.font] case final family?)
        if (!AppFonts.faces[family]!.contains((e.value.weight, e.value.italic)))
          'stil ${e.key}: ${e.value.font} için ${e.value.weight}'
              '${e.value.italic ? ' italik' : ''} dosyası yok',
    ],
  ];

  static List<String> validate(Template t, PageStyleSheet sheet) {
    final issues = <String>[];
    void add(String message) => issues.add('${t.id}: $message');

    // Tür ve biçim uyumu.
    final isSocial = t.kind == TemplateKind.social;
    final isPng = t.format.output == CanvasOutput.png;
    if (isSocial != isPng) {
      add('${t.kind.name} şablonu ${t.format.name} biçiminde olamaz');
    }

    if (!AppPalette.byName.containsKey(t.background)) {
      add('bilinmeyen zemin rengi "${t.background}"');
    }

    // Kimlikler (pulların alt anahtarları dahil) benzersiz.
    final seen = <String>{};
    for (final key in t.contentKeys) {
      if (!seen.add(key)) add('kimlik tekrar ediyor: $key');
    }

    // İçindekiler rolleri: şablonda her rolden en çok bir; alt satır başlıksız olmaz.
    final roles = [
      for (final e in t.elements)
        if (e is TextFieldElement && e.toc != null) e.toc!,
    ];
    for (final role in TocRole.values) {
      if (roles.where((r) => r == role).length > 1) {
        add('içindekiler rolü "${role.name}" birden çok alanda');
      }
    }
    if (roles.contains(TocRole.subtitle) && !roles.contains(TocRole.title)) {
      add('içindekiler alt satırı var ama başlığı yok');
    }

    // Albümden alınan içerik yalnızca sosyal şablonlarda (karar 41).
    if (!isSocial) {
      for (final e in t.elements) {
        final source = switch (e) {
          PhotoSlotElement() => e.source,
          TextFieldElement() => e.source,
          _ => null,
        };
        if (source != null) {
          add('${e.id}: source yalnızca sosyal şablonda olur');
        }
      }
    }

    final safe = t.format.safeArea;
    for (final e in t.elements) {
      final where = '${e.id} (${e.runtimeType})';

      // Boyut: çizgi tek boyutlu, diğerleri iki boyutlu.
      final b = e.box;
      if (e is RuleElement) {
        if ((b.w == 0) == (b.h == 0)) {
          add(
            '$where: çizginin genişliği ya da yüksekliği (yalnızca biri) 0 olmalı',
          );
        }
      } else if (b.w <= 0 || b.h <= 0) {
        add('$where: genişlik ve yükseklik pozitif olmalı');
      }

      // Güvenli alan: dönmüş hâliyle. Fotoğraf ve zemin öğeleri kenara kadar
      // uzanabilir (karar 25): güvenli alanı aştığı her kenarda taşma payının
      // sonuna kadar gitmeli; kenardan birkaç mm içeride biten şerit baskıda kusur olur.
      final r = b.rotatedBounds;
      if (e is PhotoSlotElement ||
          e is BoxElement ||
          e is StripesElement ||
          e is GradientElement) {
        final bleed = t.format.bleedArea;
        const tol = 1e-6;
        final bad = [
          if (r.left < safe.left - tol && r.left > bleed.left + tol) 'sol',
          if (r.top < safe.top - tol && r.top > bleed.top + tol) 'üst',
          if (r.right > safe.right + tol && r.right < bleed.right - tol) 'sağ',
          if (r.bottom > safe.bottom + tol && r.bottom < bleed.bottom - tol)
            'alt',
        ];
        if (!bleed.contains(r)) {
          add('$where: taşma payının dışına çıkıyor $r ⊄ $bleed');
        } else if (bad.isNotEmpty) {
          add(
            '$where: ${bad.join(', ')} kenarda güvenli alanı aşıyor ama '
            'taşma payına ulaşmıyor $r',
          );
        }
      } else if (!safe.contains(r)) {
        add('$where: güvenli alanın dışına taşıyor $r ⊄ $safe');
      }

      switch (e) {
        case TextFieldElement():
          final style = sheet[e.style];
          if (style == null) {
            add('$where: bilinmeyen stil "${e.style}"');
          } else if (b.h + 1e-6 < style.sizeUnits * style.lineHeight) {
            add(
              '$where: kutu bir satır için kısa '
              '(${b.h} < ${(style.sizeUnits * style.lineHeight).toStringAsFixed(2)})',
            );
          }
          if (e.maxLines != null && e.maxLines! < 1) {
            add('$where: maxLines en az 1 olmalı');
          }
          if (e.photo case final slot?
              when !t.elements.any(
                (o) => o is PhotoSlotElement && o.id == slot,
              )) {
            add('$where: "$slot" adlı fotoğraf yuvası yok');
          }
          final ranked = rankedAutoFills.contains(e.autoFill);
          if (ranked && (e.rank == null || e.rank! < 1)) {
            add(
              '$where: ${e.autoFill!.name} için 1 ya da daha büyük rank gerekli',
            );
          } else if (!ranked && e.rank != null) {
            add('$where: rank yalnızca sıralı otomatik metinlerde kullanılır');
          }
          if (e.columns < 1 || e.columns > 3) {
            add('$where: sütun sayısı 1 ile 3 arasında olmalı');
          } else if (e.columns > 1 &&
              (e.columnGap < 0 ||
                  (b.w - e.columnGap * (e.columns - 1)) / e.columns < 20)) {
            add('$where: sütunlar en az 20 mm genişlikte olmalı');
          }
          if (e.dropCapLines != 0 &&
              (e.dropCapLines < 2 || e.dropCapLines > 5)) {
            add('$where: büyük ilk harf 2 ile 5 satır arasında olmalı');
          }
        case StampElement():
          if (!AppPalette.byName.containsKey(e.paper)) {
            add('$where: bilinmeyen kağıt rengi "${e.paper}"');
          }
          for (final name in const [
            EngineStyles.stampCaption,
            EngineStyles.stampNumber,
            EngineStyles.postmark,
          ]) {
            if (sheet[name] == null) add('$where: "$name" stili tanımlı değil');
          }
        case BoothElement():
          if (e.frames < 1 || e.frames > BoothElement.frameCount) {
            add('$where: kare sayısı 1–${BoothElement.frameCount} olmalı');
          }
          for (final name in const [
            EngineStyles.stampCaption,
            EngineStyles.stampDisplay,
            EngineStyles.stampLabel,
            EngineStyles.handNote,
            EngineStyles.masthead,
          ]) {
            if (sheet[name] == null) add('$where: "$name" stili tanımlı değil');
          }
        case RuleElement():
          if (!AppPalette.byName.containsKey(e.color)) {
            add('$where: bilinmeyen renk "${e.color}"');
          }
          if (e.weightPt <= 0) add('$where: çizgi kalınlığı pozitif olmalı');
        case PostmarkElement():
          if (sheet[EngineStyles.postmark] == null) {
            add('$where: "${EngineStyles.postmark}" stili tanımlı değil');
          }
        case StripesElement():
          if (e.colors.isEmpty) add('$where: en az bir renk gerekli');
          for (final c in e.colors) {
            if (!AppPalette.byName.containsKey(c)) {
              add('$where: bilinmeyen renk "$c"');
            }
          }
          if (e.stripeMm <= 0) add('$where: şerit genişliği pozitif olmalı');
        case BoxElement():
          if (e.fill == null && e.stroke == null) {
            add('$where: dolgu ya da çerçeve gerekli');
          }
          for (final c in [e.fill, e.stroke]) {
            if (c != null && !AppPalette.byName.containsKey(c)) {
              add('$where: bilinmeyen renk "$c"');
            }
          }
          if (e.strokePt <= 0) add('$where: çerçeve kalınlığı pozitif olmalı');
          final notch = e.notchAt;
          if (notch != null &&
              (notch - e.notchRadius <= 0 ||
                  notch + e.notchRadius >= b.w ||
                  e.notchRadius * 2 >= b.h)) {
            add('$where: çentik kutunun içinde kalmalı');
          }
        case GradientElement():
          if (e.stops.length < 2) add('$where: en az iki durak gerekli');
          final custom = e.centerX != null || e.radius != null;
          if (custom && e.shape != GradientShape.radial) {
            add('$where: merkez ve yarıçap yalnızca dairesel geçişte');
          }
          if (e.radius case final r? when r <= 0) {
            add('$where: yarıçap sıfırdan büyük olmalı');
          }
          var last = -1.0;
          for (final stop in e.stops) {
            if (!AppPalette.byName.containsKey(stop.color)) {
              add('$where: bilinmeyen renk "${stop.color}"');
            }
            if (stop.opacity < 0 || stop.opacity > 1) {
              add('$where: saydamlık 0 ile 1 arasında olmalı');
            }
            if (stop.at < 0 || stop.at > 1 || stop.at < last) {
              add('$where: duraklar 0–1 arasında ve artan sırada olmalı');
            }
            last = stop.at;
          }
        case LinesElement():
          if (!AppPalette.byName.containsKey(e.color)) {
            add('$where: bilinmeyen renk "${e.color}"');
          }
          if (e.spacingMm <= 0 || e.spacingMm > b.h) {
            add('$where: satır aralığı 0 ile kutu yüksekliği arasında olmalı');
          }
        case ContentsElement():
          final names = [e.numberStyle, e.titleStyle, ?e.subtitleStyle];
          for (final name in names) {
            if (sheet[name] == null) add('$where: bilinmeyen stil "$name"');
          }
          final title = sheet[e.titleStyle];
          final sub = e.subtitleStyle == null ? null : sheet[e.subtitleStyle!];
          if (title != null) {
            final need =
                title.sizeUnits * title.lineHeight +
                (sub == null ? 0 : sub.sizeUnits * sub.lineHeight);
            if (e.rowHeight + 1e-6 < need) {
              add('$where: satır yüksekliği başlık ve alt satıra yetmiyor');
            }
          }
          if (e.maxRows < 1) add('$where: kutu en az bir satır almalı');
          if (e.numberWidth <= 0 || e.numberWidth >= b.w) {
            add('$where: numara sütunu kutunun içinde kalmalı');
          }
          if (e.ruleColor case final c?
              when !AppPalette.byName.containsKey(c)) {
            add('$where: bilinmeyen renk "$c"');
          }
        case PhotoSlotElement():
          break;
      }

      // Koşullu öğe, şablonda tanımlı bir anahtara bağlı olmalı.
      final when = e.when;
      if (when?.toggle case final toggle? when !t.toggles.containsKey(toggle)) {
        add('$where: "$toggle" anahtarı şablonun toggles alanında yok');
      }
      if (when?.filled case final filled?
          when !t.elements.any(
            (o) => o is TextFieldElement && o.id == filled,
          )) {
        add('$where: "$filled" adlı metin alanı yok');
      }
    }
    return issues;
  }
}
