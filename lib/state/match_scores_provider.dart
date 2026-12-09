import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/match.dart';

class MatchScoresNotifier extends Notifier<Map<int, Match>> {
  @override
  Map<int, Match> build() => {};

  Match matchFor(Match match) => state[match.id] ?? match;

  bool addGoal(Match match, int teamId) {
    final current = matchFor(match);
    if ((teamId != current.teamA && teamId != current.teamB) ||
        (teamId == current.teamA && current.scoreA >= 99) ||
        (teamId == current.teamB && current.scoreB >= 99)) {
      return false;
    }
    final goals = [
      ...current.goals,
      Goal(teamId: teamId, order: current.goals.length + 1),
    ];
    state = {
      ...state,
      match.id: current.copyWith(goals: goals, isPlayed: true),
    };
    return true;
  }

  Goal? removeLastGoal(Match match, int teamId) {
    final current = matchFor(match);
    final index = current.goals.lastIndexWhere((goal) => goal.teamId == teamId);
    if (index < 0) return null;
    final goals = List<Goal>.of(current.goals)..removeAt(index);
    final removed = current.goals[index];
    state = {
      ...state,
      match.id: current.copyWith(
        goals: _withUpdatedOrder(goals),
        isPlayed: true,
      ),
    };
    return removed;
  }

  void restoreGoal(Match match, Goal goal) {
    final current = matchFor(match);
    final goals = List<Goal>.of(current.goals);
    final index = (goal.order - 1).clamp(0, goals.length);
    goals.insert(index, goal);
    state = {
      ...state,
      match.id: current.copyWith(
        goals: _withUpdatedOrder(goals),
        isPlayed: true,
      ),
    };
  }

  void setGoals(Match match, List<Goal> goals) {
    final current = matchFor(match);
    state = {
      ...state,
      match.id: current.copyWith(
        goals: _withUpdatedOrder(goals),
        isPlayed: current.isPlayed || goals.isNotEmpty,
      ),
    };
  }

  void restoreMatch(Match match) {
    state = {...state, match.id: match};
  }

  void markPlayed(Match match) {
    final current = matchFor(match);
    if (current.isPlayed) return;
    state = {...state, match.id: current.copyWith(isPlayed: true)};
  }

  bool resetPlayed(Match match) {
    final current = matchFor(match);
    if (current.scoreA != 0 ||
        current.scoreB != 0 ||
        current.goals.isNotEmpty ||
        !current.isPlayed) {
      return false;
    }
    state = {...state, match.id: current.copyWith(isPlayed: false)};
    return true;
  }

  void replaceMatch(Match match) {
    state = {...state, match.id: match};
  }

  void clear() => state = {};

  List<Goal> _withUpdatedOrder(List<Goal> goals) => List.unmodifiable([
    for (var index = 0; index < goals.length; index++)
      goals[index].copyWith(order: index + 1),
  ]);
}

final matchScoresProvider =
    NotifierProvider<MatchScoresNotifier, Map<int, Match>>(
      MatchScoresNotifier.new,
    );
