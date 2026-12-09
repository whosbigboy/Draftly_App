import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/text_players_parser.dart';
import 'result_screen.dart';

class TextModeScreen extends StatefulWidget {
  const TextModeScreen({super.key, this.importOnOpen = false});

  final bool importOnOpen;

  @override
  State<TextModeScreen> createState() => _TextModeScreenState();
}

class _TextModeScreenState extends State<TextModeScreen> {
  final _playersController = TextEditingController();
  final _teamsController = TextEditingController(text: '2');
  final _parser = const TextPlayersParser();
  bool _isPickingFile = false;

  int get _playerCount => _parser.parse(_playersController.text).length;

  @override
  void initState() {
    super.initState();
    if (widget.importOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadLastFile());
    }
  }

  @override
  void dispose() {
    _playersController.dispose();
    _teamsController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    if (_isPickingFile) {
      return;
    }
    setState(() => _isPickingFile = true);
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) {
        return;
      }
      final selected = result.files.single;
      final bytes =
          selected.bytes ??
          (selected.path == null
              ? null
              : await File(selected.path!).readAsBytes());
      if (bytes == null) {
        throw const FormatException('Не удалось прочитать файл.');
      }
      var text = utf8.decode(bytes, allowMalformed: false);
      if (text.startsWith('\uFEFF')) {
        text = text.substring(1);
      }
      _playersController.text = text
          .replaceAll('\r\n', '\n')
          .replaceAll('\r', '\n');
      if (selected.path != null) {
        final preferences = await SharedPreferences.getInstance();
        await preferences.setString('last_text_file_path', selected.path!);
      }
      setState(() {});
    } on FormatException catch (error) {
      _showError(error.message);
    } on Object {
      _showError('Не удалось загрузить файл. Выберите текстовый файл UTF-8.');
    } finally {
      if (mounted) {
        setState(() => _isPickingFile = false);
      }
    }
  }

  Future<void> _loadLastFile() async {
    final preferences = await SharedPreferences.getInstance();
    final path = preferences.getString('last_text_file_path');
    if (path == null) {
      await _pickFile();
      return;
    }
    try {
      final bytes = await File(path).readAsBytes();
      var text = utf8.decode(bytes, allowMalformed: false);
      if (text.startsWith('\uFEFF')) text = text.substring(1);
      if (mounted) {
        setState(() {
          _playersController.text = text
              .replaceAll('\r\n', '\n')
              .replaceAll('\r', '\n');
        });
      }
    } on Object {
      if (mounted) _showError('Последний файл не найден. Выберите его заново.');
    }
  }

  void _split() {
    final players = _parser.parse(_playersController.text);
    final teamCount = int.tryParse(_teamsController.text.trim());
    if (players.isEmpty) {
      _showError('Добавьте хотя бы одного игрока.');
      return;
    }
    if (teamCount == null || teamCount < 2 || teamCount > players.length) {
      _showError('Число команд должно быть от 2 до ${players.length}.');
      return;
    }
    final names = <String>{};
    final duplicates = <String>{};
    for (final player in players) {
      if (!names.add(player.name.toLowerCase())) {
        duplicates.add(player.name);
      }
    }
    if (duplicates.isNotEmpty) {
      _showError('Повторяются имена: ${duplicates.join(', ')}');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(players: players, teamCount: teamCount),
      ),
    );
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Игроки')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _playersController,
            minLines: 8,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Список игроков',
              hintText:
                  'Один игрок на строку\nМожно использовать запятые и точку с запятой',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          Text('Игроков: $_playerCount'),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _isPickingFile ? null : _pickFile,
            icon: const Icon(Icons.upload_file),
            label: Text(_isPickingFile ? 'Загрузка...' : 'Загрузить из файла'),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _teamsController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Количество команд',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _split,
            icon: const Icon(Icons.shuffle),
            label: const Text('Разделить'),
          ),
        ],
      ),
    );
  }
}
