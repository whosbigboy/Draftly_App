import 'dart:convert';

import 'package:archive/archive.dart';

import '../models/player.dart';
import '../models/tier_list.dart';

class TiersFileParser {
  const TiersFileParser();

  TierList parse(List<int> bytes) {
    late final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } on Object catch (error) {
      throw FormatException('Не удалось открыть ZIP-архив .tiers: $error');
    }
    final manifestFile = archive.findFile('manifest.json');
    if (manifestFile == null) {
      throw const FormatException('В архиве отсутствует manifest.json.');
    }

    final manifestText = utf8.decode(manifestFile.content as List<int>);
    final dynamic decoded;
    try {
      decoded = jsonDecode(manifestText);
    } on FormatException {
      throw const FormatException('manifest.json содержит некорректный JSON.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('manifest.json должен быть JSON-объектом.');
    }

    final rawItems = decoded['items'];
    final items = rawItems is Map<String, dynamic>
        ? rawItems
        : <String, dynamic>{};
    final itemNames = <String, String>{};
    for (final entry in items.entries) {
      final value = entry.value;
      if (value is Map<String, dynamic> && value['name'] is String) {
        final name = (value['name'] as String).trim();
        if (name.isNotEmpty) {
          itemNames[entry.key] = name;
        }
      }
    }

    final rawTiers = decoded['tiers'];
    final tiers = <int, List<Player>>{};
    final assigned = <String>{};
    if (rawTiers is List) {
      for (var index = 0; index < rawTiers.length; index++) {
        final tierData = rawTiers[index];
        if (tierData is! Map<String, dynamic>) {
          continue;
        }
        final label = tierData['label'];
        final parsedLabel = int.tryParse('$label');
        final tier = parsedLabel ?? index + 1;
        if (tier < 1 || tier > 5) {
          continue;
        }
        final rawIds = tierData['items'];
        final players = <Player>[];
        if (rawIds is List) {
          for (final id in rawIds.whereType<String>()) {
            final name = itemNames[id];
            if (name != null) {
              players.add(Player(name: name, tier: tier));
              assigned.add(id);
            }
          }
        }
        tiers[tier] = [...tiers[tier] ?? const <Player>[], ...players];
      }
    }

    final unranked = <Player>[];
    final rawPool = decoded['pool'];
    if (rawPool is List) {
      for (final id in rawPool.whereType<String>()) {
        final name = itemNames[id];
        if (name != null && !assigned.contains(id)) {
          unranked.add(Player(name: name));
        }
      }
    }
    return TierList(tiers: tiers, unranked: unranked);
  }
}
