import 'dart:math';

import '../models/match.dart';
import '../models/schedule.dart';
import '../models/schedule_settings.dart';
import '../models/schedule_slot.dart';

class ScheduleGenerator {
  ScheduleGenerator({
    Random? random,
    this.restarts = 8,
    this.iterations = 800,
    this.swapSidesInOddRounds = false,
  }) : _random = random ?? Random();

  final Random _random;
  final int restarts;
  final int iterations;

  /// Если true, во всех чётных турах команды A и B в матче меняются местами
  /// (порядок матчей при этом всё равно остаётся одинаковым).
  final bool swapSidesInOddRounds;

  static const _bye = -1;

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
    final rounds = normalizedSettings.rounds;

    // Все пары одного тура (каждая с каждой по одному разу).
    final baseMatches = <Match>[
      for (final round in _buildRounds(teamIds)) ...round,
    ];

    // Ищем лучший порядок матчей ОДНОГО тура. Остальные туры будут
    // его точными копиями, поэтому качество оцениваем сразу на полном
    // расписании (с учётом стыка между турами).
    List<ScheduleSlot> bestRoundSlots = const [];
    var bestCost = double.infinity;
    for (var restart = 0; restart < restarts; restart++) {
      final matches = List<Match>.of(baseMatches)..shuffle(_random);
      final slots = _placeMatches(matches, fieldCount);
      final optimized = _optimize(slots, fieldCount, teamIds, rounds);
      final cost = _cost(_repeatRounds(optimized, rounds), teamIds);
      if (cost < bestCost) {
        bestCost = cost;
        bestRoundSlots = optimized;
      }
    }

    return _buildSchedule(
      _repeatRounds(bestRoundSlots, rounds),
      teamIds,
      normalizedSettings,
    );
  }

  /// Повторяет найденный тур [rounds] раз с одинаковой очерёдностью матчей.
  List<ScheduleSlot> _repeatRounds(List<ScheduleSlot> roundSlots, int rounds) {
    final result = <ScheduleSlot>[];
    for (var round = 0; round < rounds; round++) {
      final swap = swapSidesInOddRounds && round.isOdd;
      for (final slot in roundSlots) {
        final matches = swap
            ? [
                for (final match in slot.matches)
                  Match(teamA: match.teamB, teamB: match.teamA),
              ]
            : List<Match>.of(slot.matches);
        result.add(
          ScheduleSlot(
            number: result.length + 1,
            matches: List.unmodifiable(matches),
            teamIdsInSlot: Set.unmodifiable(slot.teamIdsInSlot),
          ),
        );
      }
    }
    return result;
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

  List<ScheduleSlot> _placeMatches(List<Match> matches, int fieldCount) {
    final slots = <ScheduleSlot>[];
    var slotNumber = 1;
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
        ScheduleSlot(
          number: slotNumber++,
          matches: List.unmodifiable(inSlot),
          teamIdsInSlot: Set.unmodifiable(used),
        ),
      );
      if (fieldCount == 1) {
        previousUsed
          ..clear()
          ..addAll(used);
      }
    }
    return slots;
  }

  /// Локальная оптимизация порядка матчей одного тура обменом двух матчей.
  /// Стоимость считается по полному расписанию (все туры подряд).
  List<ScheduleSlot> _optimize(
    List<ScheduleSlot> slots,
    int fieldCount,
    List<int> teamIds,
    int rounds,
  ) {
    var current = List<ScheduleSlot>.of(slots);
    var currentCost = _cost(_repeatRounds(current, rounds), teamIds);
    for (var iteration = 0; iteration < iterations; iteration++) {
      if (current.length < 2) break;
      final candidate = current
          .map(
            (slot) => ScheduleSlot(
              number: slot.number,
              matches: List<Match>.of(slot.matches),
              teamIdsInSlot: Set<int>.of(slot.teamIdsInSlot),
            ),
          )
          .toList();

      final firstSlot = _random.nextInt(candidate.length);
      var secondSlot = _random.nextInt(candidate.length);
      if (secondSlot == firstSlot) {
        secondSlot = (firstSlot + 1) % candidate.length;
      }

      if (candidate[firstSlot].matches.isEmpty ||
          candidate[secondSlot].matches.isEmpty) {
        continue;
      }
      final firstMatch = _random.nextInt(candidate[firstSlot].matches.length);
      final secondMatch = _random.nextInt(candidate[secondSlot].matches.length);
      final temporary = candidate[firstSlot].matches[firstMatch];
      candidate[firstSlot].matches[firstMatch] =
          candidate[secondSlot].matches[secondMatch];
      candidate[secondSlot].matches[secondMatch] = temporary;
      candidate[firstSlot] = _rebuildSlot(candidate[firstSlot]);
      candidate[secondSlot] = _rebuildSlot(candidate[secondSlot]);

      if (!_validFields(candidate, fieldCount)) continue;
      final candidateCost = _cost(_repeatRounds(candidate, rounds), teamIds);
      if (candidateCost < currentCost) {
        current = candidate;
        currentCost = candidateCost;
      }
    }
    return current;
  }

  ScheduleSlot _rebuildSlot(ScheduleSlot slot) {
    final used = <int>{};
    for (final match in slot.matches) {
      used.addAll([match.teamA, match.teamB]);
    }
    return ScheduleSlot(
      number: slot.number,
      matches: List.unmodifiable(slot.matches),
      teamIdsInSlot: Set.unmodifiable(used),
    );
  }

  /// Структурная проверка: в слоте не больше матчей, чем полей, и ни одна
  /// команда не играет дважды. Матчи подряд штрафуются в [_cost], а не
  /// запрещаются жёстко (при 2-3 командах их не избежать).
  bool _validFields(List<ScheduleSlot> slots, int fieldCount) {
    for (final slot in slots) {
      if (slot.matches.length > fieldCount) return false;
      final ids = <int>{};
      for (final match in slot.matches) {
        if (match.teamA == match.teamB) return false;
        if (!ids.add(match.teamA) || !ids.add(match.teamB)) return false;
      }
    }
    return true;
  }

  double _cost(List<ScheduleSlot> slots, List<int> teamIds) {
    var cost = 0.0;
    for (final teamId in teamIds) {
      final appearances = <int>[];
      for (var index = 0; index < slots.length; index++) {
        if (slots[index].teamIdsInSlot.contains(teamId)) {
          appearances.add(index);
        }
      }
      if (appearances.length < 2) continue;
      for (var index = 1; index < appearances.length; index++) {
        final gap = appearances[index] - appearances[index - 1];
        if (gap == 1) cost += 1100; // матчи подряд: самый большой штраф
        cost += gap * gap * 0.1; // равномерность пауз
      }
    }
    return cost;
  }

  Schedule _buildSchedule(
    List<ScheduleSlot> slots,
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
