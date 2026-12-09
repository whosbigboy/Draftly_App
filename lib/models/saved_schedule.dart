import 'dart:math';

import 'match.dart';
import 'schedule.dart';
import 'schedule_settings.dart';
import 'schedule_slot.dart';
import 'team.dart';

class SavedMatch {
  const SavedMatch({
    required this.slotNumber,
    required this.fieldNumber,
    required this.match,
  });

  final int slotNumber;
  final int fieldNumber;
  final Match match;

  Map<String, Object?> toJson() => {
    'slotNumber': slotNumber,
    'fieldNumber': fieldNumber,
    'match': match.toJson(),
  };

  factory SavedMatch.fromJson(Map<String, Object?> json) {
    final slotNumber = json['slotNumber'];
    final fieldNumber = json['fieldNumber'];
    final rawMatch = json['match'];
    if (slotNumber is! int || fieldNumber is! int || rawMatch is! Map) {
      throw const FormatException('Invalid saved match data');
    }
    return SavedMatch(
      slotNumber: slotNumber,
      fieldNumber: fieldNumber,
      match: Match.fromJson(Map<String, Object?>.from(rawMatch)),
    );
  }
}

class SavedSchedule {
  const SavedSchedule({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.settings,
    required this.teams,
    required this.matches,
    this.schemaVersion = currentSchemaVersion,
  });

  static const currentSchemaVersion = 2;

  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final ScheduleSettings settings;
  final List<Team> teams;
  final List<SavedMatch> matches;
  final int schemaVersion;

  Schedule toSchedule() {
    final grouped = <int, List<SavedMatch>>{};
    for (final savedMatch in matches) {
      (grouped[savedMatch.slotNumber] ??= []).add(savedMatch);
    }
    final slots = grouped.keys.toList()..sort();
    return Schedule(
      slots: List.unmodifiable([
        for (final slotNumber in slots)
          ScheduleSlot(
            number: slotNumber,
            matches: List<Match>.unmodifiable(
              (grouped[slotNumber]!
                    ..sort((a, b) => a.fieldNumber.compareTo(b.fieldNumber)))
                  .map((savedMatch) => savedMatch.match),
            ),
            teamIdsInSlot: Set.unmodifiable(
              grouped[slotNumber]!.expand(
                (savedMatch) => [
                  savedMatch.match.teamA,
                  savedMatch.match.teamB,
                ],
              ),
            ),
          ),
      ]),
    );
  }

  SavedSchedule copyWith({String? name, DateTime? updatedAt}) {
    return SavedSchedule(
      id: id,
      name: name ?? this.name,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      settings: settings,
      teams: teams,
      matches: matches,
      schemaVersion: schemaVersion,
    );
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'id': id,
    'name': name,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'settings': settings.toJson(),
    'teams': teams.map((team) => team.toJson()).toList(),
    'matches': matches.map((match) => match.toJson()).toList(),
  };

  factory SavedSchedule.fromJson(Map<String, Object?> json) {
    final schemaVersion = json['schemaVersion'] ?? 0;
    final id = json['id'];
    final name = json['name'];
    final createdAt = json['createdAt'];
    final updatedAt = json['updatedAt'];
    final rawSettings = json['settings'];
    final rawTeams = json['teams'];
    final rawMatches = json['matches'];
    if (schemaVersion is! int ||
        schemaVersion > currentSchemaVersion ||
        id is! String ||
        name is! String ||
        createdAt is! String ||
        updatedAt is! String ||
        rawSettings is! Map ||
        rawTeams is! List ||
        rawMatches is! List) {
      throw const FormatException('Invalid or unsupported saved schedule');
    }
    return SavedSchedule(
      id: id,
      name: name,
      createdAt: DateTime.parse(createdAt),
      updatedAt: DateTime.parse(updatedAt),
      settings: ScheduleSettings.fromJson(
        Map<String, Object?>.from(rawSettings),
      ),
      teams: List.unmodifiable(
        rawTeams.map((team) {
          if (team is! Map) {
            throw const FormatException('Invalid saved team data');
          }
          return Team.fromJson(Map<String, Object?>.from(team));
        }),
      ),
      matches: List.unmodifiable(
        rawMatches.map((match) {
          if (match is! Map) {
            throw const FormatException('Invalid saved match data');
          }
          return SavedMatch.fromJson(Map<String, Object?>.from(match));
        }),
      ),
      schemaVersion: currentSchemaVersion,
    );
  }

  static String createId({DateTime? now, Random? random}) {
    final timestamp = (now ?? DateTime.now()).microsecondsSinceEpoch;
    final suffix = (random ?? Random.secure()).nextInt(0x1000000);
    return '$timestamp-${suffix.toRadixString(16).padLeft(6, '0')}';
  }

  static List<SavedMatch> matchesFromSchedule(
    Schedule schedule,
    Map<int, Match> matchesWithScores,
  ) {
    return List.unmodifiable([
      for (final slot in schedule.slots)
        for (var fieldIndex = 0; fieldIndex < slot.matches.length; fieldIndex++)
          SavedMatch(
            slotNumber: slot.number,
            fieldNumber: fieldIndex + 1,
            match:
                matchesWithScores[slot.matches[fieldIndex].id] ??
                slot.matches[fieldIndex],
          ),
    ]);
  }
}
