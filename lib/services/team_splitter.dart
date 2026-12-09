import 'dart:math';

import '../models/player.dart';
import '../models/split_result.dart';
import '../models/team.dart';
import '../models/team_color.dart';

class TeamSplitter {
  TeamSplitter({Random? random}) : _random = random ?? Random();

  final Random _random;

  SplitResult split(List<Player> players, int teamCount) {
    if (teamCount < 2) {
      throw ArgumentError.value(teamCount, 'teamCount', 'Must be at least 2');
    }
    if (players.isEmpty) {
      throw ArgumentError.value(players, 'players', 'Must not be empty');
    }
    if (teamCount > players.length) {
      throw ArgumentError.value(
        teamCount,
        'teamCount',
        'Cannot exceed the number of players',
      );
    }

    final shuffled = List<Player>.of(players)..shuffle(_random);
    final teams = List.generate(
      teamCount,
      (index) => <Player>[],
      growable: false,
    );

    // Раунд-робин сохраняет случайный порядок и гарантирует разницу размеров
    // не больше одного игрока.
    for (var index = 0; index < shuffled.length; index++) {
      teams[index % teamCount].add(shuffled[index]);
    }

    return SplitResult(
      teams: List.generate(
        teamCount,
        (index) => Team(
          number: index + 1,
          id: index + 1,
          players: List.unmodifiable(teams[index]),
          color:
              TeamColorData.defaultOrder[index <
                      TeamColorData.defaultOrder.length
                  ? index
                  : index % TeamColorData.defaultOrder.length],
          name: 'Команда ${index + 1}',
        ),
        growable: false,
      ),
    );
  }
}
