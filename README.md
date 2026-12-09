# Draftly

Draftly helps organize football games: create balanced teams, generate a match
schedule, record goals and assists, and review team and player statistics.
Schedules and results can be saved locally and reopened later.

## Features

- Split players randomly or balance teams using a tier list.
- Customize team names and colors.
- Generate schedules with configurable rounds and fields.
- View games, rosters, standings, scorers, and assisters.
- Record match scores, goals, and assists.
- Save, reopen, rename, and delete schedules.
- Russian and English localization with light and dark themes.

## Project structure

- `lib/models/` — application data models.
- `lib/services/` — team splitting, schedule generation, parsing, and statistics.
- `lib/state/` — Riverpod state and providers.
- `lib/screens/` and `lib/widgets/` — application screens and reusable UI.
- `lib/l10n/` — localization ARB source files.
- `test/` — unit and widget tests.

## Requirements

- Flutter 3.35.7
- Dart 3.9.2
- Android or iOS development environment

## Run

```shell
flutter pub get
flutter run
```

## Check

```shell
flutter analyze
flutter test
```

Localization sources are `lib/l10n/app_en.arb` and `lib/l10n/app_ru.arb`.
Regenerate localization after editing them with:

```shell
flutter gen-l10n
```
