import 'package:draftly_app/models/tier_list_document.dart';
import 'package:draftly_app/services/tier_list_operations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final operations = TierListOperations(
    idFactory: (prefix) => '$prefix-${_nextId++}',
  );
  late TierListDocument document;

  setUp(() {
    _nextId = 0;
    document = operations.create(
      title: 'League',
      template: TierListTemplate.fiveTiers,
      now: DateTime.utc(2026),
    );
  });

  test('creates templates with the provided five sample colors', () {
    expect(document.tiers.map((tier) => tier.label), ['1', '2', '3', '4', '5']);
    expect(
      document.tiers.map((tier) => tier.colorHex),
      TierListOperations.defaultTierColors.take(5),
    );
    expect(document.view['columns'], 5);
    expect(document.items, isEmpty);
    expect(
      operations.create(title: 'Blank', template: TierListTemplate.empty).tiers,
      isEmpty,
    );
  });

  test('adds tiers, edits, moves, clears and deletes tiers', () {
    final withTier = operations.addTier(
      document,
      label: 'Cheerleaders',
      colorHex: '#B1D7E5',
      index: 1,
    );
    final newTier = withTier.tiers[1];
    expect(newTier.label, 'Cheerleaders');
    final changed = operations.updateTier(
      withTier,
      newTier.id,
      label: 'Девушки ✨',
      colorHex: '#abcdef',
    );
    expect(changed.tiers[1].label, 'Девушки ✨');
    expect(changed.tiers[1].colorHex, '#ABCDEF');
    final moved = operations.moveTier(changed, newTier.id, 5);
    expect(moved.tiers.last.id, newTier.id);

    final populated = operations.addItems(moved, 'A\nB', ids: ['a', 'b']);
    final assigned = operations.moveItem(
      populated,
      'a',
      targetTierId: newTier.id,
    );
    final cleared = operations.clearTier(assigned, newTier.id);
    expect(
      cleared.tiers.firstWhere((tier) => tier.id == newTier.id).itemIds,
      isEmpty,
    );
    expect(cleared.pool, contains('a'));
    final reassign = operations.moveItem(
      cleared,
      'a',
      targetTierId: newTier.id,
    );
    final deleted = operations.deleteTier(reassign, newTier.id);
    expect(deleted.tiers.any((tier) => tier.id == newTier.id), isFalse);
    expect(deleted.pool, contains('a'));
  });

  test('adds multiple items, edits and deletes them and moves by position', () {
    final withItems = operations.addItems(
      document,
      '  Alice  \nБоб 🏆\n\n',
      ids: ['alice', 'bob'],
    );
    expect(withItems.pool, ['alice', 'bob']);
    expect(withItems.items['alice']!.text, 'Alice');

    final edited = operations.editItem(withItems, 'alice', ' Alice new ');
    expect(edited.items['alice']!.text, 'Alice new');
    final tierId = edited.tiers.first.id;
    final firstMove = operations.moveItem(edited, 'bob', targetTierId: tierId);
    final secondMove = operations.moveItem(
      firstMove,
      'alice',
      targetTierId: tierId,
      targetIndex: 0,
    );
    expect(secondMove.tiers.first.itemIds, ['alice', 'bob']);
    final backToPool = operations.moveItem(
      secondMove,
      'alice',
      targetTierId: null,
    );
    expect(backToPool.pool, ['alice']);
    expect(backToPool.tiers.first.itemIds, ['bob']);
    final deleted = operations.deleteItem(backToPool, 'bob');
    expect(deleted.items.keys, ['alice']);
    expect(deleted.tiers.first.itemIds, isEmpty);
  });

  test('validates names, colors, columns and 12/200 limits', () {
    expect(
      () => operations.addTier(document, label: ' '),
      throwsA(isA<TierListValidationException>()),
    );
    expect(
      () => operations.addTier(document, colorHex: 'blue'),
      throwsA(isA<TierListValidationException>()),
    );
    expect(
      () => operations.setColumns(document, 9),
      throwsA(isA<TierListValidationException>()),
    );
    expect(
      () => operations.addItems(document, 'x' * 31),
      throwsA(isA<TierListValidationException>()),
    );
    var full = document;
    for (var index = 5; index < TierListDocument.maxTiers; index++) {
      full = operations.addTier(full);
    }
    expect(
      () => operations.addTier(full),
      throwsA(isA<TierListValidationException>()),
    );
    final items = operations.addItems(
      document,
      List.generate(200, (index) => 'P$index').join('\n'),
      ids: List.generate(200, (index) => 'p$index'),
    );
    expect(
      () => operations.addItems(items, 'Extra'),
      throwsA(isA<TierListValidationException>()),
    );
  });

  test('rename and bounded undo/redo history', () {
    final renamed = operations.rename(document, '  New name  ');
    var history = TierListEditorHistory(document: document).record(renamed);
    expect(history.document.title, 'New name');
    expect(history.canUndo, isTrue);
    history = history.undo();
    expect(history.document.title, 'League');
    expect(history.canRedo, isTrue);
    history = history.redo();
    expect(history.document.title, 'New name');

    for (var index = 0; index < 60; index++) {
      history = history.record(
        operations.rename(history.document, 'List $index'),
      );
    }
    expect(history.undoStack, hasLength(TierListEditorHistory.maxSteps));
  });
}

int _nextId = 0;
