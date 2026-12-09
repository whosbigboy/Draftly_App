import 'dart:convert';

import 'package:draftly_app/models/match.dart';
import 'package:draftly_app/models/player.dart';
import 'package:draftly_app/models/saved_schedule.dart';
import 'package:draftly_app/models/schedule_settings.dart';
import 'package:draftly_app/models/team.dart';
import 'package:draftly_app/models/team_color.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'round-trips saved schedule data without losing roster or match data',
    () {
      final original = _schedule();

      final decoded = SavedSchedule.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, Object?>,
      );

      expect(decoded.id, original.id);
      expect(decoded.name, original.name);
      expect(decoded.createdAt, original.createdAt);
      expect(decoded.updatedAt, original.updatedAt);
      expect(decoded.settings.rounds, 3);
      expect(decoded.settings.fieldCount, 2);
      expect(decoded.teams.map((team) => team.id), [10, 20]);
      expect(decoded.teams.first.color.id, 'green');
      expect(decoded.teams.first.players.first.name, 'A');
      expect(decoded.teams.first.players.first.tier, 3);
      expect(
        decoded.teams.first.players.first.id,
        original.teams.first.playerIdAt(0),
      );
      expect(decoded.matches.map((entry) => entry.fieldNumber), [1, 2]);
      expect(decoded.matches.first.match.scoreA, 4);
      expect(decoded.matches.first.match.scoreB, 2);
      expect(decoded.matches.first.match.goals, hasLength(6));
      expect(decoded.matches.first.match.isPlayed, isTrue);
      expect(
        decoded.matches.first.match.goals.first.scorerPlayerId,
        'player-a',
      );
      expect(
        decoded.matches.first.match.goals.first.assistantPlayerId,
        'player-b',
      );
      expect(decoded.matches.first.match.goals[1].isOwnGoal, isTrue);
      expect(decoded.matches.last.match.scoreA, 0);
      expect(decoded.matches.last.match.scoreB, 0);
      expect(decoded.matches.last.match.isPlayed, isFalse);

      final serializedMatch =
          ((original.toJson()['matches'] as List).first as Map)['match'] as Map;
      expect(serializedMatch.containsKey('scoreA'), isFalse);
      expect(serializedMatch.containsKey('scoreB'), isFalse);
      expect(serializedMatch['isPlayed'], isTrue);
      final serializedGoal = (serializedMatch['goals'] as List).first as Map;
      expect(serializedGoal['assistPlayerId'], 'player-b');
      expect(serializedGoal.containsKey('assistantPlayerId'), isFalse);

      final schedule = decoded.toSchedule();
      expect(schedule.slots.first.matches.length, 2);
      expect(schedule.slots.first.matches.last.teamA, 20);
    },
  );

  test('migrates records without a schemaVersion as version zero', () {
    final json = _schedule().toJson()..remove('schemaVersion');

    final decoded = SavedSchedule.fromJson(json);

    expect(decoded.schemaVersion, SavedSchedule.currentSchemaVersion);
  });

  test('loads legacy match JSON with no goal events', () {
    final json = _schedule().toJson();
    json['schemaVersion'] = 1;
    final matches = json['matches'] as List<Map<String, Object?>>;
    final match = matches.first['match'] as Map<String, Object?>;
    match['scoreA'] = 4;
    match['scoreB'] = 2;
    match.remove('isPlayed');
    match.remove('goals');

    final decoded = SavedSchedule.fromJson(json);

    expect(decoded.matches.first.match.scoreA, 4);
    expect(decoded.matches.first.match.scoreB, 2);
    expect(decoded.matches.first.match.goals, hasLength(6));
    expect(decoded.matches.first.match.isPlayed, isTrue);
    expect(decoded.matches.first.match.toJson().containsKey('scoreA'), isFalse);
  });

  test('unplayed legacy score is migrated to goals without marking played', () {
    final json = _schedule().toJson();
    json['schemaVersion'] = 1;
    final matches = json['matches'] as List<Map<String, Object?>>;
    final match = matches.last['match'] as Map<String, Object?>;
    match
      ..remove('isPlayed')
      ..remove('goals')
      ..['scoreA'] = 2
      ..['scoreB'] = null;

    final decoded = SavedSchedule.fromJson(json).matches.last.match;

    expect((decoded.scoreA, decoded.scoreB), (2, 0));
    expect(decoded.isPlayed, isFalse);
    expect(decoded.goals, hasLength(2));
  });
}

SavedSchedule _schedule({
  String id = 'schedule-1',
  String name = 'Friendly',
  DateTime? createdAt,
  DateTime? updatedAt,
}) {
  final created = createdAt ?? DateTime.utc(2026, 11, 28, 18, 30);
  return SavedSchedule(
    id: id,
    name: name,
    createdAt: created,
    updatedAt: updatedAt ?? created,
    settings: const ScheduleSettings(rounds: 3, fieldCount: 2),
    teams: const [
      Team(
        id: 10,
        number: 1,
        name: 'North',
        color: TeamColor.green,
        players: [
          Player(name: 'A', tier: 3),
          Player(name: 'B'),
        ],
      ),
      Team(
        id: 20,
        number: 2,
        name: 'South',
        color: TeamColor.purple,
        players: [Player(name: 'C', tier: 1)],
      ),
    ],
    matches: const [
      SavedMatch(
        slotNumber: 1,
        fieldNumber: 1,
        match: Match(
          id: 5,
          teamA: 10,
          teamB: 20,
          isPlayed: true,
          goals: [
            MatchGoal(
              teamId: 10,
              scorerPlayerId: 'player-a',
              assistantPlayerId: 'player-b',
              order: 1,
            ),
            MatchGoal(teamId: 20, isOwnGoal: true, order: 2),
            MatchGoal(teamId: 10, order: 3),
            MatchGoal(teamId: 10, order: 4),
            MatchGoal(teamId: 10, order: 5),
            MatchGoal(teamId: 20, order: 6),
          ],
        ),
      ),
      SavedMatch(
        slotNumber: 1,
        fieldNumber: 2,
        match: Match(id: 6, teamA: 20, teamB: 10),
      ),
    ],
  );
}
