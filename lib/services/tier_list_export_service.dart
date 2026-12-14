import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../models/tier_list_document.dart';
import 'tiers_file_writer.dart';

abstract interface class TierListExportService {
  Future<void> share(TierListDocument document);
  Future<void> saveToFile(TierListDocument document);
}

class PlatformTierListExportService implements TierListExportService {
  const PlatformTierListExportService({this.writer = const TiersFileWriter()});

  final TiersFileWriter writer;

  @override
  Future<void> share(TierListDocument document) async {
    final name = _fileName(document.title);
    final bytes = Uint8List.fromList(writer.write(document));
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, name: name, mimeType: 'application/zip')],
      ),
    );
  }

  @override
  Future<void> saveToFile(TierListDocument document) async {
    await FilePicker.saveFile(
      fileName: _fileName(document.title),
      type: FileType.custom,
      allowedExtensions: const ['tiers'],
      bytes: Uint8List.fromList(writer.write(document)),
    );
  }

  String _fileName(String title) {
    final buffer = StringBuffer();
    for (final rune in title.runes) {
      final isForbidden =
          rune < 0x20 || rune == 0x5C || '<>:"/|?*'.codeUnits.contains(rune);
      buffer.write(isForbidden ? '_' : String.fromCharCode(rune));
    }
    var name = buffer
        .toString()
        .replaceAll('..', '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    while (name.isNotEmpty && ' ._'.contains(name[0])) {
      name = name.substring(1);
    }
    if (name.isEmpty) return 'tier-list.tiers';
    if (name.runes.length > 40) {
      name = String.fromCharCodes(name.runes.take(40)).trim();
    }
    return '$name.tiers';
  }
}
