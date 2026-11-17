import 'match.dart';

class ScheduleSlot {
  const ScheduleSlot({
    required this.number,
    required this.matches,
    required this.teamIdsInSlot,
  });

  final int number;
  final List<Match> matches;
  final Set<int> teamIdsInSlot;

  ScheduleSlot copyWith({
    int? number,
    List<Match>? matches,
    Set<int>? teamIdsInSlot,
  }) {
    return ScheduleSlot(
      number: number ?? this.number,
      matches: matches == null ? this.matches : List.unmodifiable(matches),
      teamIdsInSlot: teamIdsInSlot == null
          ? this.teamIdsInSlot
          : Set.unmodifiable(teamIdsInSlot),
    );
  }
}
