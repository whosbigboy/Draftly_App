import '../models/match.dart';
import '../models/team.dart';

class PlayerStatisticsRow {
  const PlayerStatisticsRow({
    required this.playerId,
    required this.playerName,
    required this.teamId,
    required this.played,
    required this.goals,
    required this.assists,
  });

  final String playerId;
  final String playerName;
  final int teamId;
  final int played;
  final int goals;
  final int assists;
}

class PlayerStatistics {
  const PlayerStatistics({
    required this.topScorers,
    required this.topAssisters,
    required this.allScorers,
    required this.allAssisters,
  });

  final List<PlayerStatisticsRow> topScorers;
  final List<PlayerStatisticsRow> topAssisters;
  final List<PlayerStatisticsRow> allScorers;
  final List<PlayerStatisticsRow> allAssisters;
}

class PlayerStatisticsCalculator {
  const PlayerStatisticsCalculator();

  PlayerStatistics calculate({
    required List<Team> teams,
    required List<Match> matches,
  }) {
    final players = <String, _MutablePlayerStats>{};
    final teamPlayerIds = <int, List<String>>{};
    for (final team in teams) {
      final teamId = team.id ?? team.number;
      final ids = <String>[];
      for (var index = 0; index < team.players.length; index++) {
        final player = team.players[index];
        final playerId = team.playerIdAt(index);
        ids.add(playerId);
        players.putIfAbsent(
          playerId,
          () => _MutablePlayerStats(
            playerId: playerId,
            playerName: player.name,
            teamId: teamId,
          ),
        );
      }
      teamPlayerIds[teamId] = ids;
    }

    for (final match in matches) {
      if (!match.isFinished) continue;
      for (final teamId in [match.teamA, match.teamB]) {
        for (final playerId in teamPlayerIds[teamId] ?? const <String>[]) {
          players[playerId]?.played++;
        }
      }
      for (final goal in match.goals) {
        if (goal.isOwnGoal || goal.scorerPlayerId == null) continue;
        final scorer = players[goal.scorerPlayerId];
        if (scorer == null || scorer.teamId != goal.teamId) continue;
        scorer.goals++;
        final assistant = goal.assistantPlayerId == null
            ? null
            : players[goal.assistantPlayerId];
        if (assistant != null &&
            assistant.teamId == goal.teamId &&
            assistant.playerId != scorer.playerId) {
          assistant.assists++;
        }
      }
    }

    final allRows = players.values.map((player) => player.toRow()).toList();
    List<PlayerStatisticsRow> ranked(int Function(PlayerStatisticsRow) metric) {
      final rows = allRows.where((row) => metric(row) > 0).toList()
        ..sort((first, second) {
          final count = metric(second).compareTo(metric(first));
          if (count != 0) return count;
          final played = first.played.compareTo(second.played);
          if (played != 0) return played;
          return first.playerName.toLowerCase().compareTo(
            second.playerName.toLowerCase(),
          );
        });
      return List.unmodifiable(rows);
    }

    final allScorers = ranked((row) => row.goals);
    final allAssisters = ranked((row) => row.assists);
    return PlayerStatistics(
      topScorers: List.unmodifiable(allScorers.take(5)),
      topAssisters: List.unmodifiable(allAssisters.take(5)),
      allScorers: allScorers,
      allAssisters: allAssisters,
    );
  }
}

class _MutablePlayerStats {
  _MutablePlayerStats({
    required this.playerId,
    required this.playerName,
    required this.teamId,
  });

  final String playerId;
  final String playerName;
  final int teamId;
  int played = 0;
  int goals = 0;
  int assists = 0;

  PlayerStatisticsRow toRow() => PlayerStatisticsRow(
    playerId: playerId,
    playerName: playerName,
    teamId: teamId,
    played: played,
    goals: goals,
    assists: assists,
  );
}
