import 'dart:collection';

class TierItem {
  const TierItem({
    required this.id,
    required this.text,
    this.source = 'text',
    this.extra = const {},
  });

  final String id;
  final String text;
  final String source;
  final Map<String, Object?> extra;

  TierItem copyWith({
    String? id,
    String? text,
    String? source,
    Map<String, Object?>? extra,
  }) => TierItem(
    id: id ?? this.id,
    text: text ?? this.text,
    source: source ?? this.source,
    extra: Map.unmodifiable(extra ?? this.extra),
  );

  Map<String, Object?> toJson() => {
    ...extra,
    'id': id,
    'text': text,
    'source': source,
  };

  factory TierItem.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final text = json['text'];
    final source = json['source'] ?? 'text';
    if (id is! String || text is! String) {
      throw const FormatException('Invalid tier-list item.');
    }
    if (source is! String) {
      throw const FormatException('Invalid tier-list item source.');
    }
    return TierItem(
      id: id,
      text: text,
      source: source,
      extra: Map.unmodifiable({
        for (final entry in json.entries)
          if (!const {'id', 'text', 'source'}.contains(entry.key))
            entry.key: entry.value,
      }),
    );
  }
}

class TierDefinition {
  const TierDefinition({
    required this.id,
    required this.label,
    required this.colorHex,
    required this.height,
    required this.itemIds,
    this.extra = const {},
  });

  final String id;
  final String label;
  final String colorHex;
  final int height;
  final List<String> itemIds;
  final Map<String, Object?> extra;

  TierDefinition copyWith({
    String? id,
    String? label,
    String? colorHex,
    int? height,
    List<String>? itemIds,
    Map<String, Object?>? extra,
  }) => TierDefinition(
    id: id ?? this.id,
    label: label ?? this.label,
    colorHex: colorHex ?? this.colorHex,
    height: height ?? this.height,
    itemIds: List.unmodifiable(itemIds ?? this.itemIds),
    extra: Map.unmodifiable(extra ?? this.extra),
  );

  Map<String, Object?> toJson() => {
    ...extra,
    'id': id,
    'label': label,
    'color': colorHex,
    'h': height,
    'items': itemIds,
  };

  factory TierDefinition.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final label = json['label'];
    final color = json['color'];
    final height = json['h'];
    final rawItems = json['items'];
    if (id is! String ||
        label is! String ||
        color is! String ||
        height is! int ||
        rawItems is! List ||
        rawItems.any((item) => item is! String)) {
      throw const FormatException('Invalid tier definition.');
    }
    return TierDefinition(
      id: id,
      label: label,
      colorHex: color,
      height: height,
      itemIds: List.unmodifiable(rawItems.cast<String>()),
      extra: Map.unmodifiable({
        for (final entry in json.entries)
          if (!const {'id', 'label', 'color', 'h', 'items'}.contains(entry.key))
            entry.key: entry.value,
      }),
    );
  }
}

class TierListDocument {
  TierListDocument({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required List<TierDefinition> tiers,
    required Map<String, TierItem> items,
    List<String> pool = const [],
    Map<String, Object?> view = const {},
    this.schemaVersion = currentSchemaVersion,
    this.formatVersion = 1,
    Map<String, Object?> extra = const {},
  }) : tiers = List.unmodifiable(tiers),
       items = UnmodifiableMapView(Map.of(items)),
       pool = List.unmodifiable(pool),
       view = Map.unmodifiable(view),
       extra = Map.unmodifiable(extra);

  static const currentSchemaVersion = 1;
  static const maxTiers = 12;
  static const maxItems = 200;

  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<TierDefinition> tiers;
  final Map<String, TierItem> items;
  final List<String> pool;
  final Map<String, Object?> view;
  final int schemaVersion;
  final int formatVersion;
  final Map<String, Object?> extra;

  int get rankedItemCount =>
      tiers.fold(0, (count, tier) => count + tier.itemIds.length);
  int get totalItemCount => items.length;

  TierListDocument copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<TierDefinition>? tiers,
    Map<String, TierItem>? items,
    List<String>? pool,
    Map<String, Object?>? view,
    int? schemaVersion,
    int? formatVersion,
    Map<String, Object?>? extra,
  }) => TierListDocument(
    id: id ?? this.id,
    title: title ?? this.title,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    tiers: tiers ?? this.tiers,
    items: items ?? this.items,
    pool: pool ?? this.pool,
    view: view ?? this.view,
    schemaVersion: schemaVersion ?? this.schemaVersion,
    formatVersion: formatVersion ?? this.formatVersion,
    extra: extra ?? this.extra,
  );

  Map<String, Object?> toJson() => {
    ...extra,
    'schemaVersion': schemaVersion,
    'id': id,
    'title': title,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'tiers': tiers.map((tier) => tier.toJson()).toList(),
    'items': items.map((key, value) => MapEntry(key, value.toJson())),
    'pool': pool,
    'view': view,
    'formatVersion': formatVersion,
  };

  factory TierListDocument.fromJson(Map<String, Object?> json) {
    final schemaVersion = json['schemaVersion'] ?? 0;
    final id = json['id'];
    final title = json['title'];
    final createdAt = json['createdAt'];
    final updatedAt = json['updatedAt'];
    final rawTiers = json['tiers'];
    final rawItems = json['items'];
    final rawPool = json['pool'];
    final rawView = json['view'];
    final formatVersion = json['formatVersion'] ?? 1;
    if (schemaVersion is! int ||
        schemaVersion > currentSchemaVersion ||
        id is! String ||
        title is! String ||
        createdAt is! String ||
        updatedAt is! String ||
        rawTiers is! List ||
        rawItems is! Map ||
        rawPool is! List ||
        rawPool.any((item) => item is! String) ||
        rawView is! Map ||
        formatVersion is! int) {
      throw const FormatException('Invalid or unsupported tier-list document.');
    }
    final tiers = rawTiers.map((value) {
      if (value is! Map) {
        throw const FormatException('Invalid tier in tier-list document.');
      }
      return TierDefinition.fromJson(Map<String, Object?>.from(value));
    }).toList();
    final items = <String, TierItem>{};
    for (final entry in rawItems.entries) {
      if (entry.key is! String || entry.value is! Map) {
        throw const FormatException('Invalid item map in tier-list document.');
      }
      items[entry.key as String] = TierItem.fromJson(
        Map<String, Object?>.from(entry.value as Map),
      );
    }
    return TierListDocument(
      id: id,
      title: title,
      createdAt: DateTime.parse(createdAt),
      updatedAt: DateTime.parse(updatedAt),
      tiers: tiers,
      items: items,
      pool: List.unmodifiable(rawPool.cast<String>()),
      view: Map.unmodifiable(Map<String, Object?>.from(rawView)),
      schemaVersion: schemaVersion,
      formatVersion: formatVersion,
      extra: Map.unmodifiable({
        for (final entry in json.entries)
          if (!const {
            'schemaVersion',
            'id',
            'title',
            'createdAt',
            'updatedAt',
            'tiers',
            'items',
            'pool',
            'view',
            'formatVersion',
          }.contains(entry.key))
            entry.key: entry.value,
      }),
    );
  }
}
