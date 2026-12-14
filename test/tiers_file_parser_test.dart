import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:draftly_app/services/tiers_file_parser.dart';
import 'package:draftly_app/services/tiers_file_writer.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> zipManifest(Map<String, dynamic> manifest) {
  final archive = Archive()
    ..addFile(ArchiveFile.string('manifest.json', jsonEncode(manifest)));
  return ZipEncoder().encode(archive);
}

void main() {
  const parser = TiersFileParser();
  const writer = TiersFileWriter();

  test('parses complete tier names, presentation, view and pool', () {
    final document = parser.parse(
      zipManifest({
        'v': 1,
        'title': 'Roster',
        'view': {'columns': 6, 'bg': '#131518', 'customViewValue': true},
        'tiers': [
          {
            'label': 'Elite',
            'color': '#F2545B',
            'h': 80,
            'items': ['a'],
          },
          {
            'label': 'Cheerleaders',
            'color': '#B1D7E5',
            'h': 64,
            'items': ['b'],
          },
        ],
        'pool': ['c'],
        'items': {
          'a': {'src': 'text', 'name': 'Alice'},
          'b': {'src': 'text', 'name': 'Борис'},
          'c': {'src': 'text', 'name': 'Unranked'},
          'ignored': {'src': 'image', 'name': 'Skip me'},
        },
      }),
      documentId: 'test-document',
      now: DateTime.utc(2026),
    );

    expect(document.title, 'Roster');
    expect(document.tiers.map((tier) => tier.label), ['Elite', 'Cheerleaders']);
    expect(document.tiers.first.colorHex, '#F2545B');
    expect(document.tiers.first.height, 80);
    expect(document.items.keys, containsAll(['a', 'b', 'c']));
    expect(document.pool, ['c']);
    expect(document.view['customViewValue'], isTrue);
    expect(document.items.containsKey('ignored'), isFalse);
  });

  test('legacy parser adapter keeps numbered .tiers behavior', () {
    final result = parser.parseForTeams(
      zipManifest({
        'tiers': [
          {
            'label': 'one',
            'items': ['a'],
          },
          {
            'label': '2',
            'items': ['b'],
          },
        ],
        'pool': ['c'],
        'items': {
          'a': {'name': 'Аня'},
          'b': {'name': 'Борис'},
          'c': {'name': 'Вика'},
        },
      }),
    );
    expect(result.tiers[1]!.single.name, 'Аня');
    expect(result.tiers[1]!.single.tier, 1);
    expect(result.tiers[2]!.single.name, 'Борис');
    expect(result.unranked.single.name, 'Вика');
  });

  test('parses and exports sample fixture without losing its contents', () {
    final source = parser.parse(
      File('test/fixtures/sample.tiers').readAsBytesSync(),
      documentId: 'fixture',
      now: DateTime.utc(2026),
    );
    final roundTrip = parser.parse(
      writer.write(source),
      documentId: 'round-trip',
      now: DateTime.utc(2026),
    );

    expect(roundTrip.title, source.title);
    expect(roundTrip.view, source.view);
    expect(roundTrip.pool, source.pool);
    expect(roundTrip.tiers.length, source.tiers.length);
    for (var index = 0; index < source.tiers.length; index++) {
      final expected = source.tiers[index];
      final actual = roundTrip.tiers[index];
      expect(actual.label, expected.label);
      expect(actual.colorHex, expected.colorHex);
      expect(actual.height, expected.height);
      expect(
        actual.itemIds.map((id) => roundTrip.items[id]!.text).toList(),
        expected.itemIds.map((id) => source.items[id]!.text).toList(),
      );
    }
  });

  test('round trip preserves custom view and unknown tier fields', () {
    final document = parser.parse(
      zipManifest({
        'v': 1,
        'title': 'Emoji 🏆',
        'view': {
          'columns': 4,
          'tileGap': 2,
          'unknown': {'keep': 'value'},
        },
        'tiers': [
          {
            'label': 'Goalies',
            'color': '#AABBCC',
            'h': 92,
            'customTierSetting': 'kept',
            'items': ['id'],
          },
        ],
        'pool': [],
        'items': {
          'id': {'src': 'text', 'name': 'Goalie 🥅', 'customItem': 42},
        },
      }),
      documentId: 'one',
      now: DateTime.utc(2026),
    );
    final result = parser.parse(
      writer.write(document),
      documentId: 'two',
      now: DateTime.utc(2026),
    );

    expect(result.view, document.view);
    expect(result.tiers.single.extra['customTierSetting'], 'kept');
    expect(result.items.values.single.extra['customItem'], 42);
    expect(result.items.values.single.text, 'Goalie 🥅');
  });

  test('rejects an archive without manifest', () {
    final archive = Archive()..addFile(ArchiveFile.string('other.json', '{}'));
    expect(
      () => parser.parse(ZipEncoder().encode(archive)),
      throwsFormatException,
    );
  });

  test('rejects malformed JSON and damaged archives', () {
    final archive = Archive()
      ..addFile(ArchiveFile.string('manifest.json', '{broken'));
    expect(
      () => parser.parse(ZipEncoder().encode(archive)),
      throwsFormatException,
    );
    expect(() => parser.parse([1, 2, 3, 4]), throwsFormatException);
  });
}
