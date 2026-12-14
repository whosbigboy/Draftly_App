import 'dart:convert';

import 'package:draftly_app/l10n/app_localizations.dart';
import 'package:draftly_app/models/match.dart';
import 'package:draftly_app/models/player.dart';
import 'package:draftly_app/models/saved_schedule.dart';
import 'package:draftly_app/models/schedule_settings.dart';
import 'package:draftly_app/models/team.dart';
import 'package:draftly_app/models/team_color.dart';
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

  testWidgets('team can be renamed from roster and standings tabs', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_schedule()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Составы'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rename_schedule_team_1')));
    await tester.pumpAndSettle();
    await _renameCurrentTeam(tester, 'Changed from roster');
    expect(find.text('Changed from roster'), findsOneWidget);

    await tester.tap(find.text('Таблица'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rename_standings_team_1')));
    await tester.pumpAndSettle();
    await _renameCurrentTeam(tester, 'Changed from table');
    expect(find.text('Changed from table'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renaming a team in an opened saved schedule is auto-saved', (
    tester,
  ) async {
    final savedSchedule = _savedSchedule();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      'draftly_saved_schedules',
      jsonEncode({
        'schemaVersion': 2,
        'schedules': [savedSchedule.toJson()],
      }),
    );

    await tester.pumpWidget(_app(_schedule(savedSchedule: savedSchedule)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Составы'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rename_schedule_team_1')));
    await tester.pumpAndSettle();
    await _renameCurrentTeam(tester, 'Persisted name');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    final document =
        jsonDecode(preferences.getString('draftly_saved_schedules')!)
            as Map<String, dynamic>;
    final schedules = document['schedules'] as List;
    final teams = (schedules.single as Map)['teams'] as List;
    expect((teams.first as Map)['name'], 'Persisted name');
  });

  testWidgets(
    'swapping team colors auto-saves without resetting match results',
    (tester) async {
      final savedSchedule = _savedSchedule(
        matches: [
          const SavedMatch(
            slotNumber: 1,
            fieldNumber: 1,
            match: Match(
              id: 1,
              teamA: 1,
              teamB: 2,
              goals: [Goal(teamId: 1)],
              isPlayed: true,
            ),
          ),
        ],
      );
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('name_teams_by_color', true);
      await preferences.setString(
        'draftly_saved_schedules',
        jsonEncode({
          'schemaVersion': 2,
          'schedules': [savedSchedule.toJson()],
        }),
      );
      await tester.pumpWidget(_app(_schedule(savedSchedule: savedSchedule)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Составы'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('change_team_color_1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('красные · 2'));
      await tester.pumpAndSettle();
      expect(find.text('Поменять цвета местами?'), findsOneWidget);
      await tester.tap(find.text('Поменять'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();

      final stored =
          jsonDecode(preferences.getString('draftly_saved_schedules')!)
              as Map<String, dynamic>;
      final schedules = stored['schedules'] as List;
      final saved = SavedSchedule.fromJson(
        Map<String, Object?>.from(schedules.single as Map),
      );
      expect(saved.teams[0].color, TeamColor.red);
      expect(saved.teams[1].color, TeamColor.blue);
      expect(saved.teams[0].name, 'Красные');
      expect(saved.teams[1].name, 'Синие');
      expect(saved.matches.single.match.scoreA, 1);
      expect(saved.matches.single.match.isPlayed, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('reset in team rename dialog returns default name', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_schedule()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Составы'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rename_schedule_team_1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Custom name');
    await tester.tap(find.text('Сбросить'));
    await tester.pumpAndSettle();

    expect(find.text('Команда 1'), findsOneWidget);
  });
}

Future<void> _renameCurrentTeam(WidgetTester tester, String name) async {
  await tester.enterText(find.byType(TextField).last, name);
  await tester.tap(find.text('Сохранить').last);
  await tester.pumpAndSettle();
}

Widget _app(ScheduleScreen schedule) {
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
      home: schedule,
    ),
  );
}

ScheduleScreen _schedule({SavedSchedule? savedSchedule}) {
  return ScheduleScreen(
    teams: _teams,
    initialSettings: const ScheduleSettings(rounds: 1, fieldCount: 1),
    savedSchedule: savedSchedule,
  );
}

SavedSchedule _savedSchedule({List<SavedMatch> matches = const []}) {
  final now = DateTime.utc(2026, 12, 14);
  return SavedSchedule(
    id: 'saved-team-name',
    name: 'Saved schedule',
    createdAt: now,
    updatedAt: now,
    settings: const ScheduleSettings(rounds: 1, fieldCount: 1),
    teams: _teams,
    matches: matches,
  );
}

const _teams = [
  Team(
    id: 1,
    number: 1,
    name: 'Blue',
    color: TeamColor.blue,
    players: [Player(name: 'A Player')],
  ),
  Team(
    id: 2,
    number: 2,
    name: 'Red',
    color: TeamColor.red,
    players: [Player(name: 'B Player')],
  ),
];
