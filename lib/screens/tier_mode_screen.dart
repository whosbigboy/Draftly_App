import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/player.dart';
import '../models/tier_list.dart';
import '../services/text_players_parser.dart';
import '../services/tiers_file_parser.dart';
import '../state/tier_presence_provider.dart';
import '../widgets/player_rename_dialog.dart';
import '../widgets/tier_split_controls.dart';
import 'result_screen.dart';
import 'tier_editor_screen.dart';

class TierModeScreen extends ConsumerStatefulWidget {
  const TierModeScreen({super.key});

  @override
  ConsumerState<TierModeScreen> createState() => _TierModeScreenState();
}

class _TierModeScreenState extends ConsumerState<TierModeScreen> {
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
  final _addControllers = List.generate(5, (_) => TextEditingController());
  final Set<int> _editingTiers = {};
  int _nextPlayerId = 0;

  String _createPlayerId() => 'tier-player-${_nextPlayerId++}';

  int get _totalPlayerCount => _importedTiers == null
      ? _tierControllers.fold<int>(
          0,
          (count, controller) => count + _parser.parse(controller.text).length,
        )
      : _importedTiers!.values.fold<int>(
          0,
          (count, players) => count + players.length,
        );

  int get _presentPlayerCount => _importedTiers == null
      ? _totalPlayerCount
      : ref.read(tierPresenceProvider).length;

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
                .where(
                  (player) =>
                      ref.read(tierPresenceProvider).contains(player.id),
                )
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
    if (_presentPlayerCount == 0) {
      _error('Добавьте игроков хотя бы в один тир.');
      return;
    }
    _saveWeights();
    if (teamCount == null || teamCount < 2 || teamCount > _presentPlayerCount) {
      _error('Число команд должно быть от 2 до $_presentPlayerCount.');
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
        index: [
          for (final player in tierList.tiers[index] ?? const <Player>[])
            player.copyWith(id: _createPlayerId()),
        ],
    };
    ref
        .read(tierPresenceProvider.notifier)
        .setPresentPlayers(
          _importedTiers!.values
              .expand((players) => players)
              .map((player) => player.id!),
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

  Future<void> _deletePlayer(int tier, Player player) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deletePlayerTitle),
        content: Text(l10n.deleteTierPlayerMessage(player.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _importedTiers![tier]!.removeWhere((item) => item.id == player.id);
      ref.read(tierPresenceProvider.notifier).remove(player.id!);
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
      final player = Player(name: name, tier: tier, id: _createPlayerId());
      _importedTiers![tier]!.add(player);
      ref.read(tierPresenceProvider.notifier).add(player.id!);
      _addControllers[tier - 1].clear();
    });
  }

  Future<void> _renamePlayer(Player player) async {
    final existingPlayers = _importedTiers!.values
        .expand((players) => players)
        .where((item) => item.id != player.id)
        .toList();
    final name = await PlayerRenameDialog.show(
      context: context,
      player: player,
      existingNames: existingPlayers.map((item) => item.name),
    );
    if (name == null || !mounted || name == player.name) return;
    setState(() => _replacePlayer(player.id!, player.copyWith(name: name)));
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.playerNameChanged),
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () {
            if (!mounted) return;
            setState(() => _replacePlayer(player.id!, player));
          },
        ),
      ),
    );
  }

  void _replacePlayer(String id, Player replacement) {
    for (final players in _importedTiers!.values) {
      final index = players.indexWhere((player) => player.id == id);
      if (index >= 0) {
        players[index] = replacement;
        return;
      }
    }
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
          Text(AppLocalizations.of(context).addPlayersToTiers),
          const SizedBox(height: 8),
          Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: _PresentPlayersCounter(
                  total: _totalPlayerCount,
                  useSelection: _importedTiers != null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TierEditor(
            controllers: _tierControllers,
            importedTiers: _importedTiers,
            editingTiers: _editingTiers,
            addControllers: _addControllers,
            onEditTier: _editTier,
            onDeletePlayer: _deletePlayer,
            onRenamePlayer: _renamePlayer,
            onAddPlayer: _addPlayer,
            onManualPlayersChanged: () => setState(() {}),
          ),
          TierSplitControls(
            weightControllers: _weightControllers,
            teamCountController: _teamsController,
            balanceCount: _balanceCount,
            onBalanceCountChanged: (value) =>
                setState(() => _balanceCount = value),
            onResetWeights: _resetWeights,
            onSplit: _split,
          ),
        ],
      ),
    );
  }
}

class _PresentPlayersCounter extends ConsumerWidget {
  const _PresentPlayersCounter({
    required this.total,
    required this.useSelection,
  });

  final int total;
  final bool useSelection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final present = useSelection
        ? ref.watch(tierPresenceProvider.select((players) => players.length))
        : total;
    return Text(
      AppLocalizations.of(context).presentPlayers(present, total),
      style: Theme.of(context).textTheme.titleSmall,
    );
  }
}
