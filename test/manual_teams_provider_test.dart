import 'package:draftly_app/models/player.dart';
import 'package:draftly_app/models/split_result.dart';
import 'package:draftly_app/models/team.dart';
import 'package:draftly_app/state/manual_teams_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const original = SplitResult(
    teams: [
      Team(
        number: 1,
        id: 1,
        strength: 8,
        players: [
          Player(name: 'A', id: 'a', tier: 5),
          Player(name: 'B', id: 'b', tier: 3),
        ],
      ),
      Team(
        number: 2,
        id: 2,
        strength: 2,
        players: [
          Player(name: 'C', id: 'c', tier: 1),
          Player(name: 'D', id: 'd', tier: 1),
        ],
      ),
    ],
  );
  const weights = {1: 1, 2: 2, 3: 3, 4: 4, 5: 5};

  test(
    'movePlayer updates rosters and strength without changing player count',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = container.read(manualTeamsProvider.notifier);
      controller.initialize(original, weights: weights);

      expect(controller.movePlayer('a', 2), TeamMoveOutcome.moved);
      final current = container.read(manualTeamsProvider);
      expect(current.hasManualChanges, isTrue);
      expect(current.current.teams[0].players.map((player) => player.id), [
        'b',
      ]);
      expect(current.current.teams[1].players.map((player) => player.id), [
        'a',
        'c',
        'd',
      ]);
      expect(current.current.teams.map((team) => team.strength), [3, 7]);
      expect(
        current.current.teams.expand((team) => team.players).length,
        original.teams.expand((team) => team.players).length,
      );
      final movedIds = current.current.teams
          .expand((team) => team.players)
          .map((player) => player.id)
          .toList();
      expect(movedIds.toSet(), hasLength(movedIds.length));
    },
  );

  test('same-team and empty-team moves are rejected', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(manualTeamsProvider.notifier);
    controller.initialize(original, weights: weights);

    expect(controller.movePlayer('a', 1), TeamMoveOutcome.sameTeam);
    expect(controller.movePlayer('a', 99), TeamMoveOutcome.playerNotFound);
    expect(controller.movePlayer('a', 2), TeamMoveOutcome.moved);
    expect(controller.movePlayer('b', 2), TeamMoveOutcome.sourceWouldBeEmpty);
    expect(container.read(manualTeamsProvider).current.teams[0].playerCount, 1);
  });

  test('undo and reset restore the original assignments', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final controller = container.read(manualTeamsProvider.notifier);
    controller.initialize(original, weights: weights);

    controller.movePlayer('a', 2);
    controller.movePlayer('c', 1);
    expect(container.read(manualTeamsProvider).moves, hasLength(2));
    expect(controller.undo(), isTrue);
    expect(container.read(manualTeamsProvider).moves, hasLength(1));
    controller.resetToOriginal();

    final state = container.read(manualTeamsProvider);
    expect(state.hasManualChanges, isFalse);
    expect(state.moves, isEmpty);
    expect(
      state.current.teams.map(
        (team) => team.players.map((player) => player.id).toSet(),
      ),
      original.teams.map(
        (team) => team.players.map((player) => player.id).toSet(),
      ),
    );
    expect(controller.undo(), isFalse);
  });
}
