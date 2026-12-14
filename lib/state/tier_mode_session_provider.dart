import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/player.dart';
import '../models/tier_list.dart';
import '../models/tier_list_document.dart';
import '../services/tier_list_operations.dart';
import '../services/tier_mode_file_service.dart';
import 'tier_presence_provider.dart';

final tierModeFileServiceProvider = Provider<TierModeFileService>(
  (ref) => const PlatformTierModeFileService(),
);

final tierModeSessionProvider =
    NotifierProvider<TierModeSessionController, TierModeSessionState>(
      TierModeSessionController.new,
    );

class TierModeSessionState {
  const TierModeSessionState({
    this.document,
    this.tiers = const {},
    this.weights = const {},
    this.source,
    this.isModified = false,
  });

  final TierListDocument? document;
  final Map<int, List<Player>> tiers;
  final Map<int, int> weights;
  final String? source;
  final bool isModified;

  String? get title => document?.title;
  bool get canSaveToLibrary =>
      document != null && (source == 'file' || isModified);
}

class TierModeSessionController extends Notifier<TierModeSessionState> {
  @override
  TierModeSessionState build() => const TierModeSessionState();

  Future<TierModeFile?> pickFile() =>
      ref.read(tierModeFileServiceProvider).pickAndParse();

  void replaceFromFile(
    TierModeFile file, {
    Map<int, int> weightOverrides = const {},
    String source = 'file',
  }) {
    final reservedIds = {for (final id in file.document.items.keys) id};
    final usedIds = <String>{};
    final tiers = <int, List<Player>>{};
    for (var index = 1; index <= 5; index++) {
      final players = <Player>[];
      for (final player in file.tierList.tiers[index] ?? const <Player>[]) {
        var id = player.id;
        if (id == null || id.isEmpty || usedIds.contains(id)) {
          do {
            id = 'tier-player-${_nextPlayerId++}';
          } while (usedIds.contains(id) || reservedIds.contains(id));
        }
        usedIds.add(id);
        players.add(player.copyWith(id: id));
      }
      tiers[index] = players;
    }
    final definitions = file.document.tiers;
    final weights = <int, int>{
      for (var index = 1; index <= 5; index++) index: index,
    };
    for (var index = 0; index < definitions.length; index++) {
      final label = int.tryParse(definitions[index].label);
      final tier = label != null && label >= 1 && label <= 5
          ? label
          : index + 1;
      if (tier > 5) continue;
      weights[tier] =
          weightOverrides[tier] ??
          (label != null && label >= 1 && label <= 5 ? label : index + 1);
    }
    ref
        .read(tierPresenceProvider.notifier)
        .setPresentPlayers(
          tiers.values.expand((players) => players).map((player) => player.id!),
        );
    state = TierModeSessionState(
      document: file.document,
      tiers: {
        for (final entry in tiers.entries)
          entry.key: List.unmodifiable(entry.value),
      },
      weights: Map.unmodifiable(weights),
      source: source,
    );
  }

  void replaceFromDocument(
    TierListDocument document, {
    Map<int, int> weightOverrides = const {},
  }) {
    final tiers = <int, List<Player>>{
      for (var index = 1; index <= 5; index++) index: <Player>[],
    };
    for (var index = 0; index < document.tiers.length; index++) {
      final definition = document.tiers[index];
      final label = int.tryParse(definition.label);
      final tier = label != null && label >= 1 && label <= 5
          ? label
          : index + 1;
      if (tier > 5) continue;
      for (final itemId in definition.itemIds) {
        final item = document.items[itemId];
        if (item != null) {
          tiers[tier]!.add(Player(name: item.text, tier: tier, id: itemId));
        }
      }
    }
    replaceFromFile(
      TierModeFile(
        document: document,
        tierList: TierList(tiers: tiers),
        fileName: document.title,
      ),
      weightOverrides: weightOverrides,
      source: 'library',
    );
  }

  void markModified() {
    if (!state.isModified) {
      state = _copy(isModified: true);
    }
  }

  void updateTiers(Map<int, List<Player>> tiers) {
    state = _copy(
      tiers: {
        for (final entry in tiers.entries)
          entry.key: List.unmodifiable(entry.value),
      },
      isModified: true,
    );
  }

  void updateWeight(int tier, int weight) {
    state = _copy(
      weights: Map.unmodifiable({...state.weights, tier: weight}),
      isModified: true,
    );
  }

  void markSaved(TierListDocument saved) {
    state = TierModeSessionState(
      document: saved,
      tiers: state.tiers,
      weights: state.weights,
      source: 'library',
    );
  }

  /// Собирает документ библиотеки из текущего состояния сессии: правки
  /// состава тиров, переименования и добавления попадают в результат.
  TierListDocument buildDocument() {
    final base = state.document;
    if (base == null) {
      throw StateError('Tier mode session has no document.');
    }
    final definitions = <int, TierDefinition>{};
    final skippedItemIds = <String>{};
    for (var index = 0; index < base.tiers.length; index++) {
      final definition = base.tiers[index];
      final label = int.tryParse(definition.label);
      final tier = label != null && label >= 1 && label <= 5
          ? label
          : index + 1;
      if (tier > 5) {
        skippedItemIds.addAll(definition.itemIds);
        continue;
      }
      definitions.putIfAbsent(tier, () => definition);
    }
    final items = <String, TierItem>{};
    final tiers = <TierDefinition>[];
    final usedIds = <String>{};
    for (var index = 1; index <= 5; index++) {
      final players = state.tiers[index] ?? const <Player>[];
      final ids = <String>[];
      for (final player in players) {
        final id = player.id!;
        if (!usedIds.add(id)) continue;
        ids.add(id);
        final existing = base.items[id];
        items[id] = existing != null
            ? existing.copyWith(text: player.name)
            : TierItem(id: id, text: player.name);
      }
      final definition =
          definitions[index] ??
          TierDefinition(
            id: 'tier-$index',
            label: '$index',
            colorHex: TierListOperations.defaultTierColors[index - 1],
            height: 64,
            itemIds: const [],
          );
      tiers.add(definition.copyWith(itemIds: ids));
    }
    final pool = <String>[];
    for (final id in base.pool) {
      if (usedIds.contains(id) || !base.items.containsKey(id)) continue;
      pool.add(id);
      items[id] = base.items[id]!;
    }
    for (final id in skippedItemIds) {
      final item = base.items[id];
      if (item == null || usedIds.contains(id) || pool.contains(id)) continue;
      pool.add(id);
      items[id] = item;
    }
    return base.copyWith(
      tiers: tiers,
      items: items,
      pool: pool,
      updatedAt: DateTime.now(),
    );
  }

  TierModeSessionState _copy({
    Map<int, List<Player>>? tiers,
    Map<int, int>? weights,
    bool? isModified,
  }) => TierModeSessionState(
    document: state.document,
    tiers: tiers ?? state.tiers,
    weights: weights ?? state.weights,
    source: state.source,
    isModified: isModified ?? state.isModified,
  );

  int _nextPlayerId = 0;
}
