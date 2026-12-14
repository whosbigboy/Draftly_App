import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../models/tier_list_document.dart';
import 'tiers_file_parser.dart';

abstract interface class TierListImportService {
  Future<TierListDocument?> pickAndParse();
}

class PlatformTierListImportService implements TierListImportService {
  const PlatformTierListImportService({this.parser = const TiersFileParser()});

  final TiersFileParser parser;

  @override
  Future<TierListDocument?> pickAndParse() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['tiers'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.single;
    final bytes = file.bytes ?? await _readFile(file.path);
    if (bytes == null) {
      throw const FormatException('The selected file could not be read.');
    }
    return parser.parse(bytes);
  }

  Future<List<int>?> _readFile(String? path) async {
    if (path == null) return null;
    return File(path).readAsBytes();
  }
}
