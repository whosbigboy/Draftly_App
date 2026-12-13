import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/player.dart';
import '../models/tier_list_document.dart';
import '../services/tier_list_repository.dart';
import '../services/tier_split_preparation.dart';
import '../state/tier_lists_provider.dart';
import '../widgets/player_rename_dialog.dart';
import 'result_screen.dart';
import 'tier_lists_screen.dart';

class TierModeScreen extends ConsumerWidget {
  const TierModeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final snapshot = ref.watch(tierListsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.teamsFromTierList)),
      body: snapshot.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.scheduleLoadError),
              TextButton(
                onPressed: () => ref.read(tierListsProvider.notifier).refresh(),
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
        data: (data) => _TierListSelectionBody(
          documents: data.lists,
          onLoadFile: () => _loadFile(context, ref),
          onOpen: (document) => _open(context, document, fromFile: false),
          onOpenLibrary: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const TierListsScreen()),
          ),
        ),
      ),
    );
  }

  Future<void> _loadFile(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    try {
      final document = await ref
          .read(tierListImportServiceProvider)
          .pickAndParse();
      if (!context.mounted || document == null) return;
      if (document.tiers.length > TierListDocument.maxTiers) {
        _showMessage(context, l10n.tierLimitReached);
        return;
      }
      if (document.items.length > TierListDocument.maxItems) {
        _showMessage(context, l10n.itemLimitReached);
        return;
      }
      _open(context, document, fromFile: true);
    } on FormatException catch (error) {
      if (context.mounted) {
        _showMessage(context, '${l10n.tierListImportError}: ${error.message}');
      }
    } on Object {
      if (context.mounted) _showMessage(context, l10n.tierListImportError);
    }
  }

  void _open(
    BuildContext context,
    TierListDocument document, {
    required bool fromFile,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TierTeamsScreen(document: document, fromFile: fromFile),
      ),
    );
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _TierListSelectionBody extends StatelessWidget {
  const _TierListSelectionBody({
    required this.documents,
    required this.onLoadFile,
    required this.onOpen,
    required this.onOpenLibrary,
  });

  final List<TierListDocument> documents;
  final VoidCallback onLoadFile;
  final ValueChanged<TierListDocument> onOpen;
  final VoidCallback onOpenLibrary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: onLoadFile,
            icon: const Icon(Icons.upload_file),
            label: Text(l10n.loadTierListFile),
          ),
        ),
        if (documents.isEmpty) ...[
          const SizedBox(height: 32),
          const Icon(Icons.leaderboard_outlined, size: 56),
          const SizedBox(height: 12),
          Text(
            l10n.tierListPickerEmpty,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: onOpenLibrary,
              child: Text(l10n.openTierListConstructor),
            ),
          ),
        ] else ...[
          const SizedBox(height: 12),
          for (final document in documents)
            _TierListChoiceCard(
              document: document,
              onTap: () => onOpen(document),
            ),
        ],
      ],
    );
  }
}

class _TierListChoiceCard extends StatelessWidget {
  const _TierListChoiceCard({required this.document, required this.onTap});

  final TierListDocument document;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                document.title,
                style: Theme.of(context).textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.tierListStats(
                  document.items.length,
                  document.tiers.length,
                ),
              ),
              const SizedBox(height: 10),
              _TierColorStrip(tiers: document.tiers),
            ],
          ),
        ),
      ),
    );
  }
}

class _TierColorStrip extends StatelessWidget {
  const _TierColorStrip({required this.tiers});

  final List<TierDefinition> tiers;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: SizedBox(
      height: 8,
      child: Row(
        children: [
          for (final tier in tiers)
            Expanded(child: ColoredBox(color: _parseColor(tier.colorHex))),
        ],
      ),
    ),
  );
}

class TierTeamsScreen extends ConsumerStatefulWidget {
  const TierTeamsScreen({
    super.key,
    required this.document,
    required this.fromFile,
  });

  final TierListDocument document;
  final bool fromFile;

  @override
  ConsumerState<TierTeamsScreen> createState() => _TierTeamsScreenState();
}

class _TierTeamsScreenState extends ConsumerState<TierTeamsScreen> {
  static const _preparation = TierSplitPreparation();

  late final List<TierWeightSetting> _defaultSettings;
  late List<TierWeightSetting> _settings;
  late final List<TextEditingController> _weightControllers;
  late final TextEditingController _poolWeightController;
  late final TextEditingController _teamCountController;
  late final Map<String, String> _names;
  late final Set<String> _presentIds;
  bool _poolParticipates = false;
  bool _balanceCount = true;
  bool _settingsLoaded = false;
  bool _savingToLibrary = false;
  bool _savedToLibrary = false;

  @override
  void initState() {
    super.initState();
    _names = {
      for (final entry in widget.document.items.entries)
        entry.key: entry.value.text,
    };
    _presentIds = Set.of(widget.document.items.keys);
    _defaultSettings = _preparation.defaultSettings(widget.document.tiers);
    _settings = List.of(_defaultSettings);
    _weightControllers = [
      for (final setting in _settings)
        TextEditingController(text: '${setting.weight}'),
    ];
    _poolWeightController = TextEditingController(text: '0');
    _teamCountController = TextEditingController(text: '2');
    _loadSavedSettings();
  }

  Future<void> _loadSavedSettings() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _settings = [
          for (var index = 0; index < _defaultSettings.length; index++)
            _defaultSettings[index].copyWith(
              weight:
                  preferences.getInt(_weightKey(index)) ??
                  _legacyWeight(index, preferences) ??
                  _defaultSettings[index].weight,
              participates:
                  preferences.getBool(_participationKey(index)) ??
                  _defaultSettings[index].participates,
            ),
        ];
        for (var index = 0; index < _settings.length; index++) {
          _weightControllers[index].text = '${_settings[index].weight}';
        }
        _poolParticipates = preferences.getBool(_poolParticipationKey) ?? false;
        _poolWeightController.text =
            '${preferences.getInt(_poolWeightKey) ?? 0}';
        _settingsLoaded = true;
      });
    } on Object {
      if (!mounted) return;
      setState(() => _settingsLoaded = true);
      _showMessage(AppLocalizations.of(context).tierSettingsLoadError);
    }
  }

  int? _legacyWeight(int index, SharedPreferences preferences) {
    final tierNumber = int.tryParse(widget.document.tiers[index].label.trim());
    if (tierNumber == null || tierNumber < 1 || tierNumber > 5) return null;
    return preferences.getInt('tier_weight_$tierNumber');
  }

  String _weightKey(int index) =>
      'tier_weight_${widget.document.id}_${widget.document.tiers[index].id}';
  String _participationKey(int index) =>
      'tier_participates_${widget.document.id}_${widget.document.tiers[index].id}';
  String get _poolParticipationKey =>
      'tier_pool_participates_${widget.document.id}';
  String get _poolWeightKey => 'tier_pool_weight_${widget.document.id}';

  @override
  void dispose() {
    for (final controller in _weightControllers) {
      controller.dispose();
    }
    _poolWeightController.dispose();
    _teamCountController.dispose();
    super.dispose();
  }

  Set<String> get _eligibleIds => {
    for (var index = 0; index < widget.document.tiers.length; index++)
      if (_settings[index].participates)
        ...widget.document.tiers[index].itemIds,
    if (_poolParticipates) ...widget.document.pool,
  }.intersection(widget.document.items.keys.toSet());

  int get _eligiblePresentCount =>
      _eligibleIds.intersection(_presentIds).length;

  void _togglePresent(String id) {
    setState(() {
      if (!_presentIds.add(id)) _presentIds.remove(id);
    });
  }

  void _setParticipation(int index, bool value) {
    setState(() {
      _settings[index] = _settings[index].copyWith(participates: value);
    });
  }

  void _flipStrength() {
    final flipped = _preparation.flipWeights(_settings);
    setState(() {
      _settings = flipped;
      for (var index = 0; index < flipped.length; index++) {
        _weightControllers[index].text = '${flipped[index].weight}';
      }
    });
  }

  Future<void> _renamePlayer(String id) async {
    final currentName = _names[id]!;
    final otherNames = _names.entries
        .where((entry) => entry.key != id)
        .map((entry) => entry.value);
    final value = await PlayerRenameDialog.show(
      context: context,
      player: Player(name: currentName, id: id),
      existingNames: otherNames,
    );
    if (value == null || !mounted) return;
    setState(() => _names[id] = value);
  }

  Future<void> _saveImportedList() async {
    if (_savingToLibrary || _savedToLibrary) return;
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final sourceTitle = widget.document.title.trim();
    final title = sourceTitle.isEmpty || sourceTitle == 'Tier list'
        ? l10n.defaultImportedTierListTitle(
            '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
          )
        : String.fromCharCodes(sourceTitle.runes.take(40));
    final document = widget.document.copyWith(
      id: 'imported-${now.microsecondsSinceEpoch}',
      title: title,
      items: {
        for (final entry in widget.document.items.entries)
          entry.key: entry.value.copyWith(text: _names[entry.key]),
      },
      createdAt: now,
      updatedAt: now,
    );
    setState(() => _savingToLibrary = true);
    try {
      await ref.read(tierListsProvider.notifier).save(document);
      if (!mounted) return;
      setState(() {
        _savedToLibrary = true;
        _savingToLibrary = false;
      });
      _showMessage(l10n.tierListSaved);
    } on TierListLimitException {
      if (mounted) {
        setState(() => _savingToLibrary = false);
        _showMessage(l10n.tierListLimitReached);
      }
    } on Object {
      if (mounted) {
        setState(() => _savingToLibrary = false);
        _showMessage(l10n.tierListSaveError);
      }
    }
  }

  Future<void> _split() async {
    final l10n = AppLocalizations.of(context);
    final weights = <int>[];
    for (var index = 0; index < _settings.length; index++) {
      final weight = int.tryParse(_weightControllers[index].text.trim());
      if (weight == null || weight < 0) {
        _showMessage(l10n.invalidTierWeight);
        return;
      }
      weights.add(weight);
    }
    final poolWeight = int.tryParse(_poolWeightController.text.trim());
    if (poolWeight == null || poolWeight < 0) {
      _showMessage(l10n.invalidTierWeight);
      return;
    }
    final teamCount = int.tryParse(_teamCountController.text.trim());
    if (_eligiblePresentCount == 0) {
      _showMessage(l10n.noActivePlayers);
      return;
    }
    if (teamCount == null || teamCount < 2) {
      _showMessage(l10n.invalidTeamCount);
      return;
    }
    if (teamCount > _eligiblePresentCount) {
      _showMessage(
        l10n.notEnoughPlayersForTeams(teamCount, _eligiblePresentCount),
      );
      return;
    }
    try {
      await _saveSettings(weights, poolWeight);
    } on Object {
      if (mounted) _showMessage(l10n.tierSettingsSaveError);
      return;
    }
    if (!mounted) return;
    final sessionDocument = widget.document.copyWith(
      items: {
        for (final entry in widget.document.items.entries)
          entry.key: entry.value.copyWith(text: _names[entry.key]),
      },
    );
    final prepared = _preparation.prepare(
      document: sessionDocument,
      tierSettings: [
        for (var index = 0; index < _settings.length; index++)
          _settings[index].copyWith(weight: weights[index]),
      ],
      presentItemIds: _presentIds,
      poolParticipates: _poolParticipates,
      poolWeight: poolWeight,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          players: prepared.players,
          teamCount: teamCount,
          weights: prepared.weights,
          balancePlayerCount: _balanceCount,
        ),
      ),
    );
  }

  Future<void> _saveSettings(List<int> weights, int poolWeight) async {
    final preferences = await SharedPreferences.getInstance();
    for (var index = 0; index < weights.length; index++) {
      await preferences.setInt(_weightKey(index), weights[index]);
      await preferences.setBool(
        _participationKey(index),
        _settings[index].participates,
      );
    }
    await preferences.setBool(_poolParticipationKey, _poolParticipates);
    await preferences.setInt(_poolWeightKey, poolWeight);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _playerTile(String id, {required bool participating}) {
    final color = Theme.of(context).colorScheme;
    return Opacity(
      opacity: participating ? 1 : 0.55,
      child: ListTile(
        key: ValueKey('tier_session_player_$id'),
        contentPadding: const EdgeInsets.only(left: 8, right: 4),
        leading: Checkbox(
          value: _presentIds.contains(id),
          onChanged: participating ? (_) => _togglePresent(id) : null,
        ),
        title: Text(
          _names[id] ?? '',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: participating
            ? null
            : Text(
                AppLocalizations.of(context).notParticipating,
                style: TextStyle(color: color.onSurfaceVariant),
              ),
        trailing: IconButton(
          tooltip: AppLocalizations.of(context).renamePlayer,
          onPressed: () => _renamePlayer(id),
          icon: const Icon(Icons.edit_outlined),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final eligibleIds = _eligibleIds;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.teamsFromTierList)),
      body: !_settingsLoaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.fromFile && !_savedToLibrary)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: FilledButton.tonalIcon(
                      onPressed: _savingToLibrary ? null : _saveImportedList,
                      icon: const Icon(Icons.bookmark_add_outlined),
                      label: Text(l10n.saveToMyTierLists),
                    ),
                  ),
                Text(
                  widget.document.title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    l10n.presentPlayers(
                      _eligiblePresentCount,
                      eligibleIds.length,
                    ),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                const SizedBox(height: 12),
                for (
                  var index = 0;
                  index < widget.document.tiers.length;
                  index++
                )
                  _tierSection(index),
                if (widget.document.pool.isNotEmpty) _poolSection(),
                const SizedBox(height: 12),
                _splitControls(),
              ],
            ),
    );
  }

  Widget _tierSection(int index) {
    final tier = widget.document.tiers[index];
    final setting = _settings[index];
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              secondary: CircleAvatar(
                radius: 13,
                backgroundColor: _parseColor(tier.colorHex),
              ),
              title: Text(tier.label),
              subtitle: Text(l10n.participatesInSplit),
              value: setting.participates,
              onChanged: (value) => _setParticipation(index, value),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                controller: _weightControllers[index],
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.tierWeight,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            for (final id in tier.itemIds)
              if (widget.document.items.containsKey(id))
                _playerTile(id, participating: setting.participates),
          ],
        ),
      ),
    );
  }

  Widget _poolSection() {
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
              secondary: const Icon(Icons.inbox_outlined),
              title: Text('${l10n.unranked} · ${widget.document.pool.length}'),
              subtitle: Text(l10n.unrankedParticipation),
              value: _poolParticipates,
              onChanged: (value) => setState(() => _poolParticipates = value),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                controller: _poolWeightController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.tierWeight,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            for (final id in widget.document.pool)
              if (widget.document.items.containsKey(id))
                _playerTile(id, participating: _poolParticipates),
          ],
        ),
      ),
    );
  }

  Widget _splitControls() {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _flipStrength,
            icon: const Icon(Icons.swap_vert),
            label: Text(l10n.flipStrength),
          ),
        ),
        TextField(
          controller: _teamCountController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: l10n.teamCountLabel,
            border: const OutlineInputBorder(),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.balancePlayerCountLabel),
          value: _balanceCount,
          onChanged: (value) => setState(() => _balanceCount = value),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _split,
          icon: const Icon(Icons.balance),
          label: Text(l10n.splitByStrength),
        ),
      ],
    );
  }
}

Color _parseColor(String value) {
  final hex = value.replaceFirst('#', '');
  final parsed = int.tryParse(hex, radix: 16);
  return parsed == null ? const Color(0xFF808080) : Color(0xFF000000 | parsed);
}
