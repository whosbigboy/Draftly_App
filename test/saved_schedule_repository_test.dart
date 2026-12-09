import 'dart:convert';

import 'package:draftly_app/models/saved_schedule.dart';
import 'package:draftly_app/models/schedule_settings.dart';
import 'package:draftly_app/services/saved_schedule_repository.dart';
import 'package:draftly_app/services/schedule_name_validator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('saves, lists, gets, updates, renames, and deletes schedules', () async {
    final repository = SharedPreferencesSavedScheduleRepository(
      clock: () => DateTime.utc(2026, 11, 29),
    );
    final first = _schedule();

    await repository.save(first);
    expect((await repository.get(first.id))?.name, 'Friendly');
    expect((await repository.list()).single.id, first.id);

    final update = first.copyWith(name: 'Updated');
    final saved = await repository.save(update);
    expect(saved.name, 'Updated');
    expect(saved.createdAt, first.createdAt);
    expect(saved.updatedAt, DateTime.utc(2026, 11, 29));
    expect((await repository.list()).length, 1);

    await repository.rename(first.id, 'Renamed');
    expect((await repository.get(first.id))?.name, 'Renamed');
    await repository.delete(first.id);
    expect(await repository.list(), isEmpty);
  });

  test('rejects duplicate names without regard to case', () async {
    final repository = SharedPreferencesSavedScheduleRepository();
    await repository.save(_schedule());

    await expectLater(
      repository.save(_schedule(id: 'schedule-2', name: '  FRIENDLY ')),
      throwsA(
        isA<InvalidScheduleNameException>().having(
          (error) => error.error,
          'error',
          ScheduleNameError.duplicate,
        ),
      ),
    );
  });

  test('enforces the 50 schedule limit', () async {
    final repository = SharedPreferencesSavedScheduleRepository();
    for (var index = 0; index < 50; index++) {
      await repository.save(
        _schedule(id: 'schedule-$index', name: 'Schedule $index'),
      );
    }

    await expectLater(
      repository.save(_schedule(id: 'schedule-50', name: 'Schedule 50')),
      throwsA(isA<SavedScheduleLimitException>()),
    );
    expect((await repository.list()).length, 50);
  });

  test('skips damaged entries and loads other schedules', () async {
    final preferences = await SharedPreferences.getInstance();
    final valid = _schedule();
    await preferences.setString(
      SharedPreferencesSavedScheduleRepository.storageKey,
      jsonEncode({
        'schemaVersion':
            SharedPreferencesSavedScheduleRepository.currentSchemaVersion,
        'schedules': [
          valid.toJson(),
          {'id': 'damaged'},
        ],
      }),
    );
    final repository = SharedPreferencesSavedScheduleRepository();

    final schedules = await repository.list();

    expect(schedules.map((schedule) => schedule.id), [valid.id]);
    expect(repository.hasCorruptRecords, isTrue);
  });

  test(
    'leaves an unreadable document untouched and reports partial loading',
    () async {
      final preferences = await SharedPreferences.getInstance();
      const raw = '{ damaged json';
      await preferences.setString(
        SharedPreferencesSavedScheduleRepository.storageKey,
        raw,
      );
      final repository = SharedPreferencesSavedScheduleRepository();

      expect(await repository.list(), isEmpty);
      expect(repository.hasCorruptRecords, isTrue);
      await expectLater(
        repository.save(_schedule()),
        throwsA(isA<SavedScheduleStorageException>()),
      );
      expect(
        preferences.getString(
          SharedPreferencesSavedScheduleRepository.storageKey,
        ),
        raw,
      );
    },
  );

  test(
    'preserves records from a newer schema while updating known records',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final current = _schedule();
      final futureRecord = {
        'schemaVersion': SavedSchedule.currentSchemaVersion + 1,
        'id': 'future',
        'opaque': 'keep',
      };
      await preferences.setString(
        SharedPreferencesSavedScheduleRepository.storageKey,
        jsonEncode({
          'schemaVersion':
              SharedPreferencesSavedScheduleRepository.currentSchemaVersion,
          'schedules': [current.toJson(), futureRecord],
        }),
      );
      final repository = SharedPreferencesSavedScheduleRepository();
      expect((await repository.list()).single.id, current.id);
      expect(repository.hasNewerSchema, isTrue);

      await repository.save(current.copyWith(name: 'Updated'));

      final stored =
          jsonDecode(
                preferences.getString(
                  SharedPreferencesSavedScheduleRepository.storageKey,
                )!,
              )
              as Map<String, dynamic>;
      expect(stored['schedules'][1], futureRecord);
      expect((await repository.get(current.id))?.name, 'Updated');
    },
  );

  test('does not overwrite a document with a newer root schema', () async {
    final preferences = await SharedPreferences.getInstance();
    const raw = '{"schemaVersion":999,"schedules":[]}';
    await preferences.setString(
      SharedPreferencesSavedScheduleRepository.storageKey,
      raw,
    );
    final repository = SharedPreferencesSavedScheduleRepository();
    expect(await repository.list(), isEmpty);
    expect(repository.hasNewerSchema, isTrue);

    await expectLater(
      repository.save(_schedule()),
      throwsA(isA<SavedScheduleStorageException>()),
    );
    expect(
      preferences.getString(
        SharedPreferencesSavedScheduleRepository.storageKey,
      ),
      raw,
    );
  });

  test(
    'accepts version-zero root data and writes the current schema on mutation',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final legacy = _schedule().toJson()..remove('schemaVersion');
      await preferences.setString(
        SharedPreferencesSavedScheduleRepository.storageKey,
        jsonEncode({
          'schemaVersion': 0,
          'schedules': [legacy],
        }),
      );
      final repository = SharedPreferencesSavedScheduleRepository();

      expect((await repository.list()).single.id, 'schedule-1');
      await repository.save(_schedule().copyWith(name: 'Migrated'));

      final stored =
          jsonDecode(
                preferences.getString(
                  SharedPreferencesSavedScheduleRepository.storageKey,
                )!,
              )
              as Map<String, dynamic>;
      expect(
        stored['schemaVersion'],
        SharedPreferencesSavedScheduleRepository.currentSchemaVersion,
      );
    },
  );
}

SavedSchedule _schedule({String id = 'schedule-1', String name = 'Friendly'}) {
  final created = DateTime.utc(2026, 11, 28, 18, 30);
  return SavedSchedule(
    id: id,
    name: name,
    createdAt: created,
    updatedAt: created,
    settings: const ScheduleSettings(rounds: 1, fieldCount: 1),
    teams: const [],
    matches: const [],
  );
}
