import 'package:draftly_app/models/match.dart';
import 'package:draftly_app/services/standings_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculator = StandingsCalculator();

  test('win gives 3 points and loss gives 0', () {
    final rows = calculator.calculate(
      teamIds: [1, 2],
      matches: [
        const Match(
          id: 1,
          teamA: 1,
          teamB: 2,
          isPlayed: true,
          goals: [Goal(teamId: 1, order: 1)],
        ),
      ],
    );

    expect(rows.singleWhere((row) => row.teamId == 1).points, 3);
    expect(rows.singleWhere((row) => row.teamId == 2).points, 0);
    expect(rows.every((row) => row.played == 1), isTrue);
  });

  test('played 0:0 draw gives one point to both teams', () {
    final rows = calculator.calculate(
      teamIds: [1, 2],
      matches: [const Match(id: 1, teamA: 1, teamB: 2, isPlayed: true)],
    );

    expect(rows.every((row) => row.points == 1), isTrue);
    expect(rows.every((row) => row.played == 1), isTrue);
  });

  test('unplayed 0:0 match is ignored', () {
    final rows = calculator.calculate(
      teamIds: [1, 2],
      matches: [const Match(id: 1, teamA: 1, teamB: 2)],
    );

    expect(rows.every((row) => row.played == 0), isTrue);
    expect(rows.every((row) => row.points == 0), isTrue);
  });

  test('played state is retained after goals are removed', () {
    final rows = calculator.calculate(
      teamIds: [1, 2],
      matches: [
        const Match(id: 1, teamA: 1, teamB: 2, goals: [], isPlayed: true),
      ],
    );

    expect(rows.every((row) => row.played == 1), isTrue);
  });

  test('sorts by points, GD, goals for, then team order', () {
    final matches = [
      const Match(
        id: 1,
        teamA: 1,
        teamB: 2,
        isPlayed: true,
        goals: [Goal(teamId: 1, order: 1), Goal(teamId: 1, order: 2)],
      ),
      const Match(
        id: 2,
        teamA: 1,
        teamB: 3,
        isPlayed: true,
        goals: [Goal(teamId: 1, order: 1), Goal(teamId: 3, order: 2)],
      ),
      const Match(
        id: 3,
        teamA: 2,
        teamB: 3,
        isPlayed: true,
        goals: [
          Goal(teamId: 2, order: 1),
          Goal(teamId: 2, order: 2),
          Goal(teamId: 2, order: 3),
        ],
      ),
    ];
    final rows = calculator.calculate(teamIds: [1, 2, 3], matches: matches);

    expect(rows.map((row) => row.teamId).toList(), [1, 2, 3]);
  });

  test('equal teams receive the same place', () {
    final rows = calculator.calculate(teamIds: [1, 2], matches: []);

    expect(rows.map((row) => row.place).toSet().length, 1);
  });
}
