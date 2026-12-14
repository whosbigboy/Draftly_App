import 'dart:convert';

import 'package:draftly_app/l10n/app_localizations.dart';
import 'package:draftly_app/models/match.dart';
import 'package:draftly_app/models/player.dart';
import 'package:draftly_app/models/saved_schedule.dart';
import 'package:draftly_app/models/schedule_settings.dart';
import 'package:draftly_app/models/team.dart';
import 'package:draftly_app/models/team_color.dart';
import 'package:draftly_app/screens/saved_schedules_screen.dart';
import 'package:draftly_app/screens/schedule_screen.dart';
import 'package:draftly_app/state/match_scores_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  testWidgets('schedule settings can be changed after creation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(_newSchedule()));
    await tester.pumpAndSettle();
    final before = find.byKey(const ValueKey('schedule_match_1')).evaluate();
    expect(before, isNotEmpty);

    await tester.tap(find.byTooltip('Настройки расписания'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('+').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    // Больше туров — больше матчей в расписании.
    final matches = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('schedule_match_'),
    );
    expect(matches.evaluate().length, greaterThan(1));
    await tester.tap(find.text('Составы'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('score changes are persisted after the debounce', (tester) async {
    await tester.pumpWidget(_app(_newSchedule()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Подтвердить'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    for (var index = 0; index < 3; index++) {
      await _addGoalAndSkip(tester, 'score_1_1_plus');
    }
    await _addGoalAndSkip(tester, 'score_1_2_plus');
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    final stored = await _storedSchedules();
    final savedMatch = (stored.single['matches'] as List).single as Map;
    final match = savedMatch['match'] as Map;
    expect(match.containsKey('scoreA'), isFalse);
    expect(match.containsKey('scoreB'), isFalse);
    expect((match['goals'] as List), hasLength(4));
    expect(match['isPlayed'], isTrue);
  });

  testWidgets('score steppers start at zero and support played and reset', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_newSchedule()));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsNWidgets(2));
    expect(find.byType(TextField), findsNothing);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('score_1_1_minus')))
          .onPressed,
      isNull,
    );

    await tester.tap(find.text('Сыграно 0:0'));
    await tester.pumpAndSettle();
    expect(find.text('Сброс'), findsOneWidget);

    await tester.tap(find.text('Сброс'));
    await tester.pumpAndSettle();
    expect(find.text('Сыграно 0:0'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('score_1_1_plus')));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Сыграно 0:0'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('goal_skip_btn')));
    await tester.pumpAndSettle();
  });

  testWidgets('goal authors and assists update the card, stats, and share', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(_goalSchedule()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('score_1_1_plus')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A Player').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('C Player').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('goal_save_btn')));
    await tester.pumpAndSettle();

    expect(find.text('A Player'), findsOneWidget);
    expect(find.text('Ассист: C Player'), findsOneWidget);
    final marker = tester.widget<Container>(
      find.byKey(const ValueKey('goal_color_1_1_0')),
    );
    expect(
      (marker.decoration! as BoxDecoration).color,
      Color(TeamColor.blue.argb),
    );
    await tester.tap(find.text('Подтвердить'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    final savedMatch = (await _storedSchedules()).single['matches'] as List;
    final savedMatchData = (savedMatch.single as Map)['match'] as Map;
    final savedGoals = savedMatchData['goals'] as List;
    expect((savedGoals.single as Map)['scorerPlayerId'], isNotNull);
    expect((savedGoals.single as Map)['assistPlayerId'], isNotNull);

    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.tap(find.byTooltip('Копировать'));
    await tester.pumpAndSettle();
    expect(copiedText, contains('Игра 1: Blue (синие) 1:0 Red (красные)'));
    expect(
      copiedText,
      contains('⚽ A Player (ассист: C Player) — Blue (синие)'),
    );

    await tester.tap(find.text('Таблица'));
    await tester.pumpAndSettle();
    expect(find.text('Топ-5 бомбардиров'), findsOneWidget);
    expect(find.text('Топ-5 ассистентов'), findsOneWidget);
    expect(find.text('A Player'), findsWidgets);
    expect(find.text('C Player'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('show-all control appears at the right of long table headers', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(_playerStatsSchedule()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Таблица'));
    await tester.pumpAndSettle();

    final button = find.byKey(const ValueKey('show_all_scorers'));
    final tableCard = find
        .ancestor(of: button, matching: find.byType(Card))
        .first;
    final buttonRect = tester.getRect(button);
    final cardRect = tester.getRect(tableCard);
    final titleRect = tester.getRect(
      find.byKey(const ValueKey('player_stats_title_scorers')),
    );
    expect(buttonRect.right, closeTo(cardRect.right - 12, 5));
    expect(
      (buttonRect.center.dy - titleRect.center.dy).abs(),
      lessThanOrEqualTo(1),
    );
    expect(
      find.byKey(const ValueKey('show_all_assisters'), skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('short player rankings do not show show-all buttons', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_goalSchedule()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Таблица'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('show_all_scorers')), findsNothing);
    expect(find.byKey(const ValueKey('show_all_assisters')), findsNothing);
  });

  testWidgets(
    'expanded player table shows all rows, updates live, and closes',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(
        _app(_playerStatsSchedule(), container: container),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Таблица'));
      await tester.pumpAndSettle();

      final collapsedPlaces = [
        for (var index = 1; index <= 5; index++)
          tester.widget<Text>(
            find.byKey(ValueKey('player_stats_place_player-$index')),
          ),
      ];
      expect(collapsedPlaces.map((text) => text.data), [
        '1',
        '2',
        '3',
        '4',
        '5',
      ]);

      await tester.tap(find.byKey(const ValueKey('show_all_scorers')));
      await tester.pumpAndSettle();

      final list = find.byKey(const ValueKey('expanded_player_stats_list'));
      expect(list, findsOneWidget);
      for (var index = 1; index <= 5; index++) {
        expect(
          find.descendant(
            of: list,
            matching: find.byKey(ValueKey('player_stats_name_player-$index')),
          ),
          findsOneWidget,
        );
      }
      for (var index = 0; index < 5; index++) {
        final place = find.descendant(
          of: list,
          matching: find.byKey(
            ValueKey('player_stats_place_player-${index + 1}'),
          ),
        );
        expect(tester.widget<Text>(place).data, collapsedPlaces[index].data);
      }
      await tester.ensureVisible(
        find.descendant(
          of: list,
          matching: find.byKey(const ValueKey('player_stats_name_player-6')),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: list,
          matching: find.byKey(const ValueKey('player_stats_name_player-6')),
        ),
        findsOneWidget,
      );

      final closeButton = tester.getRect(
        find.byKey(const ValueKey('player_stats_close')),
      );
      expect(closeButton.right, greaterThan(300));
      expect(find.byTooltip('Закрыть'), findsOneWidget);

      final current = container.read(matchScoresProvider)[1]!;
      container.read(matchScoresProvider.notifier).setGoals(current, [
        ...current.goals,
        const MatchGoal(teamId: 1, scorerPlayerId: 'player-1', order: 3),
      ]);
      await tester.pumpAndSettle();
      final metric = find.descendant(
        of: list,
        matching: find.byKey(const ValueKey('player_stats_metric_player-1')),
      );
      expect(tester.widgetList<Text>(metric).single.data, '2');

      await tester.tap(find.byKey(const ValueKey('player_stats_close')));
      await tester.pumpAndSettle();
      expect(list, findsNothing);
      expect(find.text('Топ-5 бомбардиров'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('show_all_scorers')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(list, findsNothing);

      final showAllAssisters = find.byKey(
        const ValueKey('show_all_assisters'),
        skipOffstage: false,
      );
      await tester.ensureVisible(showAllAssisters);
      await tester.pumpAndSettle();
      await tester.tap(showAllAssisters);
      await tester.pumpAndSettle();
      final assistersList = find.byKey(
        const ValueKey('expanded_player_stats_list'),
      );
      await tester.ensureVisible(
        find.descendant(
          of: assistersList,
          matching: find.byKey(const ValueKey('player_stats_name_assistant-6')),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: assistersList,
          matching: find.byKey(const ValueKey('player_stats_name_assistant-6')),
        ),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('expanded player tables fit narrow screens in both themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
      await tester.pumpWidget(
        _app(
          _playerStatsSchedule(),
          textScaler: const TextScaler.linear(2),
          themeMode: themeMode,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Таблица'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('show_all_scorers')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('expanded_player_stats_list')),
        findsOneWidget,
      );
      final exception = tester.takeException();
      expect(exception, isNull, reason: '$exception');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('skipping a new goal keeps it and minus offers undo', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_goalSchedule()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('score_1_1_plus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('goal_skip_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Автор не указан'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('goal_entry_1_1_0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A Player').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('goal_save_btn')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('score_1_1_minus')));
    await tester.pumpAndSettle();
    expect(find.text('Гол удалён'), findsOneWidget);
    expect(find.text('Отменить'), findsOneWidget);
    await tester.tap(find.text('Отменить'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('A Player'), findsOneWidget);
  });

  testWidgets('goal entries can be edited and deleted', (tester) async {
    await tester.pumpWidget(_app(_goalSchedule()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('score_1_1_plus')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A Player').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('goal_save_btn')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('goal_entry_1_1_0')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('goal_scorer_1_team:1:player:1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('goal_save_btn')));
    await tester.pumpAndSettle();
    expect(find.text('C Player'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('goal_entry_1_1_0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('goal_delete_btn')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('score_1_1_value'))).data,
      '0',
    );
    expect(find.text('C Player'), findsNothing);
  });

  testWidgets(
    'goal card grows without overflow at narrow width and large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _app(_longTextSchedule(), textScaler: const TextScaler.linear(2)),
      );
      await tester.pumpAndSettle();
      final card = find.byKey(const ValueKey('schedule_match_1'));
      final initialHeight = tester.getSize(card).height;

      await tester.tap(find.byKey(const ValueKey('score_1_1_plus')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text('A very long player name which should wrap').last,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('goal_save_btn')));
      await tester.tap(find.byKey(const ValueKey('goal_save_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('goal_save_btn')), findsNothing);
      expect(
        find.text('A very long player name which should wrap'),
        findsOneWidget,
      );
      expect(tester.getSize(card).height, greaterThan(initialHeight));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('empty roster adds a goal without opening the author sheet', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_emptyRosterSchedule()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('score_1_1_plus')));
    await tester.pumpAndSettle();

    expect(find.text('Кто забил?'), findsNothing);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('score_1_1_value'))).data,
      '1',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('own goal can be selected and has no assistant picker', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_goalSchedule()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('score_1_1_plus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('goal_own_1')));
    await tester.pumpAndSettle();
    expect(find.text('Кто ассистировал'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('goal_save_btn')));
    await tester.pumpAndSettle();

    expect(find.text('АГ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('goal author card renders in dark theme', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(
        _goalSchedule(),
        textScaler: const TextScaler.linear(2),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('score_1_1_plus')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A Player').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('goal_save_btn')));
    await tester.tap(find.byKey(const ValueKey('goal_save_btn')));
    await tester.pumpAndSettle();

    expect(find.text('A Player'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('each field has a single undecorated game card', (tester) async {
    await tester.pumpWidget(_app(_multiFieldSchedule()));
    await tester.pumpAndSettle();

    final firstCard = find.byKey(const ValueKey('schedule_match_1'));
    final secondCard = find.byKey(const ValueKey('schedule_match_2'));
    expect(firstCard, findsOneWidget);
    expect(secondCard, findsOneWidget);
    final gameCards = tester.widgetList<Card>(find.byType(Card)).toList();
    expect(gameCards, hasLength(3));
    expect(
      gameCards.every(
        (card) =>
            card.key is ValueKey &&
            (card.key! as ValueKey).value.toString().startsWith(
              'schedule_match_',
            ),
      ),
      isTrue,
    );
    for (final card in [firstCard, secondCard]) {
      expect(
        find.descendant(of: card, matching: find.byType(Card)),
        findsNothing,
      );
      final decoratedContainers = tester
          .widgetList<Container>(
            find.descendant(of: card, matching: find.byType(Container)),
          )
          .where((container) => container.decoration != null);
      expect(
        decoratedContainers.every(
          (container) =>
              container.key is ValueKey &&
              (container.key! as ValueKey).value.toString().startsWith(
                'goal_color_',
              ),
        ),
        isTrue,
      );
    }
    expect(find.text('Игра 1'), findsOneWidget);
    expect(find.text('Поле 1'), findsWidgets);
    expect(find.text('Поле 2'), findsOneWidget);
  });

  testWidgets('odd-team schedule hides resting labels and share text', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_oddTeamSchedule()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Отдыхает'), findsNothing);
    expect(find.textContaining('Resting'), findsNothing);

    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.tap(find.byTooltip('Копировать'));
    await tester.pumpAndSettle();

    expect(copiedText, isNot(contains('Отдыхает')));
    expect(copiedText, isNot(contains('Resting')));
  });

  testWidgets('scorer and assistant align at the start of both columns', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_goalSchedule()));
    await tester.pumpAndSettle();

    for (final entry in [
      ('score_1_1_plus', 'A Player', 'C Player'),
      ('score_1_2_plus', 'B Player', 'D Player'),
    ]) {
      await tester.tap(find.byKey(ValueKey(entry.$1)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.$2).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.$3).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('goal_save_btn')));
      await tester.pumpAndSettle();
    }

    final card = tester.getRect(find.byKey(const ValueKey('schedule_match_1')));
    for (final teamId in [1, 2]) {
      final scorer = tester.getRect(
        find.byKey(ValueKey('goal_scorer_text_1_${teamId}_0')),
      );
      final assistant = tester.getRect(
        find.byKey(ValueKey('goal_assist_text_1_${teamId}_0')),
      );
      expect((scorer.left - assistant.left).abs(), lessThanOrEqualTo(1));
      if (teamId == 1) {
        expect(scorer.left, lessThan(card.center.dx));
      } else {
        expect(scorer.left, greaterThan(card.center.dx));
        expect(assistant.right, lessThan(card.right - 12));
      }
    }
  });

  testWidgets('score controls stay anchored while goal rows grow downward', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(_repeatedGoalSchedule(), textScaler: const TextScaler.linear(2)),
    );
    await tester.pumpAndSettle();

    final scoreControls = find.byKey(const ValueKey('score_controls_1'));
    final firstMatch = find.byKey(const ValueKey('schedule_match_1'));
    final secondMatch = find.byKey(const ValueKey('schedule_match_2'));
    final initialScoreTop = tester.getRect(scoreControls).top;
    final initialFirstTop = tester.getRect(firstMatch).top;
    final initialFirstHeight = tester.getSize(firstMatch).height;
    final initialSecondTop = tester.getRect(secondMatch).top;

    for (var index = 0; index < 3; index++) {
      for (final entry in [
        ('score_1_1_plus', 'A Player', 'C Player'),
        ('score_1_2_plus', 'B Player', 'D Player'),
      ]) {
        await tester.tap(find.byKey(ValueKey(entry.$1)));
        await tester.pumpAndSettle();
        await tester.tap(find.text(entry.$2).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(entry.$3).last);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('goal_save_btn')));
        await tester.tap(find.byKey(const ValueKey('goal_save_btn')));
        await tester.pumpAndSettle();
      }
    }

    expect(tester.getRect(scoreControls).top, closeTo(initialScoreTop, 0.5));
    expect(tester.getRect(firstMatch).top, closeTo(initialFirstTop, 0.5));
    expect(tester.getSize(firstMatch).height, greaterThan(initialFirstHeight));
    expect(tester.getRect(secondMatch).top, greaterThan(initialSecondTop));
    expect(tester.takeException(), isNull);
  });

  testWidgets('share includes 0:0 for unplayed games without a played label', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_newSchedule()));
    await tester.pumpAndSettle();

    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.tap(find.byTooltip('Копировать'));
    await tester.pumpAndSettle();

    expect(copiedText, contains('Игра 1: Blue (синие) 0:0 Red (красные)'));
    expect(copiedText, isNot(contains('Сыграно')));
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
          match: Match(
            id: 1,
            teamA: 1,
            teamB: 2,
            isPlayed: true,
            goals: [Goal(teamId: 1, order: 1), Goal(teamId: 1, order: 2)],
          ),
        ),
      ],
    );
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      'draftly_saved_schedules',
      jsonEncode({
        'schemaVersion': 2,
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

Widget _app(
  Widget home, {
  TextScaler? textScaler,
  ThemeMode themeMode = ThemeMode.system,
  ProviderContainer? container,
}) {
  final app = MaterialApp(
    locale: const Locale('ru'),
    themeMode: themeMode,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) {
      if (textScaler == null) return child!;
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: textScaler),
        child: child!,
      );
    },
    home: home,
  );
  return container == null
      ? ProviderScope(child: app)
      : UncontrolledProviderScope(container: container, child: app);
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
      'schemaVersion': 2,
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

ScheduleScreen _goalSchedule() {
  return const ScheduleScreen(
    teams: [
      Team(
        id: 1,
        number: 1,
        name: 'Blue',
        color: TeamColor.blue,
        players: [
          Player(name: 'A Player', tier: 3),
          Player(name: 'C Player', tier: 2),
        ],
      ),
      Team(
        id: 2,
        number: 2,
        name: 'Red',
        color: TeamColor.red,
        players: [
          Player(name: 'B Player', tier: 2),
          Player(name: 'D Player', tier: 1),
        ],
      ),
    ],
    initialSettings: ScheduleSettings(),
  );
}

ScheduleScreen _longTextSchedule() {
  return const ScheduleScreen(
    teams: [
      Team(
        id: 1,
        number: 1,
        name: 'Team with a long name that should wrap',
        color: TeamColor.yellow,
        players: [
          Player(name: 'A very long player name which should wrap'),
          Player(name: 'Another very long player name'),
        ],
      ),
      Team(
        id: 2,
        number: 2,
        name: 'Second team with a long name too',
        color: TeamColor.white,
        players: [Player(name: 'Player from the other team')],
      ),
    ],
    initialSettings: ScheduleSettings(),
  );
}

ScheduleScreen _emptyRosterSchedule() {
  return const ScheduleScreen(
    teams: [
      Team(id: 1, number: 1, name: 'Blue', players: []),
      Team(id: 2, number: 2, name: 'Red', players: []),
    ],
    initialSettings: ScheduleSettings(),
  );
}

ScheduleScreen _oddTeamSchedule() {
  return const ScheduleScreen(
    teams: [
      Team(id: 1, number: 1, name: 'Blue', players: []),
      Team(id: 2, number: 2, name: 'Red', players: []),
      Team(id: 3, number: 3, name: 'Green', players: []),
    ],
    initialSettings: ScheduleSettings(rounds: 1),
  );
}

ScheduleScreen _multiFieldSchedule() {
  return const ScheduleScreen(
    teams: [
      Team(
        id: 1,
        number: 1,
        name: 'Blue',
        players: [
          Player(name: 'A Player'),
          Player(name: 'C Player'),
        ],
      ),
      Team(
        id: 2,
        number: 2,
        name: 'Red',
        players: [
          Player(name: 'B Player'),
          Player(name: 'D Player'),
        ],
      ),
      Team(id: 3, number: 3, name: 'Green', players: []),
      Team(id: 4, number: 4, name: 'Yellow', players: []),
    ],
    initialSettings: ScheduleSettings(rounds: 1, fieldCount: 2),
  );
}

ScheduleScreen _repeatedGoalSchedule() {
  return const ScheduleScreen(
    teams: [
      Team(
        id: 1,
        number: 1,
        name: 'Blue',
        players: [
          Player(name: 'A Player'),
          Player(name: 'C Player'),
        ],
      ),
      Team(
        id: 2,
        number: 2,
        name: 'Red',
        players: [
          Player(name: 'B Player'),
          Player(name: 'D Player'),
        ],
      ),
    ],
    initialSettings: ScheduleSettings(rounds: 3),
  );
}

ScheduleScreen _playerStatsSchedule() {
  final createdAt = DateTime.utc(2026, 12, 10);
  final teams = [
    for (var index = 1; index <= 6; index++)
      Team(
        id: index,
        number: index,
        name: 'Team $index',
        players: [
          Player(id: 'player-$index', name: 'Player $index'),
          Player(id: 'assistant-$index', name: 'Assistant $index'),
        ],
      ),
  ];
  final saved = SavedSchedule(
    id: 'player-stats',
    name: 'Player stats',
    createdAt: createdAt,
    updatedAt: createdAt,
    settings: const ScheduleSettings(rounds: 1, fieldCount: 3),
    teams: teams,
    matches: [
      for (var firstTeamId = 1; firstTeamId <= 5; firstTeamId += 2)
        SavedMatch(
          slotNumber: 1,
          fieldNumber: (firstTeamId + 1) ~/ 2,
          match: Match(
            id: (firstTeamId + 1) ~/ 2,
            teamA: firstTeamId,
            teamB: firstTeamId + 1,
            isPlayed: true,
            goals: [
              Goal(
                teamId: firstTeamId,
                scorerPlayerId: 'player-$firstTeamId',
                assistPlayerId: 'assistant-$firstTeamId',
                order: 1,
              ),
              Goal(
                teamId: firstTeamId + 1,
                scorerPlayerId: 'player-${firstTeamId + 1}',
                assistPlayerId: 'assistant-${firstTeamId + 1}',
                order: 2,
              ),
            ],
          ),
        ),
    ],
  );
  return ScheduleScreen(
    teams: teams,
    initialSettings: saved.settings,
    savedSchedule: saved,
  );
}

Future<void> _addGoalAndSkip(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('goal_skip_btn')));
  await tester.pumpAndSettle();
}

Future<List<dynamic>> _storedSchedules() async {
  final preferences = await SharedPreferences.getInstance();
  final raw = preferences.getString('draftly_saved_schedules');
  if (raw == null) return [];
  final json = jsonDecode(raw) as Map<String, dynamic>;
  return json['schedules'] as List<dynamic>;
}
