import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/settings_keys.dart';
import '../models/saved_schedule.dart';
import 'schedule_name_validator.dart';

abstract interface class SavedScheduleRepository {
  Future<List<SavedSchedule>> list();
  Future<SavedSchedule?> get(String id);
  Future<SavedSchedule> save(SavedSchedule schedule);
  Future<void> delete(String id);
  Future<SavedSchedule> rename(String id, String name);

  bool get hasCorruptRecords;
  bool get hasNewerSchema;
}

class SavedScheduleStorageException implements Exception {
  const SavedScheduleStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SavedScheduleLimitException extends SavedScheduleStorageException {
  const SavedScheduleLimitException()
    : super('A maximum of 50 schedules can be saved.');
}

class InvalidScheduleNameException extends SavedScheduleStorageException {
  const InvalidScheduleNameException(this.error)
    : super('Invalid saved schedule name: $error');

  final ScheduleNameError error;
}

class SharedPreferencesSavedScheduleRepository
    implements SavedScheduleRepository {
  SharedPreferencesSavedScheduleRepository({
    Future<SharedPreferences> Function()? preferencesLoader,
    DateTime Function()? clock,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance,
       _clock = clock ?? DateTime.now;

  static const storageKey = savedSchedulesKey;
  static const currentSchemaVersion = 2;
  static const maxSchedules = 50;

  final Future<SharedPreferences> Function() _preferencesLoader;
  final DateTime Function() _clock;
  bool _hasCorruptRecords = false;
  bool _hasNewerSchema = false;
  bool _hasNewerRootSchema = false;
  bool _documentUnreadable = false;
  Future<void> _queue = Future<void>.value();
  String? _cachedRaw;
  _SavedSchedulesDocument? _cachedDocument;

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  @override
  bool get hasCorruptRecords => _hasCorruptRecords;

  @override
  bool get hasNewerSchema => _hasNewerSchema;

  @override
  Future<List<SavedSchedule>> list() async {
    final document = await _readDocument();
    final schedules = document.schedules
      ..sort((first, second) => second.updatedAt.compareTo(first.updatedAt));
    return List.unmodifiable(schedules);
  }

  @override
  Future<SavedSchedule?> get(String id) async {
    final document = await _readDocument();
    for (final schedule in document.schedules) {
      if (schedule.id == id) return schedule;
    }
    return null;
  }

  @override
  Future<SavedSchedule> save(SavedSchedule schedule) =>
      _enqueue(() => _save(schedule));

  Future<SavedSchedule> _save(SavedSchedule schedule) async {
    final document = await _readDocument();
    _ensureWritable();

    final sameIdEntry = document.rawEntries.indexWhere(
      (entry) => entry is Map && entry['id'] == schedule.id,
    );
    if (sameIdEntry >= 0 &&
        !document.schedules.any((saved) => saved.id == schedule.id)) {
      throw const SavedScheduleStorageException(
        'Cannot overwrite an unsupported saved schedule.',
      );
    }

    final validation = const ScheduleNameValidator().validate(
      schedule.name,
      existingNames: document.schedules
          .where((saved) => saved.id != schedule.id)
          .map((saved) => saved.name),
    );
    if (!validation.isValid) {
      throw InvalidScheduleNameException(validation.error!);
    }

    if (sameIdEntry < 0 && document.rawEntries.length >= maxSchedules) {
      throw const SavedScheduleLimitException();
    }

    final existing = document.schedules
        .where((saved) => saved.id == schedule.id)
        .firstOrNull;
    final saved = SavedSchedule(
      id: schedule.id,
      name: validation.name,
      createdAt: existing?.createdAt ?? schedule.createdAt,
      updatedAt: _clock(),
      settings: schedule.settings,
      teams: schedule.teams,
      matches: schedule.matches,
      schemaVersion: SavedSchedule.currentSchemaVersion,
    );
    if (sameIdEntry < 0) {
      document.rawEntries.add(saved.toJson());
    } else {
      document.rawEntries[sameIdEntry] = saved.toJson();
    }
    final schedules = [
      for (final entry in document.schedules)
        if (entry.id != saved.id) entry,
      saved,
    ];
    await _writeDocument(document.rawEntries, schedules);
    return saved;
  }

  @override
  Future<void> delete(String id) => _enqueue(() => _delete(id));

  Future<void> _delete(String id) async {
    final document = await _readDocument();
    _ensureWritable();
    final index = document.rawEntries.indexWhere(
      (entry) => entry is Map && entry['id'] == id,
    );
    if (index < 0 || !document.schedules.any((schedule) => schedule.id == id)) {
      throw const SavedScheduleStorageException('Saved schedule not found.');
    }
    document.rawEntries.removeAt(index);
    final schedules = [
      for (final schedule in document.schedules)
        if (schedule.id != id) schedule,
    ];
    await _writeDocument(document.rawEntries, schedules);
  }

  @override
  Future<SavedSchedule> rename(String id, String name) => _enqueue(() async {
    final schedule = await get(id);
    if (schedule == null) {
      throw const SavedScheduleStorageException('Saved schedule not found.');
    }
    return _save(schedule.copyWith(name: name));
  });

  Future<_SavedSchedulesDocument> _readDocument() async {
    _hasCorruptRecords = false;
    _hasNewerSchema = false;
    _hasNewerRootSchema = false;
    _documentUnreadable = false;
    final preferences = await _loadPreferences();
    String? rawValue;
    try {
      rawValue = preferences.getString(storageKey);
    } catch (error) {
      developer.log(
        'Unable to read saved schedules preference: $error',
        name: 'draftly.saved_schedules',
      );
      _hasCorruptRecords = true;
      _documentUnreadable = true;
      return _SavedSchedulesDocument.empty();
    }
    if (rawValue == null) {
      _cachedRaw = null;
      _cachedDocument = null;
      return _SavedSchedulesDocument.empty();
    }
    final cached = _cachedDocument;
    if (cached != null && _cachedRaw == rawValue) {
      _hasCorruptRecords = cached.hasCorruptRecords;
      _hasNewerSchema = cached.hasNewerSchema;
      _hasNewerRootSchema = cached.newerRootSchema;
      _documentUnreadable = cached.documentUnreadable;
      return _SavedSchedulesDocument(
        rawEntries: List<dynamic>.of(cached.rawEntries),
        schedules: List<SavedSchedule>.of(cached.schedules),
      );
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(rawValue);
    } on FormatException catch (error) {
      developer.log(
        'Unable to decode saved schedules JSON: $error',
        name: 'draftly.saved_schedules',
      );
      _hasCorruptRecords = true;
      _documentUnreadable = true;
      return _SavedSchedulesDocument.empty();
    }
    if (decoded is! Map) {
      developer.log(
        'Saved schedules JSON root is not an object.',
        name: 'draftly.saved_schedules',
      );
      _hasCorruptRecords = true;
      _documentUnreadable = true;
      return _SavedSchedulesDocument.empty();
    }
    final rawVersion = decoded['schemaVersion'];
    final version = rawVersion is int ? rawVersion : 0;
    if (version > currentSchemaVersion) {
      _hasNewerSchema = true;
      _hasNewerRootSchema = true;
      return _SavedSchedulesDocument.empty();
    }
    final rawSchedules = decoded['schedules'];
    if (rawSchedules is! List) {
      developer.log(
        'Saved schedules JSON does not contain a schedules list.',
        name: 'draftly.saved_schedules',
      );
      _hasCorruptRecords = true;
      _documentUnreadable = true;
      return _SavedSchedulesDocument.empty();
    }

    final rawEntries = List<dynamic>.of(rawSchedules);
    final schedules = <SavedSchedule>[];
    for (final entry in rawEntries) {
      if (entry is! Map) {
        _hasCorruptRecords = true;
        developer.log(
          'Skipping malformed saved schedule entry.',
          name: 'draftly.saved_schedules',
        );
        continue;
      }
      final entryVersion = entry['schemaVersion'];
      if (entryVersion is int &&
          entryVersion > SavedSchedule.currentSchemaVersion) {
        _hasNewerSchema = true;
        continue;
      }
      try {
        schedules.add(SavedSchedule.fromJson(Map<String, Object?>.from(entry)));
      } on FormatException catch (error) {
        _hasCorruptRecords = true;
        developer.log(
          'Skipping damaged saved schedule entry: $error',
          name: 'draftly.saved_schedules',
        );
      } on TypeError catch (error) {
        _hasCorruptRecords = true;
        developer.log(
          'Skipping damaged saved schedule entry: $error',
          name: 'draftly.saved_schedules',
        );
      } catch (error) {
        _hasCorruptRecords = true;
        developer.log(
          'Skipping damaged saved schedule entry: $error',
          name: 'draftly.saved_schedules',
        );
      }
    }
    final document = _SavedSchedulesDocument(
      rawEntries: rawEntries,
      schedules: schedules,
      hasCorruptRecords: _hasCorruptRecords,
      hasNewerSchema: _hasNewerSchema,
      newerRootSchema: _hasNewerRootSchema,
      documentUnreadable: _documentUnreadable,
    );
    _cachedRaw = rawValue;
    _cachedDocument = document;
    return _SavedSchedulesDocument(
      rawEntries: List<dynamic>.of(document.rawEntries),
      schedules: List<SavedSchedule>.of(document.schedules),
      hasCorruptRecords: document.hasCorruptRecords,
      hasNewerSchema: document.hasNewerSchema,
      newerRootSchema: document.newerRootSchema,
      documentUnreadable: document.documentUnreadable,
    );
  }

  Future<SharedPreferences> _loadPreferences() async {
    try {
      return await _preferencesLoader();
    } catch (error) {
      throw SavedScheduleStorageException(
        'Unable to access saved schedules: $error',
      );
    }
  }

  void _ensureWritable() {
    if (_hasNewerRootSchema) {
      throw const SavedScheduleStorageException(
        'Saved schedules were written by a newer app version.',
      );
    }
    if (_documentUnreadable) {
      throw const SavedScheduleStorageException(
        'Saved schedule data could not be read and was left untouched.',
      );
    }
  }

  Future<void> _writeDocument(
    List<dynamic> entries,
    List<SavedSchedule> schedules,
  ) async {
    final preferences = await _loadPreferences();
    final encoded = jsonEncode({
      'schemaVersion': currentSchemaVersion,
      'schedules': entries,
    });
    try {
      final success = await preferences.setString(storageKey, encoded);
      if (!success) {
        throw const SavedScheduleStorageException(
          'Unable to write saved schedules.',
        );
      }
      _cachedRaw = encoded;
      _cachedDocument = _SavedSchedulesDocument(
        rawEntries: List<dynamic>.of(entries),
        schedules: List<SavedSchedule>.of(schedules),
      );
    } on SavedScheduleStorageException {
      rethrow;
    } catch (error) {
      throw SavedScheduleStorageException(
        'Unable to write saved schedules: $error',
      );
    }
  }
}

class _SavedSchedulesDocument {
  _SavedSchedulesDocument({
    required this.rawEntries,
    required this.schedules,
    this.hasCorruptRecords = false,
    this.hasNewerSchema = false,
    this.newerRootSchema = false,
    this.documentUnreadable = false,
  });

  factory _SavedSchedulesDocument.empty() =>
      _SavedSchedulesDocument(rawEntries: [], schedules: []);

  final List<dynamic> rawEntries;
  final List<SavedSchedule> schedules;
  final bool hasCorruptRecords;
  final bool hasNewerSchema;
  final bool newerRootSchema;
  final bool documentUnreadable;
}

extension<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }
}
