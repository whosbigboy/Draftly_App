import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/player.dart';
import '../models/tier_list.dart';
import '../models/tier_list_document.dart';
import '../services/player_name_validator.dart';
import '../state/tier_lists_provider.dart';
import '../state/tier_mode_session_provider.dart';
import '../state/tier_presence_provider.dart';
import '../widgets/player_rename_dialog.dart';
import '../widgets/tier_editor.dart';
import '../widgets/tier_split_controls.dart';
import 'result_screen.dart';
import 'tier_lists_screen.dart';

class TierModeScreen extends ConsumerStatefulWidget {
  const TierModeScreen({super.key, this.initialDocument});

  final TierListDocument? initialDocument;

  @override
  ConsumerState<TierModeScreen> createState() => _TierModeScreenState();
}

class _TierModeScreenState extends ConsumerState<TierModeScreen> {
  final _weightControllers = List.generate(
    5,
    (index) => TextEditingController(text: '${index + 1}'),
  );
  final _teamsController = TextEditingController(text: '2');
  bool _balanceCount = true;
  bool _loading = true;
  Map<int, List<Player>> _tiers = {
    for (var index = 1; index <= 5; index++) index: <Player>[],
  };
  final _addControllers = List.generate(5, (_) => TextEditingController());
  final Set<int> _editingTiers = {};
  int _nextPlayerId = 0;

  int get _totalPlayerCount =>
      _tiers.values.fold<int>(0, (count, players) => count + players.length);

  Map<int, int> get _currentWeights {
    final weights = <int, int>{};
    for (var index = 0; index < _weightControllers.length; index++) {
      final weight = int.tryParse(_weightControllers[index].text.trim());
      if (weight != null && weight >= 0) weights[index + 1] = weight;
    }
    return weights;
  }

  String _createPlayerId() {
    final used = <String>{
      for (final player in _tiers.values.expand((players) => players))
        player.id!,
      ...?ref.read(tierModeSessionProvider).document?.items.keys,
    };
    late String id;
    do {
      id = 'tier-player-${_nextPlayerId++}';
    } while (used.contains(id));
    return id;
  }

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final preferences = await SharedPreferences.getInstance();
    final overrides = <int, int>{};
    for (var index = 0; index < 5; index++) {
      final weight = preferences.getInt('tier_weight_${index + 1}');
      if (weight != null) overrides[index + 1] = weight;
    }
    if (!mounted) return;
    final document = widget.initialDocument;
    if (document != null) {
      ref
          .read(tierModeSessionProvider.notifier)
          .replaceFromDocument(document, weightOverrides: overrides);
    }
    _applySession();
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    for (final controller in _weightControllers) {
      controller.dispose();
    }
    _teamsController.dispose();
    for (final controller in _addControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _applySession() {
    if (!mounted) return;
    final session = ref.read(tierModeSessionProvider);
    _tiers = {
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
    setState(() {});
  }

  void _split() {
    final l10n = AppLocalizations.of(context);
    final weights = <int, int>{};
    for (var index = 0; index < 5; index++) {
      final weight = int.tryParse(_weightControllers[index].text.trim());
      if (weight == null || weight < 0) {
        _error(l10n.invalidTierWeight);
        return;
      }
      weights[index + 1] = weight;
    }
    final present = ref.read(tierPresenceProvider);
    final tiers = <int, List<Player>>{
      for (var index = 1; index <= 5; index++)
        index: _tiers[index]!
            .where((player) => present.contains(player.id))
            .toList(),
    };
    final list = TierList(tiers: tiers, weights: weights);
    final playerCount = list.rankedPlayers.length;
    if (playerCount == 0) {
      _error(l10n.noActivePlayers);
      return;
    }
    _saveWeights();
    final teamCount = int.tryParse(_teamsController.text.trim());
    if (teamCount == null || teamCount < 2 || teamCount > playerCount) {
      _error(l10n.teamCountRangeError(playerCount));
      return;
    }
    final names = <String>{};
    for (final player in list.rankedPlayers) {
      if (!names.add(player.name.toLowerCase())) {
        _error(l10n.duplicatePlayerNamesError);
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
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveWeights() async {
    final preferences = await SharedPreferences.getInstance();
    for (var index = 0; index < 5; index++) {
      final weight = int.tryParse(_weightControllers[index].text.trim());
      if (weight != null) {
        await preferences.setInt('tier_weight_${index + 1}', weight);
      }
    }
  }

  Future<void> _resetWeights() async {
    final preferences = await SharedPreferences.getInstance();
    for (var index = 0; index < 5; index++) {
      await preferences.remove('tier_weight_${index + 1}');
      ref
          .read(tierModeSessionProvider.notifier)
          .updateWeight(index + 1, index + 1);
    }
    if (!mounted) return;
    ref.read(tierModeSessionProvider.notifier).markModified();
    for (var index = 0; index < 5; index++) {
      _weightControllers[index].text = '${index + 1}';
    }
    setState(() {});
  }

  Future<bool> _confirmReplace(AppLocalizations l10n) async {
    if (!ref.read(tierModeSessionProvider).isModified) return true;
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
    return confirmed == true;
  }

  Future<void> _openTiersFile() async {
    final l10n = AppLocalizations.of(context);
    try {
      final file = await ref.read(tierModeSessionProvider.notifier).pickFile();
      if (file == null || !mounted) return;
      if (!await _confirmReplace(l10n) || !mounted) return;
      ref
          .read(tierModeSessionProvider.notifier)
          .replaceFromFile(file, weightOverrides: _currentWeights);
      _applySession();
    } on Object {
      _error(l10n.tierListImportError);
    }
  }

  Future<void> _chooseAnotherTierList() async {
    final l10n = AppLocalizations.of(context);
    final document = await Navigator.of(context).push<TierListDocument>(
      MaterialPageRoute<TierListDocument>(
        builder: (_) => const TierListsScreen(selecting: true),
      ),
    );
    if (!mounted || document == null) return;
    if (!await _confirmReplace(l10n) || !mounted) return;
    ref
        .read(tierModeSessionProvider.notifier)
        .replaceFromDocument(document, weightOverrides: _currentWeights);
    _applySession();
  }

  Future<void> _saveToLibrary() async {
    final l10n = AppLocalizations.of(context);
    if (ref.read(tierModeSessionProvider).document == null) return;
    try {
      final document = ref
          .read(tierModeSessionProvider.notifier)
          .buildDocument();
      final saved = await ref.read(tierListsProvider.notifier).save(document);
      if (!mounted) return;
      ref.read(tierModeSessionProvider.notifier).markSaved(saved);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.tierListSaved)));
    } on Object {
      _error(l10n.tierListSaveError);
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
      _tiers[tier]!.removeWhere((item) => item.id == player.id);
      ref.read(tierModeSessionProvider.notifier).updateTiers(_tiers);
      ref.read(tierPresenceProvider.notifier).remove(player.id!);
    });
  }

  void _addPlayer(int tier, String rawName) {
    final l10n = AppLocalizations.of(context);
    final validation = const PlayerNameValidator().validate(
      value: rawName,
      existingNames: _tiers.values
          .expand((players) => players)
          .map((player) => player.name),
    );
    if (validation.error != null) {
      _error(
        validation.error == 'tooLong'
            ? l10n.playerNameTooLong
            : l10n.playerNameRequired,
      );
      return;
    }
    if (validation.hasDuplicate) {
      _error(l10n.playerNameDuplicate);
      return;
    }
    final name = validation.normalized;
    setState(() {
      ref.read(tierModeSessionProvider.notifier).markModified();
      final player = Player(name: name, tier: tier, id: _createPlayerId());
      _tiers[tier]!.add(player);
      ref.read(tierModeSessionProvider.notifier).updateTiers(_tiers);
      ref.read(tierPresenceProvider.notifier).add(player.id!);
      _addControllers[tier - 1].clear();
    });
  }

  Future<void> _renamePlayer(Player player) async {
    final existingPlayers = _tiers.values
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
      ref.read(tierModeSessionProvider.notifier).updateTiers(_tiers);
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
              ref.read(tierModeSessionProvider.notifier).updateTiers(_tiers);
            });
          },
        ),
      ),
    );
  }

  void _replacePlayer(String id, Player replacement) {
    for (final players in _tiers.values) {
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
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(tierModeSessionProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.teamsFromTierList),
        actions: [
          if (session.canSaveToLibrary)
            IconButton(
              tooltip: l10n.saveToMyTierLists,
              onPressed: _saveToLibrary,
              icon: const Icon(Icons.bookmark_add_outlined),
            ),
          IconButton(
            tooltip: l10n.loadTierListFile,
            onPressed: _openTiersFile,
            icon: const Icon(Icons.folder_open_outlined),
          ),
          Semantics(
            label: l10n.anotherTiersFile,
            button: true,
            child: IconButton(
              tooltip: l10n.anotherTiersFile,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _chooseAnotherTierList,
              icon: const Icon(Icons.list_alt_outlined),
            ),
          ),
        ],
      ),
      body: session.document == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.tierModeNoList, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _openTiersFile,
                      icon: const Icon(Icons.folder_open_outlined),
                      label: Text(l10n.loadTierListFile),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _chooseAnotherTierList,
                      icon: const Icon(Icons.list_alt_outlined),
                      label: Text(l10n.anotherTiersFile),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(l10n.addPlayersToTiers),
                if (session.title case final title?)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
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
                      child: _PresentPlayersCounter(total: _totalPlayerCount),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TierEditor(
                  tiers: _tiers,
                  editingTiers: _editingTiers,
                  addControllers: _addControllers,
                  onEditTier: _editTier,
                  onDeletePlayer: _deletePlayer,
                  onRenamePlayer: _renamePlayer,
                  onAddPlayer: _addPlayer,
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
                  onWeightChanged: () => _weightControllers.asMap().forEach((
                    index,
                    controller,
                  ) {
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
  const _PresentPlayersCounter({required this.total});

  final int total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final present = ref.watch(
      tierPresenceProvider.select((players) => players.length),
    );
    return Text(
      AppLocalizations.of(context).presentPlayers(present, total),
      style: Theme.of(context).textTheme.titleSmall,
    );
  }
}
