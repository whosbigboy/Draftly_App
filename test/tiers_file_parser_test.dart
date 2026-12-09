import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:draftly_app/services/tiers_file_parser.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> zipManifest(Map<String, dynamic> manifest) {
  final archive = Archive()
    ..addFile(ArchiveFile.string('manifest.json', jsonEncode(manifest)));
  return ZipEncoder().encode(archive);
}

void main() {
  const parser = TiersFileParser();

  test('parses tier names and pool', () {
    final result = parser.parse(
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

  test('rejects an archive without manifest', () {
    final archive = Archive()..addFile(ArchiveFile.string('other.json', '{}'));
    expect(
      () => parser.parse(ZipEncoder().encode(archive)),
      throwsFormatException,
    );
  });

  test('rejects malformed JSON', () {
    final archive = Archive()
      ..addFile(ArchiveFile.string('manifest.json', '{broken'));
    expect(
      () => parser.parse(ZipEncoder().encode(archive)),
      throwsFormatException,
    );
  });

  test('parses the provided sample fixture', () {
    final result = parser.parse(
      File('test/fixtures/sample.tiers').readAsBytesSync(),
    );

    expect(result.rankedPlayers.length, 25);
    expect(result.unranked, isEmpty);
  });

  test('rejects a damaged archive', () {
    expect(() => parser.parse([1, 2, 3, 4]), throwsA(isA<FormatException>()));
  });
}
