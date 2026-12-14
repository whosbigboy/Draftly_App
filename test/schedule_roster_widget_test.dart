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

void main() {
  final teams = [
    const Team(
      id: 1,
      number: 1,
      name: 'Команда длинное название',
      color: TeamColor.blue,
      players: [
        Player(name: 'Игрок один', tier: 2),
        Player(
          name: 'Игрок с очень длинным именем, которое должно уместиться',
          tier: 4,
        ),
      ],
    ),
    const Team(
      id: 2,
      number: 2,
      name: 'Команда два',
      color: TeamColor.red,
      players: [Player(name: 'Игрок три', tier: 1)],
    ),
  ];

  Future<void> pumpSchedule(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: ScheduleScreen(
            teams: teams,
            initialSettings: const ScheduleSettings(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('rosters tab shows each team and its players with tiers', (
    tester,
  ) async {
    await pumpSchedule(tester);

    await tester.tap(find.text('Составы'));
    await tester.pumpAndSettle();

    expect(find.text('Команда длинное название'), findsOneWidget);
    expect(find.text('Игрок один'), findsOneWidget);
    expect(
      find.text('Игрок с очень длинным именем, которое должно уместиться'),
      findsOneWidget,
    );
    expect(find.text('Игрок три'), findsOneWidget);
    expect(find.text('Тир 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('team colors open a picker from roster and standings tabs', (
    tester,
  ) async {
    await pumpSchedule(tester);

    await tester.tap(find.text('Составы'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('change_team_color_1')));
    await tester.pumpAndSettle();

    expect(find.text('Выбрать цвет команды'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Таблица'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('change_team_color_1')));
    await tester.pumpAndSettle();
    expect(find.text('Выбрать цвет команды'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('game and goal-author markers do not open the color picker', (
    tester,
  ) async {
    final now = DateTime.utc(2026);
    final savedSchedule = SavedSchedule(
      id: 'static-color-markers',
      name: 'Schedule',
      createdAt: now,
      updatedAt: now,
      settings: const ScheduleSettings(),
      teams: teams,
      matches: const [
        SavedMatch(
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
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('ru'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: ScheduleScreen(
            teams: teams,
            savedSchedule: savedSchedule,
            initialSettings: const ScheduleSettings(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('goal_color_1')));
    await tester.pumpAndSettle();
    expect(find.text('Выбрать цвет команды'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('goal_color_1_1_0')));
    await tester.pumpAndSettle();
    expect(find.text('Выбрать цвет команды'), findsNothing);
    expect(find.text('Кто забил?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('picker fits 320dp at 2x text scale in light and dark themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1280);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final theme in [ThemeData.light(), ThemeData.dark()]) {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('ru'),
            theme: theme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: ScheduleScreen(
              teams: teams,
              initialSettings: const ScheduleSettings(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Составы'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('change_team_color_1')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Таблица'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('change_team_color_1')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  });
}
