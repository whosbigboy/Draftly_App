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

  Map<String, Object?> toJson() => {
    'id': id,
    'teamA': teamA,
    'teamB': teamB,
    'scoreA': scoreA,
    'scoreB': scoreB,
  };

  factory Match.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final teamA = json['teamA'];
    final teamB = json['teamB'];
    final scoreA = json['scoreA'];
    final scoreB = json['scoreB'];
    if (id is! int ||
        teamA is! int ||
        teamB is! int ||
        (scoreA != null && scoreA is! int) ||
        (scoreB != null && scoreB is! int)) {
      throw const FormatException('Invalid match data');
    }
    return Match(
      id: id,
      teamA: teamA,
      teamB: teamB,
      scoreA: scoreA as int?,
      scoreB: scoreB as int?,
    );
  }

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
