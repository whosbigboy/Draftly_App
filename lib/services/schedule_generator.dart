import 'dart:math';

import '../models/match.dart';
import '../models/schedule.dart';
import '../models/schedule_settings.dart';
import '../models/schedule_slot.dart';

class ScheduleGenerator {
  ScheduleGenerator({Random? random, this.restarts = 8, this.iterations = 800})
    : _random = random ?? Random();

  final Random _random;
  final int restarts;
  final int iterations;

  static const _bye = -1;

  /// Стоимость матчей подряд для одной команды: самое сильное ограничение.
  static const _consecutivePenalty = 1100.0;

  Schedule generate(List<int> teamIds, ScheduleSettings settings) {
    if (teamIds.length < 2) {
      throw ArgumentError.value(
        teamIds,
        'teamIds',
        'At least two teams required',
      );
    }
    if (settings.rounds < 1 || settings.rounds > 10) {
      throw ArgumentError.value(settings.rounds, 'rounds');
    }
    final maximumFields = teamIds.length ~/ 2;
    final fieldCount = settings.fieldCount < 1
        ? 1
        : settings.fieldCount > maximumFields
        ? maximumFields
        : settings.fieldCount;
    final normalizedSettings = settings.copyWith(fieldCount: fieldCount);

    // Круговая система: каждая пара играет один раз за тур, тур повторяется
    // settings.rounds раз.
    final roundRobin = _buildRounds(teamIds);
    final baseMatches = <Match>[
      for (var round = 0; round < normalizedSettings.rounds; round++)
        for (final roundMatches in roundRobin) ...roundMatches,
    ];

    // Локальный поиск порядка матчей: несколько случайных стартов, в каждом
    // жадная раскладка по полям и обмены матчей между слотами. Стоимость
    // считается сразу по всему расписанию, поэтому стыки туров учитываются.
    // Ограничиваем суммарную работу на больших расписаниях, чтобы генерация
    // не подвешивала UI-поток: на маленьких наборах лимит не срабатывает.
    const workBudget = 64 * 1000 * 1000;
    final workPerIteration = teamIds.length * baseMatches.length;
    final perRestartBudget = workPerIteration == 0
        ? iterations
        : workBudget ~/ (restarts * workPerIteration);
    final effectiveIterations = perRestartBudget < 25
        ? 25
        : (iterations < perRestartBudget ? iterations : perRestartBudget);

    List<_WorkingSlot>? best;
    var bestCost = double.infinity;
    for (var restart = 0; restart < restarts; restart++) {
      final matches = List<Match>.of(baseMatches)..shuffle(_random);
      final slots = _placeMatches(matches, fieldCount);
      _optimize(slots, fieldCount, teamIds, effectiveIterations);
      final cost = _cost(slots, teamIds);
      if (cost < bestCost) {
        bestCost = cost;
        best = slots;
      }
    }

    return _buildSchedule(
      best ?? <_WorkingSlot>[],
      teamIds,
      normalizedSettings,
    );
  }

  List<List<Match>> _buildRounds(List<int> teams) {
    var circle = List<int>.of(teams);
    if (circle.length.isOdd) circle.add(_bye);
    final rounds = <List<Match>>[];
    for (var round = 0; round < circle.length - 1; round++) {
      final matches = <Match>[];
      for (var index = 0; index < circle.length ~/ 2; index++) {
        final first = circle[index];
        final second = circle[circle.length - 1 - index];
        if (first != _bye && second != _bye) {
          matches.add(Match(teamA: first, teamB: second));
        }
      }
      rounds.add(matches);
      circle = [
        circle.first,
        circle.last,
        ...circle.sublist(1, circle.length - 1),
      ];
    }
    return rounds;
  }

  List<_WorkingSlot> _placeMatches(List<Match> matches, int fieldCount) {
    final slots = <_WorkingSlot>[];
    final previousUsed = <int>{};
    while (matches.isNotEmpty) {
      final used = <int>{};
      final inSlot = <Match>[];
      while (inSlot.length < fieldCount && matches.isNotEmpty) {
        Match? selected;
        var selectedIndex = 0;
        final candidates = <int>[];
        for (var index = 0; index < matches.length; index++) {
          final match = matches[index];
          if (used.contains(match.teamA) || used.contains(match.teamB)) {
            continue;
          }
          if (fieldCount == 1 &&
              (previousUsed.contains(match.teamA) ||
                  previousUsed.contains(match.teamB))) {
            continue;
          }
          candidates.add(index);
        }
        if (candidates.isNotEmpty) {
          selectedIndex = candidates[_random.nextInt(candidates.length)];
          selected = matches[selectedIndex];
        } else {
          for (var index = 0; index < matches.length; index++) {
            final match = matches[index];
            if (!used.contains(match.teamA) && !used.contains(match.teamB)) {
              selected = match;
              selectedIndex = index;
              break;
            }
          }
        }
        if (selected == null) break;
        inSlot.add(selected);
        used.addAll([selected.teamA, selected.teamB]);
        matches.removeAt(selectedIndex);
      }
      if (inSlot.isEmpty) break;
      slots.add(
        _WorkingSlot(number: slots.length + 1, matches: inSlot)
          ..refresh(fieldCount),
      );
      if (fieldCount == 1) {
        previousUsed
          ..clear()
          ..addAll(used);
      }
    }
    return slots;
  }

  /// Локальная оптимизация: пробуем обменять два случайных матча между
  /// слотами и оставляем обмен, если суммарная стоимость уменьшилась.
  /// Матчи подряд запрещены мягко: при 2-3 командах их не избежать, поэтому
  /// они штрафуются в [_cost], а не отбрасываются.
  void _optimize(
    List<_WorkingSlot> slots,
    int fieldCount,
    List<int> teamIds,
    int maxIterations,
  ) {
    if (slots.length < 2) return;
    var currentCost = _cost(slots, teamIds);
    for (var iteration = 0; iteration < maxIterations; iteration++) {
      final firstIndex = _random.nextInt(slots.length);
      var secondIndex = _random.nextInt(slots.length);
      if (secondIndex == firstIndex) {
        secondIndex = (firstIndex + 1) % slots.length;
      }
      final first = slots[firstIndex];
      final second = slots[secondIndex];
      if (first.matches.isEmpty || second.matches.isEmpty) continue;
      final firstMatchIndex = _random.nextInt(first.matches.length);
      final secondMatchIndex = _random.nextInt(second.matches.length);
      final firstMatch = first.matches[firstMatchIndex];
      final secondMatch = second.matches[secondMatchIndex];
      if (firstMatch.teamA == secondMatch.teamA &&
          firstMatch.teamB == secondMatch.teamB) {
        continue;
      }
      first.matches[firstMatchIndex] = secondMatch;
      second.matches[secondMatchIndex] = firstMatch;
      first.refresh(fieldCount);
      second.refresh(fieldCount);
      if (!first.valid || !second.valid) {
        first.matches[firstMatchIndex] = firstMatch;
        second.matches[secondMatchIndex] = secondMatch;
        first.refresh(fieldCount);
        second.refresh(fieldCount);
        continue;
      }
      final candidateCost = _cost(slots, teamIds);
      if (candidateCost < currentCost) {
        currentCost = candidateCost;
      } else {
        first.matches[firstMatchIndex] = firstMatch;
        second.matches[secondMatchIndex] = secondMatch;
        first.refresh(fieldCount);
        second.refresh(fieldCount);
      }
    }
  }

  double _cost(List<_WorkingSlot> slots, List<int> teamIds) {
    var cost = 0.0;
    for (final teamId in teamIds) {
      var previous = -1;
      for (var index = 0; index < slots.length; index++) {
        if (!slots[index].teamIds.contains(teamId)) continue;
        if (previous >= 0) {
          final gap = index - previous;
          if (gap == 1) cost += _consecutivePenalty;
          cost += gap * gap * 0.1;
        }
        previous = index;
      }
    }
    return cost;
  }

  Schedule _buildSchedule(
    List<_WorkingSlot> slots,
    List<int> teamIds,
    ScheduleSettings settings,
  ) {
    final numberedSlots = <ScheduleSlot>[];
    var nextMatchId = 1;
    for (var index = 0; index < slots.length; index++) {
      final matches = slots[index].matches;
      final fieldMatches = <Match>[];
      for (
        var field = 0;
        field < settings.fieldCount && field < matches.length;
        field++
      ) {
        fieldMatches.add(matches[field].copyWith(id: nextMatchId++));
      }
      final used = <int>{};
      for (final match in fieldMatches) {
        used.addAll([match.teamA, match.teamB]);
      }
      numberedSlots.add(
        ScheduleSlot(
          number: index + 1,
          matches: List.unmodifiable(fieldMatches),
          teamIdsInSlot: Set.unmodifiable(used),
        ),
      );
    }

    return Schedule(slots: List.unmodifiable(numberedSlots));
  }
}

/// Изменяемый слот, над которым работает оптимизатор.
class _WorkingSlot {
  _WorkingSlot({required this.number, required List<Match> matches})
    : matches = List<Match>.of(matches);

  final int number;
  final List<Match> matches;
  final Set<int> teamIds = <int>{};
  bool valid = true;

  void refresh(int fieldCount) {
    teamIds.clear();
    var ok = matches.length <= fieldCount;
    for (final match in matches) {
      if (match.teamA == match.teamB) ok = false;
      if (!teamIds.add(match.teamA) || !teamIds.add(match.teamB)) ok = false;
    }
    valid = ok;
  }
}
