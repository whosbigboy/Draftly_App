import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/player.dart';
import '../models/tier_list.dart';
import '../models/tier_list_document.dart';
import '../services/text_players_parser.dart';
import '../state/tier_lists_provider.dart';
import '../state/tier_mode_session_provider.dart';
import '../state/tier_presence_provider.dart';
import '../widgets/player_rename_dialog.dart';
import '../widgets/tier_split_controls.dart';
import 'result_screen.dart';
import 'tier_editor_screen.dart';
import 'tier_lists_screen.dart';

class TierModeScreen extends ConsumerStatefulWidget {
  const TierModeScreen({super.key, this.initialDocument});

  final TierListDocument? initialDocument;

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
  bool _manualModified = false;

  String _createPlayerId() {
    late String id;
    do {
      id = 'tier-player-${_nextPlayerId++}';
    } while (_importedTiers?.values
            .expand((players) => players)
            .any((player) => player.id == id) ??
        false);
    return id;
  }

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

  int get _participatingPlayerCount => _importedTiers == null
      ? _presentPlayerCount
      : _importedTiers!.entries
            .where(
              (entry) => ref
                  .read(tierModeSessionProvider)
                  .participatingTiers
                  .contains(entry.key),
            )
            .expand((entry) => entry.value)
            .where(
              (player) => ref.read(tierPresenceProvider).contains(player.id),
            )
            .length;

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
    if (widget.initialDocument != null) {
      ref
          .read(tierModeSessionProvider.notifier)
          .replaceFromDocument(widget.initialDocument!);
      _applyReplacement();
    } else if (preferences.getString('last_tiers_file_path')
        case final lastPath?) {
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
          : (ref
                    .read(tierModeSessionProvider)
                    .participatingTiers
                    .contains(index + 1)
                ? _importedTiers![index + 1]!
                      .where(
                        (player) =>
                            ref.read(tierPresenceProvider).contains(player.id),
                      )
                      .toList()
                : <Player>[]);
      final weight = int.tryParse(_weightControllers[index].text.trim());
      if (weight == null || weight < 0) {
        _error('Вес каждого тира должен быть неотрицательным числом.');
        return;
      }
      weights[index + 1] = weight;
    }
    final list = TierList(tiers: tiers, weights: weights);
    final teamCount = int.tryParse(_teamsController.text.trim());
    if (_participatingPlayerCount == 0) {
      _error('Добавьте игроков хотя бы в один тир.');
      return;
    }
    _saveWeights();
    if (teamCount == null ||
        teamCount < 2 ||
        teamCount > _participatingPlayerCount) {
      _error('Число команд должно быть от 2 до $_participatingPlayerCount.');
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
      ref
          .read(tierModeSessionProvider.notifier)
          .updateWeight(index + 1, index + 1);
    }
    ref.read(tierModeSessionProvider.notifier).markModified();
    setState(() {});
  }

  Future<void> _loadTiersPath(String path, {required bool showError}) async {
    try {
      final session = ref.read(tierModeSessionProvider.notifier);
      final file = await session.parsePath(path);
      session.replaceFromFile(
        file,
        weightOverrides: {
          for (var index = 0; index < _weightControllers.length; index++)
            if (int.tryParse(_weightControllers[index].text) case final weight?)
              index + 1: weight,
        },
      );
      _applyReplacement();
    } on Object {
      if (showError) _error('Не удалось открыть последний файл .tiers.');
    }
  }

  void _applyReplacement() {
    final session = ref.read(tierModeSessionProvider);
    _importedTiers = {
      for (var index = 1; index <= 5; index++)
        index: List<Player>.of(session.tiers[index] ?? const <Player>[]),
    };
    for (var index = 0; index < 5; index++) {
      _weightControllers[index].text =
          '${session.weights[index + 1] ?? index + 1}';
    }
    _editingTiers.clear();
    for (final controller in _addControllers) {
      controller.clear();
    }
    if (mounted) setState(() {});
  }

  Future<void> _chooseAnotherTierList() async {
    final l10n = AppLocalizations.of(context);
    final document = await Navigator.of(context).push<TierListDocument>(
      MaterialPageRoute<TierListDocument>(
        builder: (_) => const TierListsScreen(selecting: true),
      ),
    );
    if (!mounted || document == null) return;
    if (ref.read(tierModeSessionProvider).isModified || _manualModified) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(l10n.replaceTierSessionMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.load),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    ref.read(tierModeSessionProvider.notifier).replaceFromDocument(document);
    _applyReplacement();
    _manualModified = false;
  }

  Future<void> _saveToLibrary() async {
    final state = ref.read(tierModeSessionProvider);
    final document = state.document;
    if (document == null) return;
    try {
      await ref.read(tierListsProvider.notifier).save(document);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).tierListSaved)),
        );
      }
    } on Object {
      if (mounted) _error(AppLocalizations.of(context).tierListSaveError);
    }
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
      ref.read(tierModeSessionProvider.notifier).markModified();
      _importedTiers![tier]!.removeWhere((item) => item.id == player.id);
      ref.read(tierModeSessionProvider.notifier).updateTiers(_importedTiers!);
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
      ref.read(tierModeSessionProvider.notifier).markModified();
      final player = Player(name: name, tier: tier, id: _createPlayerId());
      _importedTiers![tier]!.add(player);
      ref.read(tierModeSessionProvider.notifier).updateTiers(_importedTiers!);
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
    setState(() {
      _replacePlayer(player.id!, player.copyWith(name: name));
      ref.read(tierModeSessionProvider.notifier).updateTiers(_importedTiers!);
    });
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.playerNameChanged),
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () {
            if (!mounted) return;
            setState(() {
              _replacePlayer(player.id!, player);
              ref
                  .read(tierModeSessionProvider.notifier)
                  .updateTiers(_importedTiers!);
            });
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
        title: Text(AppLocalizations.of(context).teamsFromTierList),
        actions: [
          if (ref.watch(tierModeSessionProvider).canSaveToLibrary)
            IconButton(
              tooltip: AppLocalizations.of(context).saveToMyTierLists,
              onPressed: _saveToLibrary,
              icon: const Icon(Icons.bookmark_add_outlined),
            ),
          Semantics(
            label: AppLocalizations.of(context).anotherTiersFile,
            button: true,
            child: IconButton(
              tooltip: AppLocalizations.of(context).anotherTiersFile,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _chooseAnotherTierList,
              icon: const Icon(Icons.list_alt_outlined),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(AppLocalizations.of(context).addPlayersToTiers),
          if (ref.watch(tierModeSessionProvider).title case final title?)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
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
            onManualPlayersChanged: () {
              _manualModified = true;
              ref.read(tierModeSessionProvider.notifier).markModified();
              setState(() {});
            },
            participatingTiers: ref
                .watch(tierModeSessionProvider)
                .participatingTiers,
            onTierParticipationChanged: (tier) {
              final current = ref.read(tierModeSessionProvider);
              final active = Set<int>.of(current.participatingTiers);
              if (!active.add(tier)) active.remove(tier);
              ref
                  .read(tierModeSessionProvider.notifier)
                  .setParticipatingTiers(active);
              ref.read(tierModeSessionProvider.notifier).markModified();
              setState(() {});
            },
            onPresenceChanged: () =>
                ref.read(tierModeSessionProvider.notifier).markModified(),
          ),
          TierSplitControls(
            weightControllers: _weightControllers,
            teamCountController: _teamsController,
            balanceCount: _balanceCount,
            onBalanceCountChanged: (value) =>
                setState(() => _balanceCount = value),
            onResetWeights: _resetWeights,
            onSplit: _split,
            onWeightChanged: () =>
                _weightControllers.asMap().forEach((index, controller) {
                  final weight = int.tryParse(controller.text.trim());
                  if (weight != null && weight >= 0) {
                    ref
                        .read(tierModeSessionProvider.notifier)
                        .updateWeight(index + 1, weight);
                  } else {
                    ref.read(tierModeSessionProvider.notifier).markModified();
                  }
                }),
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
