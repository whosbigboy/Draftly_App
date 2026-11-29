import 'dart:convert';

import 'package:draftly_app/l10n/app_localizations.dart';
import 'package:draftly_app/models/match.dart';
import 'package:draftly_app/models/player.dart';
import 'package:draftly_app/models/saved_schedule.dart';
import 'package:draftly_app/models/schedule_settings.dart';
import 'package:draftly_app/models/team.dart';
import 'package:draftly_app/models/team_color.dart';
import 'package:draftly_app/screens/saved_schedules/saved_schedules_screen.dart';
import 'package:draftly_app/screens/schedule_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('empty saved schedules screen shows its empty state', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const SavedSchedulesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Пока нет сохранённых расписаний'), findsOneWidget);
  });

  testWidgets('Submit saves once and changes to the saved state', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_newSchedule()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Подтвердить'));
    await tester.pumpAndSettle();
    expect(find.text('Название расписания'), findsWidgets);

    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(find.text('Расписание сохранено'), findsOneWidget);
    expect(find.text('Сохранено'), findsOneWidget);
    final stored = await _storedSchedules();
    expect(stored, hasLength(1));

    await tester.tap(find.text('Сохранено'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(await _storedSchedules(), hasLength(1));
  });

  testWidgets('score changes are persisted after the debounce', (tester) async {
    await tester.pumpWidget(_app(_newSchedule()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Подтвердить'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('score_1_a')), '3');
    await tester.enterText(find.byKey(const ValueKey('score_1_b')), '1');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    final stored = await _storedSchedules();
    final savedMatch = (stored.single['matches'] as List).single as Map;
    final match = savedMatch['match'] as Map;
    expect(match['scoreA'], 3);
    expect(match['scoreB'], 1);
  });

  testWidgets('opening a saved schedule restores its roster and score', (
    tester,
  ) async {
    final created = DateTime.utc(2026, 11, 28, 18, 30);
    final saved = SavedSchedule(
      id: 'existing',
      name: 'Final',
      createdAt: created,
      updatedAt: created,
      settings: const ScheduleSettings(rounds: 1, fieldCount: 1),
      teams: const [
        Team(
          id: 1,
          number: 1,
          name: 'Blue',
          color: TeamColor.blue,
          players: [Player(name: 'A Player', tier: 3)],
        ),
        Team(
          id: 2,
          number: 2,
          name: 'Red',
          color: TeamColor.red,
          players: [Player(name: 'B Player', tier: 2)],
        ),
      ],
      matches: const [
        SavedMatch(
          slotNumber: 1,
          fieldNumber: 1,
          match: Match(id: 1, teamA: 1, teamB: 2, scoreA: 2, scoreB: 0),
        ),
      ],
    );
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      'draftly_saved_schedules',
      jsonEncode({
        'schemaVersion': 1,
        'schedules': [saved.toJson()],
      }),
    );
    await tester.pumpWidget(_app(const SavedSchedulesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Final'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Составы'));
    await tester.pumpAndSettle();

    expect(find.text('A Player'), findsOneWidget);
    expect(find.text('Тир 3'), findsOneWidget);
    await tester.tap(find.text('Игры'));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('Сохранено'), findsOneWidget);
  });

  testWidgets('saved schedules can be renamed and deleted with confirmation', (
    tester,
  ) async {
    await _seedSavedSchedule();
    await tester.pumpWidget(_app(const SavedSchedulesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Переименовать'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Renamed');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Renamed'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();
    expect(find.text('Удалить расписание?'), findsOneWidget);
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();
    expect(find.text('Пока нет сохранённых расписаний'), findsOneWidget);
    expect(await _storedSchedules(), isEmpty);
  });

  testWidgets(
    'choosing save from the exit prompt saves and leaves the screen',
    (tester) async {
      await tester.pumpWidget(_withScheduleLauncher());
      await tester.tap(find.text('Open schedule'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(find.text('Название расписания'), findsWidgets);
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(find.text('Open schedule'), findsOneWidget);
      expect(await _storedSchedules(), hasLength(1));
    },
  );

  testWidgets('leaving an unsaved schedule asks whether to save it', (
    tester,
  ) async {
    await tester.pumpWidget(_withScheduleLauncher());
    await tester.tap(find.text('Open schedule'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Сохранить расписание?'), findsOneWidget);
    expect(find.text('Не сохранять'), findsOneWidget);
    expect(find.text('Отмена'), findsOneWidget);
  });
}

Widget _withScheduleLauncher() {
  return _app(
    Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => _newSchedule())),
            child: const Text('Open schedule'),
          ),
        ),
      ),
    ),
  );
}

Widget _app(Widget home) {
  return ProviderScope(
    child: MaterialApp(
      locale: const Locale('ru'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );
}

Future<void> _seedSavedSchedule() async {
  final created = DateTime.utc(2026, 11, 28, 18, 30);
  final saved = SavedSchedule(
    id: 'existing',
    name: 'Final',
    createdAt: created,
    updatedAt: created,
    settings: const ScheduleSettings(rounds: 1, fieldCount: 1),
    teams: const [],
    matches: const [],
  );
  final preferences = await SharedPreferences.getInstance();
  await preferences.setString(
    'draftly_saved_schedules',
    jsonEncode({
      'schemaVersion': 1,
      'schedules': [saved.toJson()],
    }),
  );
}

ScheduleScreen _newSchedule() {
  return const ScheduleScreen(
    teams: [
      Team(
        id: 1,
        number: 1,
        name: 'Blue',
        color: TeamColor.blue,
        players: [Player(name: 'A Player', tier: 3)],
      ),
      Team(
        id: 2,
        number: 2,
        name: 'Red',
        color: TeamColor.red,
        players: [Player(name: 'B Player', tier: 2)],
      ),
    ],
    initialSettings: ScheduleSettings(),
  );
}

Future<List<dynamic>> _storedSchedules() async {
  final preferences = await SharedPreferences.getInstance();
  final raw = preferences.getString('draftly_saved_schedules');
  if (raw == null) return [];
  final json = jsonDecode(raw) as Map<String, dynamic>;
  return json['schedules'] as List<dynamic>;
}
