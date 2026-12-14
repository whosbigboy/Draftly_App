import '../models/tier_list_document.dart';
import 'tiers_file_parser.dart';

enum TierListTemplate { fiveTiers, empty }

class TierListValidationException implements Exception {
  const TierListValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class TierListOperations {
  TierListOperations({String Function(String prefix)? idFactory})
    : _idFactory = idFactory ?? _defaultId;

  final String Function(String prefix) _idFactory;

  static const defaultTierColors = [
    '#F2545B',
    '#F79A3E',
    '#E8CF4A',
    '#86C56B',
    '#4FA8C7',
    '#7957C8',
    '#E85D9E',
    '#38B7A5',
    '#7C8795',
    '#C0C7D1',
    '#A45D3D',
    '#6574CD',
    '#D6A5E8',
    '#81C784',
    '#FFD166',
    '#EF476F',
  ];

  TierListDocument create({
    required String title,
    required TierListTemplate template,
    DateTime? now,
  }) {
    final date = now ?? DateTime.now();
    final id = _idFactory('list');
    final tiers = template == TierListTemplate.fiveTiers
        ? [
            for (var index = 0; index < 5; index++)
              TierDefinition(
                id: _idFactory('tier'),
                label: '${index + 1}',
                colorHex: defaultTierColors[index],
                height: 64,
                itemIds: const [],
              ),
          ]
        : <TierDefinition>[];
    return TierListDocument(
      id: id,
      title: _validateTitle(title, maxLength: 40),
      createdAt: date,
      updatedAt: date,
      tiers: tiers,
      items: const {},
      view: TiersFileParser.defaultView,
    );
  }

  TierListDocument addTier(
    TierListDocument document, {
    String label = 'Tier',
    String colorHex = '#808080',
    int? index,
  }) {
    if (document.tiers.length >= TierListDocument.maxTiers) {
      throw const TierListValidationException('Tier limit reached.');
    }
    final tier = TierDefinition(
      id: _idFactory('tier'),
      label: _validateTitle(label, maxLength: 24),
      colorHex: validateColor(colorHex),
      height: 64,
      itemIds: const [],
    );
    final tiers = List<TierDefinition>.of(document.tiers);
    tiers.insert((index ?? tiers.length).clamp(0, tiers.length), tier);
    return _touch(document, tiers: tiers);
  }

  TierListDocument updateTier(
    TierListDocument document,
    String tierId, {
    String? label,
    String? colorHex,
  }) {
    final tiers = document.tiers.map((tier) {
      if (tier.id != tierId) return tier;
      return tier.copyWith(
        label: label == null ? null : _validateTitle(label, maxLength: 24),
        colorHex: colorHex == null ? null : validateColor(colorHex),
      );
    }).toList();
    _requireTier(document, tierId);
    return _touch(document, tiers: tiers);
  }

  TierListDocument moveTier(
    TierListDocument document,
    String tierId,
    int targetIndex,
  ) {
    final tiers = List<TierDefinition>.of(document.tiers);
    final currentIndex = tiers.indexWhere((tier) => tier.id == tierId);
    if (currentIndex < 0) {
      throw const TierListValidationException('Tier not found.');
    }
    final tier = tiers.removeAt(currentIndex);
    tiers.insert(targetIndex.clamp(0, tiers.length), tier);
    return _touch(document, tiers: tiers);
  }

  TierListDocument clearTier(TierListDocument document, String tierId) {
    _requireTier(document, tierId);
    final tier = document.tiers.firstWhere((tier) => tier.id == tierId);
    return _touch(
      document,
      tiers: [
        for (final item in document.tiers)
          if (item.id == tierId) item.copyWith(itemIds: const []) else item,
      ],
      pool: [...document.pool, ...tier.itemIds],
    );
  }

  TierListDocument deleteTier(TierListDocument document, String tierId) {
    _requireTier(document, tierId);
    final removed = document.tiers.firstWhere((tier) => tier.id == tierId);
    return _touch(
      document,
      tiers: document.tiers.where((tier) => tier.id != tierId).toList(),
      pool: [...document.pool, ...removed.itemIds],
    );
  }

  TierListDocument addItems(
    TierListDocument document,
    String multilineText, {
    List<String>? ids,
  }) {
    final names = multilineText
        .split(RegExp(r'\r?\n'))
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
    if (names.any((name) => name.runes.length > 30)) {
      throw const TierListValidationException(
        'Each item must contain 1 to 30 characters.',
      );
    }
    if (names.length + document.items.length > TierListDocument.maxItems) {
      throw const TierListValidationException('Item limit reached.');
    }
    if (ids != null && ids.length != names.length) {
      throw const TierListValidationException('The item ID count is invalid.');
    }
    final items = Map<String, TierItem>.of(document.items);
    final newIds = <String>[];
    for (var index = 0; index < names.length; index++) {
      final id = ids?[index] ?? _idFactory('item');
      if (items.containsKey(id)) {
        throw const TierListValidationException('Duplicate item ID.');
      }
      items[id] = TierItem(id: id, text: names[index]);
      newIds.add(id);
    }
    return _touch(document, items: items, pool: [...document.pool, ...newIds]);
  }

  TierListDocument editItem(
    TierListDocument document,
    String itemId,
    String text,
  ) {
    final normalized = text.trim();
    if (normalized.isEmpty || normalized.runes.length > 30) {
      throw const TierListValidationException(
        'Each item must contain 1 to 30 characters.',
      );
    }
    final item = document.items[itemId];
    if (item == null) {
      throw const TierListValidationException('Item not found.');
    }
    return _touch(
      document,
      items: {
        ...document.items,
        itemId: item.copyWith(text: normalized),
      },
    );
  }

  TierListDocument deleteItem(TierListDocument document, String itemId) {
    if (!document.items.containsKey(itemId)) {
      throw const TierListValidationException('Item not found.');
    }
    final items = Map<String, TierItem>.of(document.items)..remove(itemId);
    return _touch(
      document,
      items: items,
      pool: document.pool.where((id) => id != itemId).toList(),
      tiers: [
        for (final tier in document.tiers)
          tier.copyWith(
            itemIds: tier.itemIds.where((id) => id != itemId).toList(),
          ),
      ],
    );
  }

  TierListDocument moveItem(
    TierListDocument document,
    String itemId, {
    String? targetTierId,
    int? targetIndex,
  }) {
    if (!document.items.containsKey(itemId)) {
      throw const TierListValidationException('Item not found.');
    }
    if (targetTierId != null) _requireTier(document, targetTierId);
    final tiers = [
      for (final tier in document.tiers)
        tier.copyWith(
          itemIds: tier.itemIds.where((id) => id != itemId).toList(),
        ),
    ];
    final pool = document.pool.where((id) => id != itemId).toList();
    final destination = targetTierId == null
        ? pool
        : tiers.firstWhere((tier) => tier.id == targetTierId).itemIds.toList();
    final insertIndex = (targetIndex ?? destination.length).clamp(
      0,
      destination.length,
    );
    destination.insert(insertIndex, itemId);
    if (targetTierId != null) {
      final tierIndex = tiers.indexWhere((tier) => tier.id == targetTierId);
      tiers[tierIndex] = tiers[tierIndex].copyWith(itemIds: destination);
    }
    return _touch(document, tiers: tiers, pool: pool);
  }

  TierListDocument rename(TierListDocument document, String title) =>
      _touch(document, title: _validateTitle(title, maxLength: 40));

  TierListDocument setColumns(TierListDocument document, int columns) {
    if (columns < 3 || columns > 8) {
      throw const TierListValidationException('Columns must be from 3 to 8.');
    }
    return _touch(document, view: {...document.view, 'columns': columns});
  }

  String validateColor(String input) {
    final color = input.trim().toUpperCase();
    if (!RegExp(r'^#[0-9A-F]{6}$').hasMatch(color)) {
      throw const TierListValidationException(
        'Color must use the #RRGGBB format.',
      );
    }
    return color;
  }

  String _validateTitle(String input, {required int maxLength}) {
    final value = input.trim();
    if (value.isEmpty || value.runes.length > maxLength) {
      throw TierListValidationException(
        'Text must contain 1 to $maxLength characters.',
      );
    }
    return value;
  }

  void _requireTier(TierListDocument document, String id) {
    if (!document.tiers.any((tier) => tier.id == id)) {
      throw const TierListValidationException('Tier not found.');
    }
  }

  TierListDocument _touch(
    TierListDocument document, {
    String? title,
    List<TierDefinition>? tiers,
    Map<String, TierItem>? items,
    List<String>? pool,
    Map<String, Object?>? view,
  }) => document.copyWith(
    title: title,
    updatedAt: DateTime.now(),
    tiers: tiers,
    items: items,
    pool: pool,
    view: view,
  );

  static String _defaultId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

  static int _idCounter = 0;
}

class TierListEditorHistory {
  TierListEditorHistory({
    required this.document,
    List<TierListDocument> undoStack = const [],
    List<TierListDocument> redoStack = const [],
  }) : undoStack = List.unmodifiable(undoStack),
       redoStack = List.unmodifiable(redoStack);

  static const maxSteps = 50;

  final TierListDocument document;
  final List<TierListDocument> undoStack;
  final List<TierListDocument> redoStack;

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  TierListEditorHistory record(TierListDocument next) {
    final history = [...undoStack, document];
    if (history.length > maxSteps) history.removeAt(0);
    return TierListEditorHistory(
      document: next,
      undoStack: history,
      redoStack: const [],
    );
  }

  TierListEditorHistory undo() {
    if (!canUndo) return this;
    return TierListEditorHistory(
      document: undoStack.last,
      undoStack: undoStack.sublist(0, undoStack.length - 1),
      redoStack: [...redoStack, document],
    );
  }

  TierListEditorHistory redo() {
    if (!canRedo) return this;
    return TierListEditorHistory(
      document: redoStack.last,
      undoStack: [...undoStack, document],
      redoStack: redoStack.sublist(0, redoStack.length - 1),
    );
  }
}
