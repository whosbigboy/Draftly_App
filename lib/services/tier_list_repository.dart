import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/settings_keys.dart';
import '../models/tier_list_document.dart';

abstract interface class TierListRepository {
  Future<List<TierListDocument>> list();
  Future<TierListDocument?> get(String id);
  Future<TierListDocument> save(TierListDocument document);
  Future<void> delete(String id);
  Future<TierListDocument> duplicate(String id, {String? title});
  Future<TierListDocument> rename(String id, String title);

  bool get hasCorruptRecords;
  bool get hasNewerSchema;
}

class TierListStorageException implements Exception {
  const TierListStorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

class TierListLimitException extends TierListStorageException {
  const TierListLimitException()
    : super('A maximum of 30 tier lists can be saved.');
}

class SharedPreferencesTierListRepository implements TierListRepository {
  SharedPreferencesTierListRepository({
    Future<SharedPreferences> Function()? preferencesLoader,
    DateTime Function()? clock,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance,
       _clock = clock ?? DateTime.now;

  static const storageKey = tierListsKey;
  static const currentSchemaVersion = 1;
  static const maxTierLists = 30;

  final Future<SharedPreferences> Function() _preferencesLoader;
  final DateTime Function() _clock;
  bool _hasCorruptRecords = false;
  bool _hasNewerSchema = false;
  bool _newerRootSchema = false;
  bool _documentUnreadable = false;
  Future<void> _queue = Future<void>.value();
  String? _cachedRaw;
  _TierListsDocument? _cachedDocument;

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
  Future<List<TierListDocument>> list() async {
    final document = await _readDocument();
    final lists = document.lists
      ..sort((first, second) => second.updatedAt.compareTo(first.updatedAt));
    return List.unmodifiable(lists);
  }

  @override
  Future<TierListDocument?> get(String id) async {
    return (await _readDocument()).lists
        .where((document) => document.id == id)
        .firstOrNull;
  }

  @override
  Future<TierListDocument> save(TierListDocument document) =>
      _enqueue(() => _save(document));

  Future<TierListDocument> _save(TierListDocument document) async {
    final stored = await _readDocument();
    _ensureWritable();
    final rawIndex = stored.rawEntries.indexWhere(
      (entry) => entry is Map && entry['id'] == document.id,
    );
    if (rawIndex >= 0 &&
        !stored.lists.any((entry) => entry.id == document.id)) {
      throw const TierListStorageException(
        'Cannot overwrite an unsupported tier list.',
      );
    }
    if (rawIndex < 0 && stored.rawEntries.length >= maxTierLists) {
      throw const TierListLimitException();
    }
    final old = stored.lists
        .where((entry) => entry.id == document.id)
        .firstOrNull;
    final saved = document.copyWith(
      createdAt: old?.createdAt ?? document.createdAt,
      updatedAt: _clock(),
    );
    if (rawIndex < 0) {
      stored.rawEntries.add(saved.toJson());
    } else {
      stored.rawEntries[rawIndex] = saved.toJson();
    }
    final lists = [
      for (final entry in stored.lists)
        if (entry.id != saved.id) entry,
      saved,
    ];
    await _writeDocument(stored.rawEntries, lists);
    return saved;
  }

  @override
  Future<void> delete(String id) => _enqueue(() => _delete(id));

  Future<void> _delete(String id) async {
    final stored = await _readDocument();
    _ensureWritable();
    final rawIndex = stored.rawEntries.indexWhere(
      (entry) => entry is Map && entry['id'] == id,
    );
    if (rawIndex < 0 || !stored.lists.any((entry) => entry.id == id)) {
      throw const TierListStorageException('Tier list not found.');
    }
    stored.rawEntries.removeAt(rawIndex);
    final lists = [
      for (final document in stored.lists)
        if (document.id != id) document,
    ];
    await _writeDocument(stored.rawEntries, lists);
  }

  @override
  Future<TierListDocument> duplicate(String id, {String? title}) =>
      _enqueue(() => _duplicate(id, title: title));

  Future<TierListDocument> _duplicate(String id, {String? title}) async {
    final original = await get(id);
    if (original == null) {
      throw const TierListStorageException('Tier list not found.');
    }
    final now = _clock();
    final copyId = _newId(now);
    final itemIds = <String, String>{
      for (var index = 0; index < original.items.length; index++)
        original.items.keys.elementAt(index): '$copyId-item-$index',
    };
    final duplicate = original.copyWith(
      id: copyId,
      title: title ?? '${original.title} (copy)',
      createdAt: now,
      updatedAt: now,
      tiers: [
        for (var index = 0; index < original.tiers.length; index++)
          original.tiers[index].copyWith(
            id: '$copyId-tier-$index',
            itemIds: [
              for (final itemId in original.tiers[index].itemIds)
                if (itemIds.containsKey(itemId)) itemIds[itemId]!,
            ],
          ),
      ],
      items: {
        for (final entry in original.items.entries)
          itemIds[entry.key]!: entry.value.copyWith(id: itemIds[entry.key]),
      },
      pool: [
        for (final itemId in original.pool)
          if (itemIds.containsKey(itemId)) itemIds[itemId]!,
      ],
    );
    return _save(duplicate);
  }

  @override
  Future<TierListDocument> rename(String id, String title) =>
      _enqueue(() async {
        final current = await get(id);
        if (current == null) {
          throw const TierListStorageException('Tier list not found.');
        }
        return _save(current.copyWith(title: title));
      });

  Future<_TierListsDocument> _readDocument() async {
    _hasCorruptRecords = false;
    _hasNewerSchema = false;
    _newerRootSchema = false;
    _documentUnreadable = false;
    final preferences = await _preferencesLoader();
    String? raw;
    try {
      raw = preferences.getString(storageKey);
    } catch (error) {
      developer.log('Unable to read tier lists: $error', name: 'draftly.tiers');
      _hasCorruptRecords = true;
      _documentUnreadable = true;
      return _TierListsDocument.empty();
    }
    if (raw == null) {
      _cachedRaw = null;
      _cachedDocument = null;
      return _TierListsDocument.empty();
    }
    final cached = _cachedDocument;
    if (cached != null && _cachedRaw == raw) {
      _hasCorruptRecords = cached.hasCorruptRecords;
      _hasNewerSchema = cached.hasNewerSchema;
      _newerRootSchema = cached.newerRootSchema;
      _documentUnreadable = cached.documentUnreadable;
      return _TierListsDocument(
        rawEntries: List<dynamic>.of(cached.rawEntries),
        lists: List<TierListDocument>.of(cached.lists),
      );
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (error) {
      developer.log(
        'Unable to decode tier lists: $error',
        name: 'draftly.tiers',
      );
      _hasCorruptRecords = true;
      _documentUnreadable = true;
      return _TierListsDocument.empty();
    }
    if (decoded is! Map || decoded['tierLists'] is! List) {
      _hasCorruptRecords = true;
      _documentUnreadable = true;
      return _TierListsDocument.empty();
    }
    final rootVersion = decoded['schemaVersion'];
    if (rootVersion is int && rootVersion > currentSchemaVersion) {
      _hasNewerSchema = true;
      _newerRootSchema = true;
      return _TierListsDocument.empty();
    }
    final rawEntries = List<dynamic>.of(decoded['tierLists'] as List);
    final lists = <TierListDocument>[];
    for (final entry in rawEntries) {
      if (entry is! Map) {
        _hasCorruptRecords = true;
        continue;
      }
      final version = entry['schemaVersion'];
      if (version is int && version > TierListDocument.currentSchemaVersion) {
        _hasNewerSchema = true;
        continue;
      }
      try {
        lists.add(TierListDocument.fromJson(Map<String, Object?>.from(entry)));
      } on FormatException catch (error) {
        developer.log(
          'Skipping malformed tier list: $error',
          name: 'draftly.tiers',
        );
        _hasCorruptRecords = true;
      } on TypeError catch (error) {
        developer.log(
          'Skipping malformed tier list: $error',
          name: 'draftly.tiers',
        );
        _hasCorruptRecords = true;
      }
    }
    final document = _TierListsDocument(
      rawEntries: rawEntries,
      lists: lists,
      hasCorruptRecords: _hasCorruptRecords,
      hasNewerSchema: _hasNewerSchema,
      newerRootSchema: _newerRootSchema,
      documentUnreadable: _documentUnreadable,
    );
    _cachedRaw = raw;
    _cachedDocument = document;
    return _TierListsDocument(
      rawEntries: List<dynamic>.of(rawEntries),
      lists: List<TierListDocument>.of(lists),
    );
  }

  void _ensureWritable() {
    if (_newerRootSchema) {
      throw const TierListStorageException(
        'Tier lists were written by a newer app version.',
      );
    }
    if (_documentUnreadable) {
      throw const TierListStorageException(
        'Tier-list data could not be read and was left untouched.',
      );
    }
  }

  Future<void> _writeDocument(
    List<dynamic> entries,
    List<TierListDocument> lists,
  ) async {
    final preferences = await _preferencesLoader();
    final result = await preferences.setString(
      storageKey,
      jsonEncode({'schemaVersion': currentSchemaVersion, 'tierLists': entries}),
    );
    if (!result) {
      throw const TierListStorageException('Unable to write tier lists.');
    }
    _cachedRaw = jsonEncode({
      'schemaVersion': currentSchemaVersion,
      'tierLists': entries,
    });
    _cachedDocument = _TierListsDocument(
      rawEntries: List<dynamic>.of(entries),
      lists: List<TierListDocument>.of(lists),
    );
  }

  static String _newId(DateTime date) =>
      '${date.microsecondsSinceEpoch}-${date.millisecond}';
}

class _TierListsDocument {
  _TierListsDocument({
    required this.rawEntries,
    required this.lists,
    this.hasCorruptRecords = false,
    this.hasNewerSchema = false,
    this.newerRootSchema = false,
    this.documentUnreadable = false,
  });

  factory _TierListsDocument.empty() =>
      _TierListsDocument(rawEntries: [], lists: []);

  final List<dynamic> rawEntries;
  final List<TierListDocument> lists;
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
