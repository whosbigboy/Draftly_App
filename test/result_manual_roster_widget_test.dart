import 'package:draftly_app/l10n/app_localizations.dart';
import 'package:draftly_app/models/player.dart';
import 'package:draftly_app/screens/result_screen.dart';
import 'package:draftly_app/state/manual_teams_provider.dart';
import 'package:draftly_app/widgets/team_roster_card.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const players = [
    Player(name: 'Alice'),
    Player(name: 'Bob'),
    Player(name: 'Chloe'),
    Player(name: 'David'),
  ];

  Future<ProviderContainer> pumpResult(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: ResultScreen(players: players, teamCount: 2),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('long press and drop moves a player to another team', (
    tester,
  ) async {
    final container = await pumpResult(tester);
    addTearDown(container.dispose);
    const playerId = 'result-player-0';
    final original = container.read(manualTeamsProvider).current;
    final source = original.teams.firstWhere(
      (team) => team.players.any((player) => player.id == playerId),
    );
    final target = original.teams.firstWhere(
      (team) => team.number != source.number,
    );
    final playerFinder = find.byKey(const ValueKey('drag_player_$playerId'));
    final targetFinder = find.byKey(
      ValueKey('result_team_card_${target.number}'),
    );
    final gesture = await tester.startGesture(tester.getCenter(playerFinder));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await gesture.moveTo(tester.getCenter(targetFinder));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    final changed = container.read(manualTeamsProvider);
    expect(
      changed.current.teams
          .firstWhere((team) => team.number == target.number)
          .players
          .any((player) => player.id == playerId),
      isTrue,
    );
    expect(changed.hasManualChanges, isTrue);
    expect(find.text('Roster changed manually'), findsOneWidget);
    expect(find.textContaining('moved to'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reset restores the algorithm result after confirmation', (
    tester,
  ) async {
    final container = await pumpResult(tester);
    addTearDown(container.dispose);
    final controller = container.read(manualTeamsProvider.notifier);
    final before = container.read(manualTeamsProvider).current;
    final player = before.teams.first.players.first;
    final target = before.teams.last;
    controller.movePlayer(player.id!, target.number);
    await tester.pump();

    await tester.tap(find.text('Reset to original'));
    await tester.pumpAndSettle();
    expect(find.text('Reset team rosters?'), findsOneWidget);
    await tester.tap(find.text('Reset to original').last);
    await tester.pumpAndSettle();

    final after = container.read(manualTeamsProvider);
    expect(after.hasManualChanges, isFalse);
    expect(after.current.teams.first.players, before.teams.first.players);
    expect(find.text('Roster changed manually'), findsNothing);
  });

  testWidgets('reshuffle warns before discarding manual moves', (tester) async {
    final container = await pumpResult(tester);
    addTearDown(container.dispose);
    final controller = container.read(manualTeamsProvider.notifier);
    final state = container.read(manualTeamsProvider).current;
    controller.movePlayer(
      state.teams.first.players.first.id!,
      state.teams.last.number,
    );
    await tester.pump();

    final shuffleButton = find.text('Перемешать заново');
    await tester.scrollUntilVisible(
      shuffleButton,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(shuffleButton);
    await tester.pumpAndSettle();
    expect(find.text('Shuffle teams again?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(container.read(manualTeamsProvider).hasManualChanges, isTrue);

    await tester.tap(shuffleButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Shuffle schedule'));
    await tester.pumpAndSettle();
    expect(container.read(manualTeamsProvider).hasManualChanges, isFalse);
  });

  testWidgets('schedule uses the manually updated team rosters', (
    tester,
  ) async {
    final container = await pumpResult(tester);
    addTearDown(container.dispose);
    final controller = container.read(manualTeamsProvider.notifier);
    final state = container.read(manualTeamsProvider).current;
    final movedPlayer = state.teams.first.players.first;
    final target = state.teams.last;
    controller.movePlayer(movedPlayer.id!, target.number);
    await tester.pump();

    final createSchedule = find.text('Create schedule');
    await tester.scrollUntilVisible(
      createSchedule,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(createSchedule);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rosters'));
    await tester.pumpAndSettle();

    final rosterCards = tester
        .widgetList<TeamRosterCard>(find.byType(TeamRosterCard))
        .toList();
    final scheduledTarget = rosterCards.firstWhere(
      (card) => card.team.number == target.number,
    );
    expect(
      scheduledTarget.team.players.any((player) => player.id == movedPlayer.id),
      isTrue,
    );
  });

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('result screen fits 320dp at 2x text scale: $themeMode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 800),
              textScaler: TextScaler.linear(2),
            ),
            child: MaterialApp(
              theme: ThemeData.light(),
              darkTheme: ThemeData.dark(),
              themeMode: themeMode,
              locale: const Locale('en'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: const ResultScreen(players: players, teamCount: 2),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
