import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/text_players_file_service.dart';
import '../services/text_players_parser.dart';
import 'result_screen.dart';

class TextModeScreen extends StatefulWidget {
  const TextModeScreen({super.key});

  @override
  State<TextModeScreen> createState() => _TextModeScreenState();
}

class _TextModeScreenState extends State<TextModeScreen> {
  final _playersController = TextEditingController();
  final _teamsController = TextEditingController(text: '2');
  final _parser = const TextPlayersParser();
  final _fileService = const TextPlayersFileService();
  bool _isPickingFile = false;

  int get _playerCount => _parser.parse(_playersController.text).length;

  @override
  void dispose() {
    _playersController.dispose();
    _teamsController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    if (_isPickingFile) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _isPickingFile = true);
    try {
      final picked = await _fileService.pick();
      if (picked == null || !mounted) return;
      _playersController.text = picked.text;
      setState(() {});
    } on FormatException {
      _showError(l10n.fileReadError);
    } on Object {
      _showError(l10n.textFileLoadError);
    } finally {
      if (mounted) {
        setState(() => _isPickingFile = false);
      }
    }
  }

  void _split() {
    final l10n = AppLocalizations.of(context);
    final players = _parser.parse(_playersController.text);
    final teamCount = int.tryParse(_teamsController.text.trim());
    if (players.isEmpty) {
      _showError(l10n.noPlayersError);
      return;
    }
    if (teamCount == null || teamCount < 2 || teamCount > players.length) {
      _showError(l10n.teamCountRangeError(players.length));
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
      _showError(l10n.duplicatePlayersError(duplicates.join(', ')));
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(players: players, teamCount: teamCount),
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.playersTitle)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _playersController,
            minLines: 8,
            maxLines: 14,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l10n.playersListLabel,
              hintText: l10n.playersListHint,
              border: const OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          Text(l10n.playerCountLabel(_playerCount)),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _isPickingFile ? null : _pickFile,
            icon: const Icon(Icons.upload_file),
            label: Text(_isPickingFile ? l10n.loading : l10n.loadFromFile),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _teamsController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: l10n.teamCountLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _split,
            icon: const Icon(Icons.shuffle),
            label: Text(l10n.split),
          ),
        ],
      ),
    );
  }
}
