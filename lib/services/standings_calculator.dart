import '../models/match.dart';
import '../models/standing_row.dart';

class StandingsCalculator {
  const StandingsCalculator();

  List<StandingRow> calculate({
    required List<int> teamIds,
    required List<Match> matches,
  }) {
    final rows = <int, StandingRow>{};
    for (final teamId in teamIds) {
      rows[teamId] = StandingRow(
        teamId: teamId,
        place: 0,
        played: 0,
        wins: 0,
        draws: 0,
        losses: 0,
        goalsFor: 0,
        goalsAgainst: 0,
        points: 0,
      );
    }

    for (final match in matches) {
      if (!match.isPlayed) continue;
      final teamA = rows[match.teamA];
      final teamB = rows[match.teamB];
      if (teamA == null || teamB == null) continue;

      rows[match.teamA] = _finishedRow(
        teamA,
        forGoals: match.scoreA,
        againstGoals: match.scoreB,
      );
      rows[match.teamB] = _finishedRow(
        teamB,
        forGoals: match.scoreB,
        againstGoals: match.scoreA,
      );
    }

    final ordered = rows.values.toList()
      ..sort((a, b) {
        final points = b.points.compareTo(a.points);
        if (points != 0) return points;
        final goalDifference = b.goalDifference.compareTo(a.goalDifference);
        if (goalDifference != 0) return goalDifference;
        final goalsFor = b.goalsFor.compareTo(a.goalsFor);
        if (goalsFor != 0) return goalsFor;
        return teamIds.indexOf(a.teamId).compareTo(teamIds.indexOf(b.teamId));
      });

    final placed = <StandingRow>[];
    for (var index = 0; index < ordered.length; index++) {
      final row = ordered[index];
      var place = index + 1;
      if (index > 0) {
        final previous = ordered[index - 1];
        if (row.points == previous.points &&
            row.goalDifference == previous.goalDifference &&
            row.goalsFor == previous.goalsFor) {
          place = placed[index - 1].place;
        }
      }
      placed.add(_copyWithPlace(row, place));
    }
    return placed;
  }

  StandingRow _finishedRow(
    StandingRow row, {
    required int forGoals,
    required int againstGoals,
  }) {
    final resultPoints = forGoals > againstGoals
        ? 3
        : forGoals == againstGoals
        ? 1
        : 0;
    return StandingRow(
      teamId: row.teamId,
      place: row.place,
      played: row.played + 1,
      wins: row.wins + (forGoals > againstGoals ? 1 : 0),
      draws: row.draws + (forGoals == againstGoals ? 1 : 0),
      losses: row.losses + (forGoals < againstGoals ? 1 : 0),
      goalsFor: row.goalsFor + forGoals,
      goalsAgainst: row.goalsAgainst + againstGoals,
      points: row.points + resultPoints,
    );
  }

  StandingRow _copyWithPlace(StandingRow row, int place) {
    return StandingRow(
      teamId: row.teamId,
      place: place,
      played: row.played,
      wins: row.wins,
      draws: row.draws,
      losses: row.losses,
      goalsFor: row.goalsFor,
      goalsAgainst: row.goalsAgainst,
      points: row.points,
    );
  }
}
