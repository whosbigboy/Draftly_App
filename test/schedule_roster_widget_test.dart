import 'package:draftly_app/l10n/app_localizations.dart';
import 'package:draftly_app/models/player.dart';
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

  testWidgets('team color indicators on schedule do not open a picker', (
    tester,
  ) async {
    await pumpSchedule(tester);

    await tester.tap(find.text('Составы'));
    await tester.pumpAndSettle();
    final marker = find
        .descendant(
          of: find.ancestor(
            of: find.text('Команда длинное название'),
            matching: find.byType(Card),
          ),
          matching: find.byType(Container),
        )
        .first;
    await tester.tap(marker);
    await tester.pumpAndSettle();

    expect(find.text('Выбрать цвет команды'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
