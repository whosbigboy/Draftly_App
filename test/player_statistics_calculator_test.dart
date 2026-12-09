import 'package:draftly_app/models/match.dart';
import 'package:draftly_app/models/player.dart';
import 'package:draftly_app/models/team.dart';
import 'package:draftly_app/services/player_statistics_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculator = PlayerStatisticsCalculator();
  const teams = [
    Team(
      id: 1,
      number: 1,
      name: 'North',
      players: [
        Player(id: 'a', name: 'Ari'),
        Player(id: 'b', name: 'Bea'),
        Player(id: 'c', name: 'Cora'),
      ],
    ),
    Team(
      id: 2,
      number: 2,
      name: 'South',
      players: [
        Player(id: 'd', name: 'Drew'),
        Player(id: 'e', name: 'Eli'),
      ],
    ),
  ];

  test(
    'counts scorers and assists, excludes own goals and unfinished games',
    () {
      final result = calculator.calculate(
        teams: teams,
        matches: const [
          Match(
            id: 1,
            teamA: 1,
            teamB: 2,
            isPlayed: true,
            goals: [
              MatchGoal(teamId: 1, scorerPlayerId: 'a', assistantPlayerId: 'b'),
              MatchGoal(teamId: 1, isOwnGoal: true),
              MatchGoal(teamId: 2, scorerPlayerId: 'd'),
            ],
          ),
          Match(id: 2, teamA: 1, teamB: 2),
        ],
      );

      expect(result.topScorers.map((row) => row.playerId), ['a', 'd']);
      expect(result.topScorers.first.goals, 1);
      expect(result.topScorers.first.played, 1);
      expect(result.topScorers.first.teamId, 1);
      expect(result.topAssisters.single.playerId, 'b');
      expect(result.topAssisters.single.assists, 1);
      expect(result.topAssisters.single.played, 1);
    },
  );

  test(
    'orders tied totals by fewer games, then player name, and returns at most five',
    () {
      final result = calculator.calculate(
        teams: teams,
        matches: const [
          Match(
            id: 1,
            teamA: 1,
            teamB: 2,
            isPlayed: true,
            goals: [
              MatchGoal(teamId: 1, scorerPlayerId: 'a'),
              MatchGoal(teamId: 1, scorerPlayerId: 'b'),
              MatchGoal(teamId: 1, scorerPlayerId: 'c'),
            ],
          ),
          Match(id: 2, teamA: 1, teamB: 2),
        ],
      );

      expect(result.topScorers, hasLength(3));
      expect(result.topScorers.map((row) => row.playerName), [
        'Ari',
        'Bea',
        'Cora',
      ]);
      expect(result.topScorers.map((row) => row.played), [1, 1, 1]);
      expect(result.topAssisters, isEmpty);
    },
  );

  test('only includes players with at least one counted stat', () {
    final result = calculator.calculate(
      teams: teams,
      matches: const [
        Match(
          id: 1,
          teamA: 1,
          teamB: 2,
          isPlayed: true,
          goals: [
            MatchGoal(teamId: 1, scorerPlayerId: 'a'),
            MatchGoal(teamId: 1, scorerPlayerId: 'b', assistantPlayerId: 'a'),
          ],
        ),
      ],
    );

    expect(result.topScorers.map((row) => row.playerId), ['a', 'b']);
    expect(result.topAssisters.single.playerId, 'a');
  });

  test('breaks equal scoring totals by fewer played games before name', () {
    const extendedTeams = [
      ...teams,
      Team(
        id: 3,
        number: 3,
        name: 'East',
        players: [Player(id: 'f', name: 'Fox')],
      ),
    ];
    final result = calculator.calculate(
      teams: extendedTeams,
      matches: const [
        Match(
          id: 1,
          teamA: 1,
          teamB: 2,
          isPlayed: true,
          goals: [
            MatchGoal(teamId: 1, scorerPlayerId: 'a'),
            MatchGoal(teamId: 2, scorerPlayerId: 'd'),
          ],
        ),
        Match(id: 2, teamA: 1, teamB: 2, isPlayed: true),
        Match(
          id: 3,
          teamA: 3,
          teamB: 2,
          isPlayed: true,
          goals: [MatchGoal(teamId: 3, scorerPlayerId: 'f')],
        ),
      ],
    );

    expect(result.topScorers.map((row) => row.playerId), ['f', 'a', 'd']);
    expect(result.topScorers.map((row) => row.played), [1, 2, 3]);
  });

  test('limits rankings to five players', () {
    final sixTeams = [
      for (var index = 1; index <= 6; index++)
        Team(
          id: index,
          number: index,
          name: 'Team $index',
          players: [Player(id: 'player-$index', name: 'Player $index')],
        ),
    ];
    final matches = [
      for (var index = 0; index < 6; index += 2)
        Match(
          id: index + 1,
          teamA: index + 1,
          teamB: index + 2,
          isPlayed: true,
          goals: [
            MatchGoal(teamId: index + 1, scorerPlayerId: 'player-${index + 1}'),
            MatchGoal(teamId: index + 2, scorerPlayerId: 'player-${index + 2}'),
          ],
        ),
    ];

    final result = calculator.calculate(teams: sixTeams, matches: matches);

    expect(result.topScorers, hasLength(5));
    expect(result.allScorers, hasLength(6));
  });
}
