import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/match.dart';

class MatchScore {
  const MatchScore({this.scoreA, this.scoreB, this.goals = const []});

  final int? scoreA;
  final int? scoreB;
  final List<MatchGoal> goals;

  bool get isFinished => scoreA != null && scoreB != null;

  MatchScore copyWith({
    int? scoreA,
    int? scoreB,
    bool clearScoreA = false,
    bool clearScoreB = false,
    List<MatchGoal>? goals,
  }) {
    return MatchScore(
      scoreA: clearScoreA ? null : scoreA ?? this.scoreA,
      scoreB: clearScoreB ? null : scoreB ?? this.scoreB,
      goals: goals ?? this.goals,
    );
  }
}

class MatchScoresNotifier extends Notifier<Map<int, MatchScore>> {
  @override
  Map<int, MatchScore> build() => {};

  MatchScore scoreFor(int matchId) => state[matchId] ?? const MatchScore();

  void setScoreA(int matchId, int? score, {required int teamId}) {
    final current = scoreFor(matchId);
    state = {
      ...state,
      matchId: current.copyWith(
        scoreA: score,
        clearScoreA: score == null,
        goals: _resizeGoals(current.goals, teamId, score ?? 0),
      ),
    };
  }

  void setScoreB(int matchId, int? score, {required int teamId}) {
    final current = scoreFor(matchId);
    state = {
      ...state,
      matchId: current.copyWith(
        scoreB: score,
        clearScoreB: score == null,
        goals: _resizeGoals(current.goals, teamId, score ?? 0),
      ),
    };
  }

  void setGoals(int matchId, List<MatchGoal> goals) {
    final current = scoreFor(matchId);
    state = {
      ...state,
      matchId: current.copyWith(goals: List.unmodifiable(goals)),
    };
  }

  void restoreMatch(Match match) {
    state = {
      ...state,
      match.id: MatchScore(
        scoreA: match.scoreA,
        scoreB: match.scoreB,
        goals: List.unmodifiable(match.goals),
      ),
    };
  }

  List<MatchGoal> _resizeGoals(
    List<MatchGoal> existing,
    int teamId,
    int count,
  ) {
    final teamGoals = existing.where((goal) => goal.teamId == teamId).toList();
    final otherGoals = existing.where((goal) => goal.teamId != teamId);
    return List.unmodifiable([
      ...otherGoals,
      ...teamGoals.take(count),
      for (var index = teamGoals.length; index < count; index++)
        MatchGoal(teamId: teamId),
    ]);
  }

  void clear() => state = {};
}

final matchScoresProvider =
    NotifierProvider<MatchScoresNotifier, Map<int, MatchScore>>(
      MatchScoresNotifier.new,
    );
