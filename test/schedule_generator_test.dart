import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:draftly_app/models/schedule_settings.dart';
import 'package:draftly_app/services/schedule_generator.dart';

void main() {
  void verify(List<int> teamIds, int rounds, int fields) {
    final schedule = ScheduleGenerator(
      random: Random(42),
      restarts: 4,
      iterations: 150,
    ).generate(
      teamIds,
      ScheduleSettings(rounds: rounds, fieldCount: fields),
    );

    final allMatches =
        schedule.slots.expand((slot) => slot.matches).toList();
    final pairCounts = <String, int>{};
    for (final match in allMatches) {
      expect(match.valid, isTrue);
      final pair = [match.teamA, match.teamB]..sort();
      final key = '${pair[0]}-${pair[1]}';
      pairCounts[key] = (pairCounts[key] ?? 0) + 1;
    }

    for (var first = 0; first < teamIds.length; first++) {
      for (var second = first + 1; second < teamIds.length; second++) {
        final pair = [teamIds[first], teamIds[second]]..sort();
        expect(pairCounts['${pair[0]}-${pair[1]}'], rounds);
      }
    }

    for (final slot in schedule.slots) {
      final ids = <int>{};
      for (final match in slot.matches) {
        expect(ids.add(match.teamA), isTrue);
        expect(ids.add(match.teamB), isTrue);
      }
      expect(slot.matches.length, lessThanOrEqualTo(fields));
    }

    final matchCounts = <int, int>{
      for (final id in teamIds) id: 0,
    };
    for (final match in allMatches) {
      matchCounts[match.teamA] = matchCounts[match.teamA]! + 1;
      matchCounts[match.teamB] = matchCounts[match.teamB]! + 1;
    }
    final countSpread = matchCounts.values.reduce(max) -
        matchCounts.values.reduce(min);
    expect(countSpread, teamIds.length.isOdd ? lessThanOrEqualTo(1) : 0);

    if (fields == 1 && teamIds.length >= 5) {
      for (var slot = 1; slot < schedule.slots.length; slot++) {
        final previous = schedule.slots[slot - 1].teamIdsInSlot;
        final current = schedule.slots[slot].teamIdsInSlot;
        for (final teamId in previous) {
          expect(current.contains(teamId), isFalse);
        }
      }
    }
  }

  test('generates 1-3 rounds for 2-6 teams', () {
    for (var count = 2; count <= 6; count++) {
      for (var rounds = 1; rounds <= 3; rounds++) {
        verify(
          List.generate(count, (index) => index + 1),
          rounds,
          1,
        );
      }
    }
  });

  test('uses multiple fields without duplicate teams in a slot', () {
    final schedule = ScheduleGenerator(random: Random(7)).generate(
      [1, 2, 3, 4, 5, 6],
      const ScheduleSettings(rounds: 2, fieldCount: 3),
    );
    for (final slot in schedule.slots) {
      final ids = slot.matches.expand((match) => [match.teamA, match.teamB]);
      expect(ids.toSet().length, ids.length);
    }
  });

  test('is deterministic with a given seed', () {
    final first = ScheduleGenerator(random: Random(123), restarts: 3, iterations: 100)
        .generate(
      [1, 2, 3, 4],
      const ScheduleSettings(rounds: 2, fieldCount: 1),
    );
    final second =
        ScheduleGenerator(random: Random(123), restarts: 3, iterations: 100)
            .generate(
      [1, 2, 3, 4],
      const ScheduleSettings(rounds: 2, fieldCount: 1),
    );
    expect(
      first.slots
          .map((slot) => slot.matches
              .map((match) => '${match.teamA}-${match.teamB}')
              .join(','))
          .join('|'),
      second.slots
          .map((slot) => slot.matches
              .map((match) => '${match.teamA}-${match.teamB}')
              .join(','))
          .join('|'),
    );
  });

  test('rejects fewer than two teams', () {
    expect(
      () => ScheduleGenerator().generate(
        [1],
        const ScheduleSettings(),
      ),
      throwsArgumentError,
    );
  });
}
