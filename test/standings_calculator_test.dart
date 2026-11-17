import 'package:flutter_test/flutter_test.dart';

import 'package:draftly_app/models/match.dart';
import 'package:draftly_app/services/standings_calculator.dart';

void main() {
  const calculator = StandingsCalculator();

  test('win gives 3 points, loss gives 0', () {
    final rows = calculator.calculate(
      teamIds: [1, 2],
      matches: [const Match(id: 1, teamA: 1, teamB: 2, scoreA: 3, scoreB: 1)],
    );

    expect(rows.singleWhere((row) => row.teamId == 1).points, 3);
    expect(rows.singleWhere((row) => row.teamId == 2).points, 0);
  });

  test('draw gives 1 point to both teams', () {
    final rows = calculator.calculate(
      teamIds: [1, 2],
      matches: [const Match(id: 1, teamA: 1, teamB: 2, scoreA: 2, scoreB: 2)],
    );

    expect(rows.singleWhere((row) => row.teamId == 1).points, 1);
    expect(rows.singleWhere((row) => row.teamId == 2).points, 1);
  });

  test('unfinished match is ignored', () {
    final rows = calculator.calculate(
      teamIds: [1, 2],
      matches: [const Match(id: 1, teamA: 1, teamB: 2, scoreA: null, scoreB: 1)],
    );

    expect(rows.every((row) => row.played == 0), isTrue);
  });

  test('score changes and clearing scores update standings', () {
    final finished = const Match(
      id: 1,
      teamA: 1,
      teamB: 2,
      scoreA: 2,
      scoreB: 0,
    );
    final finishedRows = calculator.calculate(
      teamIds: [1, 2],
      matches: [finished],
    );
    expect(finishedRows.first.teamId, 1);

    final clearedRows = calculator.calculate(
      teamIds: [1, 2],
      matches: [finished.copyWith(clearScoreA: true)],
    );
    expect(clearedRows.every((row) => row.played == 0), isTrue);
  });

  test('sorts by points, GD, goals for, then team order', () {
    final matches = [
      const Match(id: 1, teamA: 1, teamB: 2, scoreA: 2, scoreB: 0),
      const Match(id: 2, teamA: 1, teamB: 3, scoreA: 1, scoreB: 1),
      const Match(id: 3, teamA: 2, teamB: 3, scoreA: 3, scoreB: 0),
    ];
    final rows = calculator.calculate(
      teamIds: [1, 2, 3],
      matches: matches,
    );

    expect(rows.map((row) => row.teamId).toList(), [1, 2, 3]);
  });

  test('equal teams receive the same place', () {
    final rows = calculator.calculate(
      teamIds: [1, 2],
      matches: [],
    );

    expect(rows.map((row) => row.place).toSet().length, 1);
  });
}
