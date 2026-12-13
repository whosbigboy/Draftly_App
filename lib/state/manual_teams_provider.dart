import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/player.dart';
import '../models/split_result.dart';

enum TeamMoveOutcome { moved, sameTeam, sourceWouldBeEmpty, playerNotFound }

class TeamMove {
  const TeamMove({
    required this.playerId,
    required this.sourceTeamNumber,
    required this.targetTeamNumber,
  });

  final String playerId;
  final int sourceTeamNumber;
  final int targetTeamNumber;
}

class ManualTeamsState {
  const ManualTeamsState({
    required this.original,
    required this.current,
    this.moves = const [],
    this.weights,
    this.hasDraftSchedule = false,
  });

  final SplitResult original;
  final SplitResult current;
  final List<TeamMove> moves;
  final Map<int, int>? weights;
  final bool hasDraftSchedule;

  bool get hasManualChanges {
    final originalsByNumber = {
      for (final team in original.teams) team.number: team,
    };
    for (final team in current.teams) {
      final originalTeam = originalsByNumber[team.number];
      if (originalTeam == null ||
          !_samePlayers(team.players, originalTeam.players)) {
        return true;
      }
    }
    return false;
  }

  static bool _samePlayers(List<Player> left, List<Player> right) {
    if (left.length != right.length) return false;
    final leftIds = left.map((player) => player.id).toSet();
    return leftIds.length == left.length &&
        right.every((player) => leftIds.contains(player.id));
  }
}

final manualTeamsProvider =
    NotifierProvider<ManualTeamsController, ManualTeamsState>(
      ManualTeamsController.new,
    );

class ManualTeamsController extends Notifier<ManualTeamsState> {
  @override
  ManualTeamsState build() {
    const empty = SplitResult(teams: []);
    return const ManualTeamsState(original: empty, current: empty);
  }

  void initialize(SplitResult result, {Map<int, int>? weights}) {
    final snapshot = result.copyWith();
    state = ManualTeamsState(
      original: snapshot,
      current: snapshot,
      weights: weights == null ? null : Map.unmodifiable(weights),
    );
  }

  TeamMoveOutcome movePlayer(String playerId, int targetTeamNumber) {
    final source = state.current.teams.where(
      (team) => team.players.any((player) => player.id == playerId),
    );
    if (source.isEmpty) return TeamMoveOutcome.playerNotFound;
    final sourceTeam = source.first;
    if (sourceTeam.number == targetTeamNumber) return TeamMoveOutcome.sameTeam;
    if (sourceTeam.players.length <= 1) {
      return TeamMoveOutcome.sourceWouldBeEmpty;
    }
    final targetExists = state.current.teams.any(
      (team) => team.number == targetTeamNumber,
    );
    if (!targetExists) return TeamMoveOutcome.playerNotFound;

    final move = TeamMove(
      playerId: playerId,
      sourceTeamNumber: sourceTeam.number,
      targetTeamNumber: targetTeamNumber,
    );
    state = state.copyWith(
      current: _applyMove(state.current, move),
      moves: [...state.moves, move],
    );
    return TeamMoveOutcome.moved;
  }

  bool undo() {
    if (state.moves.isEmpty) return false;
    final move = state.moves.last;
    final inverse = TeamMove(
      playerId: move.playerId,
      sourceTeamNumber: move.targetTeamNumber,
      targetTeamNumber: move.sourceTeamNumber,
    );
    state = state.copyWith(
      current: _applyMove(state.current, inverse),
      moves: state.moves.sublist(0, state.moves.length - 1),
    );
    return true;
  }

  void resetToOriginal() {
    state = state.copyWith(current: state.original, moves: const []);
  }

  void setResultPresentation(SplitResult result) {
    final presentationByNumber = {
      for (final team in result.teams) team.number: team,
    };
    final original = state.original.copyWith(
      teams: state.original.teams.map((team) {
        final presentation = presentationByNumber[team.number];
        if (presentation == null) return team;
        return team.copyWith(
          name: presentation.name,
          color: presentation.color,
          isCustomName: presentation.isCustomName,
        );
      }).toList(),
    );
    state = state.copyWith(original: original, current: result);
  }

  void markDraftScheduleCreated() {
    state = state.copyWith(hasDraftSchedule: true);
  }

  void markDraftScheduleFinished() {
    state = state.copyWith(hasDraftSchedule: false);
  }

  SplitResult _applyMove(SplitResult result, TeamMove move) {
    Player? selected;
    final teams = result.teams.map((team) {
      if (team.number == move.sourceTeamNumber) {
        final index = team.players.indexWhere(
          (player) => player.id == move.playerId,
        );
        if (index >= 0) {
          final players = List<Player>.of(team.players);
          selected = players.removeAt(index);
          _sortByTier(players);
          return team.copyWith(
            players: players,
            strength: _strength(players, team.strength),
          );
        }
      }
      return team;
    }).toList();
    if (selected == null) return result;
    return SplitResult(
      teams: teams.map((team) {
        if (team.number != move.targetTeamNumber) return team;
        final players = [...team.players, selected!];
        _sortByTier(players);
        return team.copyWith(
          players: players,
          strength: _strength(players, team.strength),
        );
      }).toList(),
    );
  }

  void _sortByTier(List<Player> players) {
    final indexedPlayers = players.indexed.toList();
    indexedPlayers.sort((left, right) {
      final leftTier = left.$2.tier;
      final rightTier = right.$2.tier;
      if (leftTier != rightTier) {
        if (leftTier == null) return 1;
        if (rightTier == null) return -1;
        return rightTier.compareTo(leftTier);
      }
      return left.$1.compareTo(right.$1);
    });
    players
      ..clear()
      ..addAll(indexedPlayers.map((entry) => entry.$2));
  }

  int _strength(List<Player> players, int fallback) {
    final weights = state.weights;
    if (weights == null) return fallback;
    return players.fold<int>(
      0,
      (sum, player) => sum + (weights[player.tier] ?? 0),
    );
  }
}

extension on ManualTeamsState {
  ManualTeamsState copyWith({
    SplitResult? original,
    SplitResult? current,
    List<TeamMove>? moves,
    bool? hasDraftSchedule,
  }) {
    return ManualTeamsState(
      original: original ?? this.original,
      current: current ?? this.current,
      moves: List.unmodifiable(moves ?? this.moves),
      weights: weights,
      hasDraftSchedule: hasDraftSchedule ?? this.hasDraftSchedule,
    );
  }
}
