import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:draftly_app/models/player.dart';
import 'package:draftly_app/services/team_splitter.dart';

List<Player> players(int count) {
  return List.generate(count, (index) => Player(name: 'Игрок ${index + 1}'));
}

void main() {
  test('splits players into equally sized teams', () {
    final result = TeamSplitter(random: Random(1)).split(players(25), 5);

    expect(result.teams.map((team) => team.playerCount), [5, 5, 5, 5, 5]);
    expect(result.difference, 0);
    expect(result.teams.expand((team) => team.players).length, 25);
  });

  test('keeps team size difference at most one', () {
    final result = TeamSplitter(random: Random(2)).split(players(10), 3);

    expect(result.teams.map((team) => team.playerCount), [4, 3, 3]);
    expect(result.difference, 1);
  });

  test('supports one player per team', () {
    final result = TeamSplitter(random: Random(3)).split(players(4), 4);

    expect(result.teams.every((team) => team.playerCount == 1), isTrue);
  });

  test('throws for an invalid team count', () {
    final splitter = TeamSplitter(random: Random(4));

    expect(() => splitter.split(players(3), 1), throwsArgumentError);
    expect(() => splitter.split(players(3), 4), throwsArgumentError);
    expect(() => splitter.split([], 2), throwsArgumentError);
  });

  test('produces the same result for the same seed', () {
    final first = TeamSplitter(random: Random(42)).split(players(12), 4);
    final second = TeamSplitter(random: Random(42)).split(players(12), 4);

    expect(
      first.teams
          .map((team) => team.players.map((player) => player.name).join('|'))
          .toList(),
      second.teams
          .map((team) => team.players.map((player) => player.name).join('|'))
          .toList(),
    );
  });
}
