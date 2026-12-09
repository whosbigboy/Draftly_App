import 'package:draftly_app/models/match.dart';
import 'package:draftly_app/state/match_scores_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const match = Match(id: 7, teamA: 11, teamB: 22);

  test('scores derive from goals and changing score marks match played', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(matchScoresProvider.notifier);

    expect(notifier.addGoal(match, 11), isTrue);
    expect(notifier.addGoal(match, 22), isTrue);
    var changed = container.read(matchScoresProvider)[7]!;
    expect((changed.scoreA, changed.scoreB), (1, 1));
    expect(changed.isPlayed, isTrue);

    notifier.removeLastGoal(match, 11);
    changed = container.read(matchScoresProvider)[7]!;
    expect((changed.scoreA, changed.scoreB), (0, 1));
    expect(changed.isPlayed, isTrue);
  });

  test('goal events are capped at 99 and cannot be removed below zero', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(matchScoresProvider.notifier);

    for (var index = 0; index < 99; index++) {
      expect(notifier.addGoal(match, 11), isTrue);
    }
    expect(notifier.addGoal(match, 11), isFalse);
    expect(container.read(matchScoresProvider)[7]!.scoreA, 99);

    for (var index = 0; index < 99; index++) {
      notifier.removeLastGoal(match, 11);
    }
    expect(notifier.removeLastGoal(match, 11), isNull);
    expect(container.read(matchScoresProvider)[7]!.scoreA, 0);
    expect(container.read(matchScoresProvider)[7]!.isPlayed, isTrue);
  });

  test('0:0 can be marked played and reset only without goals', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(matchScoresProvider.notifier);

    notifier.markPlayed(match);
    expect(container.read(matchScoresProvider)[7]!.isPlayed, isTrue);
    expect(notifier.resetPlayed(match), isTrue);
    expect(container.read(matchScoresProvider)[7]!.isPlayed, isFalse);

    notifier.addGoal(match, 11);
    expect(notifier.resetPlayed(match), isFalse);
  });

  test(
    'editing existing goals preserves other events and normalizes order',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(matchScoresProvider.notifier);
      final existing = const Match(
        id: 7,
        teamA: 11,
        teamB: 22,
        goals: [
          Goal(teamId: 11, scorerPlayerId: 'player-a', order: 1),
          Goal(teamId: 22, scorerPlayerId: 'player-b', order: 2),
        ],
      );
      notifier.restoreMatch(existing);
      notifier.setGoals(existing, [
        existing.goals.first.copyWith(scorerPlayerId: 'renamed-id'),
        existing.goals.last,
      ]);

      final changed = container.read(matchScoresProvider)[7]!;
      expect(changed.goals.first.scorerPlayerId, 'renamed-id');
      expect(changed.goals.map((goal) => goal.order), [1, 2]);
      expect(changed.isPlayed, isTrue);
    },
  );
}
