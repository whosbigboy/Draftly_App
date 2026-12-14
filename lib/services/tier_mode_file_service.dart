import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../models/tier_list.dart';
import '../models/tier_list_document.dart';
import 'tiers_file_parser.dart';

class TierModeFile {
  const TierModeFile({
    required this.document,
    required this.tierList,
    required this.fileName,
    this.path,
  });

  final TierListDocument document;
  final TierList tierList;
  final String fileName;
  final String? path;
}

abstract interface class TierModeFileService {
  Future<TierModeFile?> pickAndParse();
  Future<TierModeFile> parsePath(String path);
}

final class PlatformTierModeFileService implements TierModeFileService {
  const PlatformTierModeFileService({this.parser = const TiersFileParser()});

  final TiersFileParser parser;

  @override
  Future<TierModeFile?> pickAndParse() async {
    final result = await FilePicker.pickFiles(
      type: FileType.any,
      withData: true,
    );
    final file = result?.files.single;
    if (file == null) return null;
    if (!file.name.toLowerCase().endsWith('.tiers')) {
      throw const FormatException(
        'The selected file must have a .tiers extension.',
      );
    }
    final bytes = file.bytes ?? await _readFile(file.path);
    if (bytes == null) {
      throw const FormatException('The selected file could not be read.');
    }
    return parseBytes(bytes, file.name, path: file.path);
  }

  @override
  Future<TierModeFile> parsePath(String path) async {
    if (!path.toLowerCase().endsWith('.tiers')) {
      throw const FormatException(
        'The selected file must have a .tiers extension.',
      );
    }
    return parseBytes(await File(path).readAsBytes(), path, path: path);
  }

  TierModeFile parseBytes(List<int> bytes, String fileName, {String? path}) {
    if (!fileName.toLowerCase().endsWith('.tiers')) {
      throw const FormatException(
        'The selected file must have a .tiers extension.',
      );
    }
    final document = parser.parse(bytes);
    return TierModeFile(
      document: document,
      tierList: parser.parseForTeams(bytes),
      fileName: fileName,
      path: path,
    );
  }

  Future<List<int>?> _readFile(String? path) async {
    if (path == null) return null;
    return File(path).readAsBytes();
  }
}
