import 'dart:math';

import 'package:draftly_app/models/player.dart';
import 'package:draftly_app/services/tier_splitter.dart';
import 'package:flutter_test/flutter_test.dart';

List<Player> tierPlayers() {
  return [
    for (var tier = 1; tier <= 5; tier++)
      for (var index = 0; index < 5; index++)
        Player(name: 'T$tier-$index', tier: tier),
  ];
}

void main() {
  test('balances 25 players across five teams by tier weights', () {
    final result = TierSplitter(random: Random(1)).split(
      players: tierPlayers(),
      weights: {1: 1, 2: 2, 3: 3, 4: 4, 5: 5},
      teamCount: 5,
    );

    expect(result.teams.map((team) => team.strength), [15, 15, 15, 15, 15]);
    expect(result.strengthDifference, 0);
    expect(result.teams.every((team) => team.playerCount == 5), isTrue);
  });

  test('reports unavoidable strength difference', () {
    final players = [
      const Player(name: 'A', tier: 5),
      const Player(name: 'B', tier: 5),
      const Player(name: 'C', tier: 1),
    ];
    final result = TierSplitter(random: Random(2)).split(
      players: players,
      weights: {1: 1, 2: 2, 3: 3, 4: 4, 5: 5},
      teamCount: 2,
    );

    expect(result.teams.expand((team) => team.players).length, 3);
    expect(result.strengthDifference, greaterThan(0));
  });

  test('is deterministic with a seeded random source', () {
    final first = TierSplitter(random: Random(42)).split(
      players: tierPlayers(),
      weights: {1: 1, 2: 2, 3: 3, 4: 4, 5: 5},
      teamCount: 5,
    );
    final second = TierSplitter(random: Random(42)).split(
      players: tierPlayers(),
      weights: {1: 1, 2: 2, 3: 3, 4: 4, 5: 5},
      teamCount: 5,
    );

    expect(
      first.teams.map((team) => team.players.map((p) => p.name).join('|')),
      second.teams.map((team) => team.players.map((p) => p.name).join('|')),
    );
  });

  test('can disable player count balancing', () {
    final result = TierSplitter(random: Random(3)).split(
      players: tierPlayers(),
      weights: {1: 1, 2: 2, 3: 3, 4: 4, 5: 5},
      teamCount: 5,
      balancePlayerCount: false,
    );

    expect(result.teams.expand((team) => team.players).length, 25);
  });
}
