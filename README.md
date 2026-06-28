# Sparky ⚡ — Dein persönliches Haushaltsbuch

Lokal · Offline · Kein Abo · Teil der **ArcadiaApps**-Familie (getcarby.app)

Flutter-App für **Windows** und **Android**. 100 % lokal (SQLite/Drift), kein
Firebase, kein Tracking, kein HTTP zur Laufzeit. Beträge werden ausschließlich
als `int` (Cents) gespeichert.

## Tech Stack

| Bereich            | Wahl                                  |
|--------------------|---------------------------------------|
| UI / Framework     | Flutter 3.44, Dart 3.12               |
| Lokale DB          | Drift (SQLite, typsicher)             |
| State Management   | Riverpod                              |
| Navigation         | go_router                             |
| Charts             | fl_chart (animierte Ringdiagramme)    |
| Font               | DM Sans (google_fonts)                |
| Export             | pdf, csv, share_plus                  |
| Theme              | Dark Mode (Pflicht), Orange #FF6B35   |

## Projektstruktur

```
lib/
  core/        constants.dart · theme.dart · app_strings.dart · money.dart
  data/        database.dart (+ .g.dart) · templates.dart · recurring.dart
  state/       app_settings.dart · providers.dart
  shared/      ring_chart.dart
  features/
    onboarding/    6-Schritt-Flow
    dashboard/     Greeting · Ring · Tiles · Warnungen · letzte Txn
    transactions/  Liste · Suche/Filter · Swipe-to-Delete · Add-Sheet
    categories/    Verwaltung · Templates · Budgets
    subscriptions/ Abo-Tracker (auto-Buchung)
    savings/       Spar-Coach (regelbasiert) · Sparziele
    statistics/    Ring + 6-Monats-Balken
    export/        CSV + PDF
    settings/      Stil · Sprache · Währung · Export · Reset
    shell/         Bottom-Nav (5 Tabs)
```

## Implementierungsstand (gegen Spec)

**Fertig:** Projekt-Setup · Theme/Design-System · Drift-DB (alle 7 Tabellen) ·
State-Management · Onboarding (6 Schritte, Templates, Stil-Wahl) · Dashboard
(animierter Ring, Greeting, Budget-Warnungen) · Transaktionen (CRUD, Suche,
Filter, Swipe+Undo, wiederkehrend) · Kategorien + Templates + Budgets ·
Abo-Tracker (automatische Buchung beim Start) · Spar-Coach (Richtwert-Engine,
Sparziele, Notfall-Fonds) · Statistiken (Ring + Balken) · Export (CSV + PDF) ·
Einstellungen · 4 Kommunikationsstile (zentrale `AppStrings`) · App-Icons.

**Offen / v1.1:** ARB-Volllokalisierung EN (Architektur steht, DE ausformuliert) ·
PIN-/Biometrie-Sperrbildschirm (Setting gespeichert) · Backup/Restore als
verschlüsseltes JSON · Gamification (Streaks/Badges) · lokale Push-Benachrichtigungen ·
Light Mode · Kassenbon-Scanner.

## Bauen

```bash
flutter pub get
dart run build_runner build      # Drift-Code generieren

flutter run -d windows           # Windows
flutter run -d <android-device>  # Android

flutter build windows            # Release-Binary
flutter build apk --release      # Android APK
```

Icons neu generieren: `dart run flutter_launcher_icons`

## Absolute Regeln (Spec 6.3)

Kein Firebase/Analytics/Sentry · kein HTTP zur Laufzeit · alle Finanzdaten in
SQLite · Dark Mode immer aktiv · DM Sans als einziger Font · Ring animiert
(600 ms) · Kommunikationsstil zentral in `AppStrings` · Beträge als Cents (`int`).

— ArcadiaApps · ArcadiaApps@proton.me
