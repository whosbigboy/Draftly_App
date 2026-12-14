import 'dart:convert';

import 'package:draftly_app/models/tier_list_document.dart';
import 'package:draftly_app/services/tier_list_operations.dart';
import 'package:draftly_app/services/tier_list_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'saves, lists, reads, updates, renames, duplicates and deletes',
    () async {
      final repository = SharedPreferencesTierListRepository(
        clock: () => DateTime.utc(2026, 8, 12),
      );
      final original = _document();
      final firstSave = await repository.save(original);
      expect(firstSave.updatedAt, DateTime.utc(2026, 8, 12));
      expect((await repository.get(original.id))?.title, original.title);
      expect((await repository.list()).single.id, original.id);

      final update = await repository.save(original.copyWith(title: 'Updated'));
      expect(update.title, 'Updated');
      expect(update.createdAt, original.createdAt);
      await repository.rename(original.id, 'Renamed');
      expect((await repository.get(original.id))?.title, 'Renamed');

      final duplicate = await repository.duplicate(original.id, title: 'Copy');
      expect(duplicate.title, 'Copy');
      expect(duplicate.id, isNot(original.id));
      expect(duplicate.tiers.first.id, isNot(original.tiers.first.id));
      expect(duplicate.tiers.first.itemIds.single, isNot('item-1'));
      expect(duplicate.items.values.single.text, 'Player');
      expect((await repository.list()).length, 2);

      await repository.delete(original.id);
      expect(await repository.get(original.id), isNull);
      expect((await repository.list()).single.id, duplicate.id);
    },
  );

  test(
    'skips corrupt entries and preserves records from future schemas',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final valid = _document();
      final future = {
        'schemaVersion': TierListDocument.currentSchemaVersion + 1,
        'id': 'future',
        'opaque': 'keep',
      };
      await preferences.setString(
        SharedPreferencesTierListRepository.storageKey,
        jsonEncode({
          'schemaVersion':
              SharedPreferencesTierListRepository.currentSchemaVersion,
          'tierLists': [
            valid.toJson(),
            {'id': 'broken'},
            future,
          ],
        }),
      );
      final repository = SharedPreferencesTierListRepository();

      expect((await repository.list()).map((entry) => entry.id), [valid.id]);
      expect(repository.hasCorruptRecords, isTrue);
      expect(repository.hasNewerSchema, isTrue);
      await repository.save(valid.copyWith(title: 'Saved'));

      final stored =
          jsonDecode(
                preferences.getString(
                  SharedPreferencesTierListRepository.storageKey,
                )!,
              )
              as Map<String, dynamic>;
      expect(stored['tierLists'][2], future);
      expect((await repository.get(valid.id))?.title, 'Saved');
    },
  );

  test('does not overwrite unreadable data or a newer root schema', () async {
    final preferences = await SharedPreferences.getInstance();
    const raw = '{ damaged';
    await preferences.setString(
      SharedPreferencesTierListRepository.storageKey,
      raw,
    );
    final repository = SharedPreferencesTierListRepository();
    expect(await repository.list(), isEmpty);
    expect(repository.hasCorruptRecords, isTrue);
    await expectLater(
      repository.save(_document()),
      throwsA(isA<TierListStorageException>()),
    );
    expect(
      preferences.getString(SharedPreferencesTierListRepository.storageKey),
      raw,
    );

    const future = '{"schemaVersion":999,"tierLists":[]}';
    await preferences.setString(
      SharedPreferencesTierListRepository.storageKey,
      future,
    );
    expect(await repository.list(), isEmpty);
    expect(repository.hasNewerSchema, isTrue);
    await expectLater(
      repository.delete('missing'),
      throwsA(isA<TierListStorageException>()),
    );
    expect(
      preferences.getString(SharedPreferencesTierListRepository.storageKey),
      future,
    );
  });

  test('enforces the 30 tier-list limit', () async {
    final repository = SharedPreferencesTierListRepository();
    for (var index = 0; index < 30; index++) {
      await repository.save(_document(id: 'list-$index', title: 'List $index'));
    }

    await expectLater(
      repository.save(_document(id: 'list-30', title: 'List 30')),
      throwsA(isA<TierListLimitException>()),
    );
    expect((await repository.list()).length, 30);
  });
}

TierListDocument _document({String id = 'list-1', String title = 'Saved'}) {
  final operations = TierListOperations(idFactory: (prefix) => '$prefix-$id');
  final created = DateTime.utc(2026, 8, 1);
  final document = operations.create(
    title: title,
    template: TierListTemplate.fiveTiers,
    now: created,
  );
  final withItem = operations.addItems(document, 'Player', ids: ['item-1']);
  return operations
      .moveItem(withItem, 'item-1', targetTierId: withItem.tiers.first.id)
      .copyWith(id: id);
}
