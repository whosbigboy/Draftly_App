import 'team.dart';

class SplitResult {
  const SplitResult({
    required this.teams,
  });

  final List<Team> teams;

  SplitResult copyWith({List<Team>? teams}) =>
      SplitResult(teams: teams == null ? this.teams : List.unmodifiable(teams));

  int get difference {
    if (teams.isEmpty) {
      return 0;
    }
    final counts = teams.map((team) => team.playerCount);
    return counts.reduce((a, b) => a > b ? a : b) -
        counts.reduce((a, b) => a < b ? a : b);
  }

  int get strengthDifference {
    if (teams.isEmpty) {
      return 0;
    }
    final strengths = teams.map((team) => team.strength);
    return strengths.reduce((a, b) => a > b ? a : b) -
        strengths.reduce((a, b) => a < b ? a : b);
  }
}
