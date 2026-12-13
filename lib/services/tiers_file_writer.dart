import 'dart:convert';

import 'package:archive/archive.dart';

import '../models/tier_list_document.dart';

class TiersFileWriter {
  const TiersFileWriter();

  List<int> write(TierListDocument document) {
    final exportedIds = <String, String>{
      for (var index = 0; index < document.items.length; index++)
        document.items.keys.elementAt(index): 'i$index',
    };
    final items = <String, Object?>{};
    for (final entry in exportedIds.entries) {
      final item = document.items[entry.key]!;
      items[entry.value] = {
        ...item.extra,
        'src': item.source,
        'name': item.text,
      };
    }
    final manifest = <String, Object?>{
      ...document.extra,
      'v': document.formatVersion,
      'title': document.title,
      'view': document.view,
      'tiers': [
        for (final tier in document.tiers)
          {
            ...tier.extra,
            'label': tier.label,
            'color': tier.colorHex,
            'h': tier.height,
            'items': [
              for (final id in tier.itemIds)
                if (exportedIds.containsKey(id)) exportedIds[id],
            ],
          },
      ],
      'pool': [
        for (final id in document.pool)
          if (exportedIds.containsKey(id)) exportedIds[id],
      ],
      'items': items,
    };
    final archive = Archive()
      ..addFile(
        ArchiveFile.string(
          'manifest.json',
          utf8.decode(utf8.encode(jsonEncode(manifest))),
        ),
      );
    return ZipEncoder().encode(archive);
  }
}
