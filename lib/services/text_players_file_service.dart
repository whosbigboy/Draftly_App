import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';

class PickedTextFile {
  const PickedTextFile({required this.text, this.path});

  final String text;
  final String? path;
}

class TextPlayersFileService {
  const TextPlayersFileService();

  Future<PickedTextFile?> pick() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['txt'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final selected = result.files.single;
    final bytes =
        selected.bytes ??
        (selected.path == null
            ? null
            : await File(selected.path!).readAsBytes());
    if (bytes == null) {
      throw const FormatException('read');
    }
    return PickedTextFile(text: decode(bytes), path: selected.path);
  }

  String decode(List<int> bytes) {
    var text = utf8.decode(bytes, allowMalformed: false);
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    return text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  }
}
