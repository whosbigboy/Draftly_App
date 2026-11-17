import 'package:flutter_riverpod/flutter_riverpod.dart';

class MatchScore {
  const MatchScore({this.scoreA, this.scoreB});

  final int? scoreA;
  final int? scoreB;

  bool get isFinished => scoreA != null && scoreB != null;

  MatchScore copyWith({
    int? scoreA,
    int? scoreB,
    bool clearScoreA = false,
    bool clearScoreB = false,
  }) {
    return MatchScore(
      scoreA: clearScoreA ? null : scoreA ?? this.scoreA,
      scoreB: clearScoreB ? null : scoreB ?? this.scoreB,
    );
  }
}

class MatchScoresNotifier extends Notifier<Map<int, MatchScore>> {
  @override
  Map<int, MatchScore> build() => {};

  MatchScore scoreFor(int matchId) => state[matchId] ?? const MatchScore();

  void setScoreA(int matchId, int? score) {
    final current = scoreFor(matchId);
    state = {
      ...state,
      matchId: current.copyWith(
        scoreA: score,
        clearScoreA: score == null,
      ),
    };
  }

  void setScoreB(int matchId, int? score) {
    final current = scoreFor(matchId);
    state = {
      ...state,
      matchId: current.copyWith(
        scoreB: score,
        clearScoreB: score == null,
      ),
    };
  }

  void clear() => state = {};
}

final matchScoresProvider =
    NotifierProvider<MatchScoresNotifier, Map<int, MatchScore>>(
  MatchScoresNotifier.new,
);
