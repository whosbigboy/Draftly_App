import 'dart:convert';

import 'package:archive/archive.dart';

import '../models/player.dart';
import '../models/tier_list.dart';
import '../models/tier_list_document.dart';

class TiersFileParser {
  const TiersFileParser();

  /// Верхняя граница размера файла и распакованного manifest.json: защищает
  /// от zip-бомб и случайного выбора огромного файла.
  static const maxArchiveBytes = 2 * 1024 * 1024;
  static const maxManifestBytes = 1024 * 1024;
  static const maxTierLabelRunes = 24;
  static const maxItemTextRunes = 30;
  static const minTierHeight = 48;
  static const maxTierHeight = 160;

  TierListDocument parse(List<int> bytes, {String? documentId, DateTime? now}) {
    if (bytes.length > maxArchiveBytes) {
      throw const FormatException('The .tiers file is too large.');
    }
    late final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } on Object catch (error) {
      throw FormatException('Unable to open .tiers ZIP archive: $error');
    }
    final manifestFile = archive.findFile('manifest.json');
    if (manifestFile == null) {
      throw const FormatException(
        'The archive does not contain manifest.json.',
      );
    }

    final List<int> manifestBytes;
    try {
      manifestBytes = manifestFile.content as List<int>;
    } on Object {
      throw const FormatException('manifest.json could not be read.');
    }
    if (manifestBytes.length > maxManifestBytes) {
      throw const FormatException('manifest.json is too large.');
    }
    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(manifestBytes));
    } on FormatException {
      throw const FormatException('manifest.json contains invalid JSON.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('manifest.json must contain a JSON object.');
    }

    final rawItems = decoded['items'];
    if (rawItems is! Map) {
      throw const FormatException(
        'manifest.json must contain an items object.',
      );
    }
    final items = <String, TierItem>{};
    for (final entry in rawItems.entries) {
      if (entry.key is! String || entry.value is! Map) continue;
      final item = Map<String, dynamic>.from(entry.value as Map);
      if (item['src'] != null && item['src'] != 'text') continue;
      final name = item['name'];
      if (name is! String || name.trim().isEmpty) continue;
      items[entry.key as String] = TierItem(
        id: entry.key as String,
        text: _truncate(name.trim(), maxItemTextRunes),
        source: 'text',
        extra: Map.unmodifiable({
          for (final field in item.entries)
            if (!const {'src', 'name'}.contains(field.key))
              field.key: field.value,
        }),
      );
    }

    final rawTiers = decoded['tiers'];
    if (rawTiers is! List) {
      throw const FormatException('manifest.json must contain a tiers list.');
    }
    final tiers = <TierDefinition>[];
    final assigned = <String>{};
    for (var index = 0; index < rawTiers.length; index++) {
      final value = rawTiers[index];
      if (value is! Map) continue;
      final tierData = Map<String, dynamic>.from(value);
      final label = tierData['label'];
      final color = tierData['color'];
      final height = tierData['h'];
      final rawTierItems = tierData['items'];
      if (label == null || rawTierItems is! List) {
        continue;
      }
      final labelText = _truncate('$label', maxTierLabelRunes);
      final colorHex = color is String
          ? _normalizeColor(color)
          : TiersFileParser.defaultTierColors[index %
                TiersFileParser.defaultTierColors.length];
      final tierHeight = height is int
          ? height.clamp(minTierHeight, maxTierHeight)
          : 64;
      final tierId = tierData['id'] is String
          ? tierData['id'] as String
          : 'tier-${index + 1}';
      final itemIds = <String>[];
      for (final id in rawTierItems.whereType<String>()) {
        if (items.containsKey(id) && assigned.add(id)) itemIds.add(id);
      }
      tiers.add(
        TierDefinition(
          id: tierId,
          label: labelText,
          colorHex: colorHex,
          height: tierHeight,
          itemIds: List.unmodifiable(itemIds),
          extra: Map.unmodifiable({
            for (final field in tierData.entries)
              if (!const {
                'id',
                'label',
                'color',
                'h',
                'items',
              }.contains(field.key))
                field.key: field.value,
          }),
        ),
      );
    }

    final pool = <String>[];
    final rawPool = decoded['pool'];
    if (rawPool is List) {
      for (final id in rawPool.whereType<String>()) {
        if (items.containsKey(id) && assigned.add(id)) pool.add(id);
      }
    }
    for (final id in items.keys) {
      if (assigned.add(id)) pool.add(id);
    }

    final date = now ?? DateTime.now();
    final title = decoded['title'] is String
        ? (decoded['title'] as String).trim()
        : '';
    final viewValue = decoded['view'];
    final view = viewValue is Map
        ? Map<String, Object?>.from(viewValue)
        : defaultView;
    final formatVersion = decoded['v'] is int ? decoded['v'] as int : 1;
    return TierListDocument(
      id: documentId ?? _createId(date),
      title: title.isEmpty ? 'Tier list' : title,
      createdAt: date,
      updatedAt: date,
      tiers: tiers,
      items: items,
      pool: pool,
      view: view,
      formatVersion: formatVersion,
      extra: Map.unmodifiable({
        for (final field in decoded.entries)
          if (!const {
            'v',
            'title',
            'view',
            'tiers',
            'pool',
            'items',
          }.contains(field.key))
            field.key: field.value,
      }),
    );
  }

  TierList parseForTeams(List<int> bytes) {
    final document = parse(bytes);
    final playersByTier = <int, List<Player>>{
      for (var index = 1; index <= 5; index++) index: <Player>[],
    };
    for (var index = 0; index < document.tiers.length; index++) {
      final definition = document.tiers[index];
      final numericTier = int.tryParse(definition.label);
      final tierNumber =
          numericTier != null && numericTier >= 1 && numericTier <= 5
          ? numericTier
          : index + 1;
      if (tierNumber > 5) continue;
      for (final id in definition.itemIds) {
        final item = document.items[id];
        if (item != null) {
          playersByTier[tierNumber]!.add(
            Player(name: item.text, tier: tierNumber, id: id),
          );
        }
      }
    }
    final unranked = [
      for (final id in document.pool)
        if (document.items[id] != null)
          Player(name: document.items[id]!.text, id: id),
    ];
    return TierList(tiers: playersByTier, unranked: unranked);
  }

  static const defaultView = <String, Object?>{
    'columns': 5,
    'aspect': 'square',
    'fit': 'fill',
    'labels': false,
    'bg': '#131518',
    'tileGap': 0,
    'tierGap': 2,
  };

  static const defaultTierColors = [
    '#F2545B',
    '#F79A3E',
    '#E8CF4A',
    '#86C56B',
    '#4FA8C7',
  ];

  static String _truncate(String value, int maxRunes) {
    final runes = value.runes;
    if (runes.length <= maxRunes) return value;
    return String.fromCharCodes(runes.take(maxRunes));
  }

  static String _normalizeColor(String value) {
    final normalized = value.trim().toUpperCase();
    if (RegExp(r'^#[0-9A-F]{6}$').hasMatch(normalized)) return normalized;
    return '#808080';
  }

  static String _createId(DateTime date) =>
      'import-${date.microsecondsSinceEpoch}';
}
