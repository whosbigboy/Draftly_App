class Match {
  const Match({
    this.id = 0,
    required this.teamA,
    required this.teamB,
    this.scoreA,
    this.scoreB,
  });

  final int id;
  final int teamA;
  final int teamB;
  final int? scoreA;
  final int? scoreB;

  bool get valid => teamA != teamB;
  bool get isFinished => scoreA != null && scoreB != null;

  Match copyWith({
    int? id,
    int? teamA,
    int? teamB,
    int? scoreA,
    int? scoreB,
    bool clearScoreA = false,
    bool clearScoreB = false,
  }) {
    return Match(
      id: id ?? this.id,
      teamA: teamA ?? this.teamA,
      teamB: teamB ?? this.teamB,
      scoreA: clearScoreA ? null : scoreA ?? this.scoreA,
      scoreB: clearScoreB ? null : scoreB ?? this.scoreB,
    );
  }
}
