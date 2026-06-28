import 'money.dart';

/// Communication style chosen by the user (spec 4.10). Every user-facing
/// dynamic message must flow through [AppStrings] — no hardcoding in widgets
/// (spec 6.3 / 6.4).
enum CommunicationStyle {
  serious, // 🎩 Seriös
  funny, // 😄 Humorvoll
  sarcastic, // 😏 Sarkastisch
  loving; // 🥰 Lieb

  String get label => switch (this) {
        CommunicationStyle.serious => 'Seriös',
        CommunicationStyle.funny => 'Humorvoll',
        CommunicationStyle.sarcastic => 'Sarkastisch',
        CommunicationStyle.loving => 'Lieb',
      };

  String get emoji => switch (this) {
        CommunicationStyle.serious => '🎩',
        CommunicationStyle.funny => '😄',
        CommunicationStyle.sarcastic => '😏',
        CommunicationStyle.loving => '🥰',
      };

  static CommunicationStyle fromName(String? name) =>
      CommunicationStyle.values.firstWhere(
        (s) => s.name == name,
        orElse: () => CommunicationStyle.serious,
      );
}

enum DayPart { morning, afternoon, evening, night }

DayPart dayPartFor(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 11) return DayPart.morning;
  if (h >= 11 && h < 17) return DayPart.afternoon;
  if (h >= 17 && h < 22) return DayPart.evening;
  return DayPart.night;
}

/// Central string provider. Construct with the stored style enum and call
/// methods to get the right copy. No backend, no API (spec 6.4).
class AppStrings {
  final CommunicationStyle style;
  const AppStrings(this.style);

  String _name(String? name) =>
      (name == null || name.trim().isEmpty) ? '' : ', ${name.trim()}';

  /// Time-of-day greeting, varied by style and daypart (spec 4.2).
  String greeting(String? name, DateTime now) {
    final part = dayPartFor(now);
    final base = switch (part) {
      DayPart.morning => 'Guten Morgen',
      DayPart.afternoon => 'Hallo',
      DayPart.evening => 'Guten Abend',
      DayPart.night => 'Noch wach',
    };
    final icon = switch (part) {
      DayPart.morning => '☀️',
      DayPart.afternoon => '👋',
      DayPart.evening => '🌆',
      DayPart.night => '🌙',
    };
    final n = _name(name);
    return switch (style) {
      CommunicationStyle.serious => '$base$n $icon',
      CommunicationStyle.funny => '$base$n $icon Bereit, ein paar Zahlen zu zähmen?',
      CommunicationStyle.sarcastic => '$base$n $icon Mal sehen, was du heute verprasst hast.',
      CommunicationStyle.loving => '$base$n $icon Schön, dass du da bist 💛',
    };
  }

  /// Budget exceeded message (spec 4.10 reference example).
  String budgetExceeded(String category, int overspendCents) {
    final amount = Money.format(overspendCents);
    return switch (style) {
      CommunicationStyle.serious =>
        'Ihr $category-Budget wurde um $amount überschritten.',
      CommunicationStyle.funny =>
        'Ups! Das $category-Budget hat die Grätsche gemacht. +$amount',
      CommunicationStyle.sarcastic =>
        'Glückwunsch. $category-Budget gesprengt. +$amount. Klassiker.',
      CommunicationStyle.loving =>
        'Hey, passiert den Besten! $category leicht überzogen (+$amount) — nächsten Monat klappt\'s 💪',
    };
  }

  /// Budget at 80% warning (spec 4.5).
  String budgetWarning(String category, int percent) {
    return switch (style) {
      CommunicationStyle.serious =>
        'Hinweis: $category-Budget zu $percent % ausgeschöpft.',
      CommunicationStyle.funny =>
        '$category brennt schon bei $percent %. Fuß vom Gas? 🔥',
      CommunicationStyle.sarcastic =>
        '$category bei $percent %. Aber sicher noch alles im Griff, ne?',
      CommunicationStyle.loving =>
        'Kleiner Reminder: $category ist bei $percent %. Du schaffst das 🌱',
    };
  }

  /// Concrete saving suggestion (spec 4.7).
  String savingTip(String category, int realPercent, int targetPercent, int saveCents) {
    final amount = Money.format(saveCents);
    return switch (style) {
      CommunicationStyle.serious =>
        'Bei $category liegen Sie bei $realPercent % statt $targetPercent %. Einsparpotenzial: $amount/Monat.',
      CommunicationStyle.funny =>
        '$category frisst $realPercent % (Richtwert $targetPercent %). Da sind $amount/Monat drin! 💸',
      CommunicationStyle.sarcastic =>
        '$category: $realPercent % statt $targetPercent %. $amount/Monat. Aber ist ja nur Geld.',
      CommunicationStyle.loving =>
        'Bei $category ($realPercent % statt $targetPercent %) könntest du $amount/Monat sparen. Kleiner Schritt, große Wirkung 💛',
    };
  }

  /// Subscription overview comment (spec 4.6).
  String subscriptionComment(int count, int yearlyCents) {
    final amount = Money.format(yearlyCents);
    return switch (style) {
      CommunicationStyle.serious =>
        'Sie haben $count Abos. Jahreskosten gesamt: $amount.',
      CommunicationStyle.funny =>
        '$count Abos für $amount/Jahr. Kennst du die alle noch? 😅',
      CommunicationStyle.sarcastic =>
        'Du hast $count Abos. $amount/Jahr. Hast du die alle im Griff? Sicher.',
      CommunicationStyle.loving =>
        '$count Abos, $amount/Jahr. Vielleicht mal gemeinsam durchschauen? 🤍',
    };
  }

  /// Auto month summary (spec 4.11).
  String monthSummary({required bool underBudget, required int diffCents}) {
    final amount = Money.format(diffCents.abs());
    if (underBudget) {
      return switch (style) {
        CommunicationStyle.serious => 'Monat abgeschlossen: $amount unter Budget.',
        CommunicationStyle.funny => 'Monat gerockt! $amount übrig. Gönn dir was 🎉',
        CommunicationStyle.sarcastic => '$amount übrig. Wer bist du und was hast du mit deinem Konto gemacht?',
        CommunicationStyle.loving => 'Stark! $amount gespart diesen Monat. Ich bin stolz auf dich 💛',
      };
    }
    return switch (style) {
      CommunicationStyle.serious => 'Monat abgeschlossen: $amount über Budget.',
      CommunicationStyle.funny => 'Tja. $amount drüber. Nächster Monat, neues Glück! 🙈',
      CommunicationStyle.sarcastic => '$amount über Budget. Aber Hauptsache Spaß gehabt.',
      CommunicationStyle.loving => '$amount über Budget — kein Drama, wir kriegen das zusammen hin 🌱',
    };
  }

  /// Empty-state CTA for the dashboard ring (spec 2.4).
  String get emptyDashboard => switch (style) {
        CommunicationStyle.serious => 'Noch keine Ausgaben erfasst.',
        CommunicationStyle.funny => 'Noch nix los hier. Erste Ausgabe rein! 🚀',
        CommunicationStyle.sarcastic => 'Leer. Vorbildlich. Oder hast du nur nichts eingetragen?',
        CommunicationStyle.loving => 'Noch ganz leer — trag deine erste Ausgabe ein 🌟',
      };
}
