class MatchGoal {
  const MatchGoal({
    required this.teamId,
    this.scorerPlayerId,
    this.assistantPlayerId,
    this.isOwnGoal = false,
  });

  final int teamId;
  final String? scorerPlayerId;
  final String? assistantPlayerId;
  final bool isOwnGoal;

  Map<String, Object?> toJson() => {
    'teamId': teamId,
    'scorerPlayerId': scorerPlayerId,
    'assistantPlayerId': assistantPlayerId,
    'isOwnGoal': isOwnGoal,
  };

  factory MatchGoal.fromJson(Map<String, Object?> json) {
    final teamId = json['teamId'];
    final scorerPlayerId = json['scorerPlayerId'];
    final assistantPlayerId = json['assistantPlayerId'];
    final isOwnGoal = json['isOwnGoal'];
    if (teamId is! int ||
        (scorerPlayerId != null && scorerPlayerId is! String) ||
        (assistantPlayerId != null && assistantPlayerId is! String) ||
        (isOwnGoal != null && isOwnGoal is! bool)) {
      throw const FormatException('Invalid match goal data');
    }
    return MatchGoal(
      teamId: teamId,
      scorerPlayerId: scorerPlayerId as String?,
      assistantPlayerId: assistantPlayerId as String?,
      isOwnGoal: isOwnGoal as bool? ?? false,
    );
  }

  MatchGoal copyWith({
    String? scorerPlayerId,
    bool clearScorer = false,
    String? assistantPlayerId,
    bool clearAssistant = false,
    bool? isOwnGoal,
  }) {
    return MatchGoal(
      teamId: teamId,
      scorerPlayerId: clearScorer
          ? null
          : scorerPlayerId ?? this.scorerPlayerId,
      assistantPlayerId: clearAssistant
          ? null
          : assistantPlayerId ?? this.assistantPlayerId,
      isOwnGoal: isOwnGoal ?? this.isOwnGoal,
    );
  }
}

class Match {
  const Match({
    this.id = 0,
    required this.teamA,
    required this.teamB,
    this.scoreA,
    this.scoreB,
    this.goals = const [],
  });

  final int id;
  final int teamA;
  final int teamB;
  final int? scoreA;
  final int? scoreB;
  final List<MatchGoal> goals;

  bool get valid => teamA != teamB;
  bool get isFinished => scoreA != null && scoreB != null;

  Map<String, Object?> toJson() => {
    'id': id,
    'teamA': teamA,
    'teamB': teamB,
    'scoreA': scoreA,
    'scoreB': scoreB,
    'goals': goals.map((goal) => goal.toJson()).toList(),
  };

  factory Match.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final teamA = json['teamA'];
    final teamB = json['teamB'];
    final scoreA = json['scoreA'];
    final scoreB = json['scoreB'];
    final rawGoals = json['goals'] ?? const [];
    if (id is! int ||
        teamA is! int ||
        teamB is! int ||
        (scoreA != null && scoreA is! int) ||
        (scoreB != null && scoreB is! int) ||
        rawGoals is! List) {
      throw const FormatException('Invalid match data');
    }
    return Match(
      id: id,
      teamA: teamA,
      teamB: teamB,
      scoreA: scoreA as int?,
      scoreB: scoreB as int?,
      goals: List.unmodifiable(
        rawGoals.map((goal) {
          if (goal is! Map) {
            throw const FormatException('Invalid match goal data');
          }
          return MatchGoal.fromJson(Map<String, Object?>.from(goal));
        }),
      ),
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
    List<MatchGoal>? goals,
  }) {
    return Match(
      id: id ?? this.id,
      teamA: teamA ?? this.teamA,
      teamB: teamB ?? this.teamB,
      scoreA: clearScoreA ? null : scoreA ?? this.scoreA,
      scoreB: clearScoreB ? null : scoreB ?? this.scoreB,
      goals: goals ?? this.goals,
    );
  }
}
