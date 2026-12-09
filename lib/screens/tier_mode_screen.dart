import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/player.dart';
import '../models/tier_list.dart';
import '../services/text_players_parser.dart';
import '../services/tiers_file_parser.dart';
import 'result_screen.dart';
import 'tier_editor_screen.dart';

class TierModeScreen extends StatefulWidget {
  const TierModeScreen({super.key});

  @override
  State<TierModeScreen> createState() => _TierModeScreenState();
}

class _TierModeScreenState extends State<TierModeScreen> {
  final _tierControllers = List.generate(5, (_) => TextEditingController());
  final _weightControllers = List.generate(
    5,
    (index) => TextEditingController(text: '${index + 1}'),
  );
  final _teamsController = TextEditingController(text: '2');
  final _parser = const TextPlayersParser();
  bool _balanceCount = true;
  bool _loading = true;
  Map<int, List<Player>>? _importedTiers;
  final Set<String> _selectedPlayers = {};
  final _addControllers = List.generate(5, (_) => TextEditingController());
  final Set<int> _editingTiers = {};

  @override
  void initState() {
    super.initState();
    _loadWeights();
  }

  Future<void> _loadWeights() async {
    final preferences = await SharedPreferences.getInstance();
    for (var index = 0; index < 5; index++) {
      _weightControllers[index].text =
          '${preferences.getInt('tier_weight_${index + 1}') ?? index + 1}';
    }
    final lastPath = preferences.getString('last_tiers_file_path');
    if (lastPath != null) {
      await _loadTiersPath(lastPath, showError: false);
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    for (final controller in [..._tierControllers, ..._weightControllers]) {
      controller.dispose();
    }
    _teamsController.dispose();
    for (final controller in _addControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _split() {
    final tiers = <int, List<Player>>{};
    final weights = <int, int>{};
    for (var index = 0; index < 5; index++) {
      tiers[index + 1] = _importedTiers == null
          ? _parser
                .parse(_tierControllers[index].text)
                .map((player) => player.copyWith(tier: index + 1))
                .toList()
          : _importedTiers![index + 1]!
                .where((player) => _selectedPlayers.contains(player.name))
                .toList();
      final weight = int.tryParse(_weightControllers[index].text.trim());
      if (weight == null || weight < 0) {
        _error('Вес каждого тира должен быть неотрицательным числом.');
        return;
      }
      weights[index + 1] = weight;
    }
    final list = TierList(tiers: tiers, weights: weights);
    final teamCount = int.tryParse(_teamsController.text.trim());
    if (list.rankedPlayers.isEmpty) {
      _error('Добавьте игроков хотя бы в один тир.');
      return;
    }
    _saveWeights();
    if (teamCount == null ||
        teamCount < 2 ||
        teamCount > list.rankedPlayers.length) {
      _error('Число команд должно быть от 2 до ${list.rankedPlayers.length}.');
      return;
    }
    final names = <String>{};
    for (final player in list.rankedPlayers) {
      if (!names.add(player.name.toLowerCase())) {
        _error('Имена игроков должны быть уникальными.');
        return;
      }
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          players: list.rankedPlayers,
          teamCount: teamCount,
          weights: list.weights,
          balancePlayerCount: _balanceCount,
        ),
      ),
    );
  }

  void _error(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveWeights() async {
    final preferences = await SharedPreferences.getInstance();
    for (var index = 0; index < 5; index++) {
      final weight = int.tryParse(_weightControllers[index].text);
      if (weight != null) {
        await preferences.setInt('tier_weight_${index + 1}', weight);
      }
    }
  }

  Future<void> _resetWeights() async {
    final preferences = await SharedPreferences.getInstance();
    for (var index = 0; index < 5; index++) {
      _weightControllers[index].text = '${index + 1}';
      await preferences.remove('tier_weight_${index + 1}');
    }
    setState(() {});
  }

  Future<void> _importTiers() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.any,
        withData: true,
      );
      final file = result?.files.single;
      if (file == null || file.bytes == null) {
        return;
      }
      if (!file.name.toLowerCase().endsWith('.tiers')) {
        _error('Выберите файл с расширением .tiers.');
        return;
      }
      await _loadTiersBytes(file.bytes!, file.path);
    } on FormatException catch (error) {
      _error(error.message);
    } on Object {
      _error('Не удалось прочитать .tiers. Проверьте формат архива.');
    }
  }

  Future<void> _loadTiersPath(String path, {required bool showError}) async {
    try {
      final bytes = await File(path).readAsBytes();
      await _loadTiersBytes(bytes, path);
    } on Object {
      if (showError) _error('Не удалось открыть последний файл .tiers.');
    }
  }

  Future<void> _loadTiersBytes(List<int> bytes, String? path) async {
    final tierList = const TiersFileParser().parse(bytes);
    _importedTiers = {
      for (var index = 1; index <= 5; index++)
        index: List<Player>.of(tierList.tiers[index] ?? const <Player>[]),
    };
    _selectedPlayers
      ..clear()
      ..addAll(
        _importedTiers!.values
            .expand((players) => players)
            .map((player) => player.name),
      );
    if (path != null) {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('last_tiers_file_path', path);
    }

    if (mounted) setState(() {});
  }

  void _editTier(int tier) {
    setState(() {
      if (!_editingTiers.add(tier)) _editingTiers.remove(tier);
    });
  }

  Future<void> _deletePlayer(int tier, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить игрока?'),
        content: Text('Удалить «$name» из этого тира?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _importedTiers![tier]!.removeWhere((player) => player.name == name);
      _selectedPlayers.remove(name);
    });
  }

  void _addPlayer(int tier, String rawName) {
    final name = rawName.trim();
    if (name.isEmpty) return;
    final exists = _importedTiers!.values
        .expand((players) => players)
        .any((player) => player.name.toLowerCase() == name.toLowerCase());
    if (exists) {
      _error('Игрок с таким именем уже есть.');
      return;
    }
    setState(() {
      _importedTiers![tier]!.add(Player(name: name, tier: tier));
      _selectedPlayers.add(name);
      _addControllers[tier - 1].clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Тир-лист'),
        actions: [
          IconButton(
            onPressed: _importTiers,
            tooltip: 'Загрузить .tiers',
            icon: const Icon(Icons.upload_file),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Добавьте игроков в соответствующие тиры.'),
          const SizedBox(height: 12),
          TierEditor(
            controllers: _tierControllers,
            importedTiers: _importedTiers?.map(
              (tier, players) =>
                  MapEntry(tier, players.map((player) => player.name).toList()),
            ),
            selectedPlayers: _selectedPlayers,
            editingTiers: _editingTiers,
            addControllers: _addControllers,
            onEditTier: _editTier,
            onDeletePlayer: _deletePlayer,
            onAddPlayer: _addPlayer,
            onSelectionChanged: (name) => setState(() {
              if (!_selectedPlayers.remove(name)) {
                _selectedPlayers.add(name);
              }
            }),
          ),
          const SizedBox(height: 8),
          Text('Вес тиров', style: Theme.of(context).textTheme.titleMedium),
          Wrap(
            spacing: 8,
            children: [
              for (var index = 0; index < 5; index++)
                SizedBox(
                  width: 52,
                  child: TextField(
                    controller: _weightControllers[index],
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: '${index + 1}'),
                  ),
                ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _resetWeights,
              child: const Text('Сбросить веса'),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _teamsController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Количество команд',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Выровнять количество игроков'),
            value: _balanceCount,
            onChanged: (value) => setState(() => _balanceCount = value),
          ),
          FilledButton.icon(
            onPressed: _split,
            icon: const Icon(Icons.balance),
            label: const Text('Разделить по силе'),
          ),
        ],
      ),
    );
  }
}
