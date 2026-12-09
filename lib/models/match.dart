class Goal {
  const Goal({
    required this.teamId,
    this.scorerPlayerId,
    String? assistPlayerId,
    String? assistantPlayerId,
    this.order = 0,
    this.isOwnGoal = false,
  }) : assistPlayerId = assistPlayerId ?? assistantPlayerId;

  final int teamId;
  final String? scorerPlayerId;
  final String? assistPlayerId;
  final int order;
  final bool isOwnGoal;

  String? get assistantPlayerId => assistPlayerId;

  Map<String, Object?> toJson() => {
    'teamId': teamId,
    'scorerPlayerId': scorerPlayerId,
    'assistPlayerId': assistPlayerId,
    'order': order,
    'isOwnGoal': isOwnGoal,
  };

  factory Goal.fromJson(Map<String, Object?> json, {int fallbackOrder = 0}) {
    final teamId = json['teamId'];
    final scorerPlayerId = json['scorerPlayerId'];
    final assistPlayerId = json['assistPlayerId'] ?? json['assistantPlayerId'];
    final order = json['order'] ?? fallbackOrder;
    final isOwnGoal = json['isOwnGoal'];
    if (teamId is! int ||
        (scorerPlayerId != null && scorerPlayerId is! String) ||
        (assistPlayerId != null && assistPlayerId is! String) ||
        order is! int ||
        (isOwnGoal != null && isOwnGoal is! bool)) {
      throw const FormatException('Invalid match goal data');
    }
    return Goal(
      teamId: teamId,
      scorerPlayerId: scorerPlayerId as String?,
      assistPlayerId: assistPlayerId as String?,
      order: order,
      isOwnGoal: isOwnGoal as bool? ?? false,
    );
  }

  Goal copyWith({
    String? scorerPlayerId,
    bool clearScorer = false,
    String? assistPlayerId,
    String? assistantPlayerId,
    bool clearAssistant = false,
    int? order,
    bool? isOwnGoal,
  }) {
    return Goal(
      teamId: teamId,
      scorerPlayerId: clearScorer
          ? null
          : scorerPlayerId ?? this.scorerPlayerId,
      assistPlayerId: clearAssistant
          ? null
          : assistPlayerId ?? assistantPlayerId ?? this.assistPlayerId,
      order: order ?? this.order,
      isOwnGoal: isOwnGoal ?? this.isOwnGoal,
    );
  }
}

typedef MatchGoal = Goal;

class Match {
  const Match({
    this.id = 0,
    required this.teamA,
    required this.teamB,
    this.goals = const [],
    this.isPlayed = false,
  });

  final int id;
  final int teamA;
  final int teamB;
  final List<Goal> goals;
  final bool isPlayed;

  int get scoreA => goals.where((goal) => goal.teamId == teamA).length;
  int get scoreB => goals.where((goal) => goal.teamId == teamB).length;

  bool get valid => teamA != teamB;
  bool get isFinished => isPlayed;

  Map<String, Object?> toJson() => {
    'id': id,
    'teamA': teamA,
    'teamB': teamB,
    'isPlayed': isPlayed,
    'goals': goals.map((goal) => goal.toJson()).toList(),
  };

  factory Match.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final teamA = json['teamA'];
    final teamB = json['teamB'];
    final scoreA = json['scoreA'];
    final scoreB = json['scoreB'];
    final rawGoals = json['goals'];
    final isPlayed = json['isPlayed'];
    if (id is! int ||
        teamA is! int ||
        teamB is! int ||
        (scoreA != null && scoreA is! int) ||
        (scoreB != null && scoreB is! int) ||
        (rawGoals != null && rawGoals is! List) ||
        (isPlayed != null && isPlayed is! bool)) {
      throw const FormatException('Invalid match data');
    }

    final goals = <Goal>[];
    if (rawGoals is List) {
      for (var index = 0; index < rawGoals.length; index++) {
        final goal = rawGoals[index];
        if (goal is! Map) {
          throw const FormatException('Invalid match goal data');
        }
        goals.add(
          Goal.fromJson(
            Map<String, Object?>.from(goal),
            fallbackOrder: index + 1,
          ),
        );
      }
    } else {
      _appendLegacyGoals(goals, teamA, scoreA);
      _appendLegacyGoals(goals, teamB, scoreB);
    }

    return Match(
      id: id,
      teamA: teamA,
      teamB: teamB,
      goals: List.unmodifiable(goals),
      isPlayed: isPlayed as bool? ?? (scoreA != null && scoreB != null),
    );
  }

  Match copyWith({
    int? id,
    int? teamA,
    int? teamB,
    List<Goal>? goals,
    bool? isPlayed,
  }) {
    return Match(
      id: id ?? this.id,
      teamA: teamA ?? this.teamA,
      teamB: teamB ?? this.teamB,
      goals: List.unmodifiable(goals ?? this.goals),
      isPlayed: isPlayed ?? this.isPlayed,
    );
  }

  static void _appendLegacyGoals(List<Goal> goals, int teamId, Object? score) {
    if (score is! int || score < 0) return;
    final safeScore = score > 99 ? 99 : score;
    for (var index = 0; index < safeScore; index++) {
      goals.add(Goal(teamId: teamId, order: goals.length + 1));
    }
  }
}
