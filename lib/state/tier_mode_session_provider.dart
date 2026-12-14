import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/player.dart';
import '../models/tier_list.dart';
import '../models/tier_list_document.dart';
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
    this.participatingTiers = const {},
    this.source,
    this.isModified = false,
  });

  final TierListDocument? document;
  final Map<int, List<Player>> tiers;
  final Map<int, int> weights;
  final Set<int> participatingTiers;
  final String? source;
  final bool isModified;

  String? get title => document?.title;
  bool get canSaveToLibrary => source == 'file' && document != null;
}

class TierModeSessionController extends Notifier<TierModeSessionState> {
  @override
  TierModeSessionState build() => const TierModeSessionState();

  Future<TierModeFile?> pickFile() =>
      ref.read(tierModeFileServiceProvider).pickAndParse();

  Future<TierModeFile> parsePath(String path) =>
      ref.read(tierModeFileServiceProvider).parsePath(path);

  void replaceFromFile(
    TierModeFile file, {
    Map<int, int> weightOverrides = const {},
    String source = 'file',
  }) {
    final tiers = <int, List<Player>>{
      for (var index = 1; index <= 5; index++)
        index: [
          for (final player in file.tierList.tiers[index] ?? const <Player>[])
            player.copyWith(id: 'tier-player-${_nextPlayerId++}'),
        ],
    };
    final definitions = file.document.tiers;
    final hasNumeric = definitions.any(
      (tier) => int.tryParse(tier.label) != null,
    );
    final hasNonNumeric = definitions.any(
      (tier) => int.tryParse(tier.label) == null,
    );
    final weights = <int, int>{
      for (var index = 1; index <= 5; index++) index: index,
    };
    final participating = <int>{};
    for (var index = 0; index < definitions.length; index++) {
      final label = int.tryParse(definitions[index].label);
      final tier = label != null && label >= 1 && label <= 5
          ? label
          : index + 1;
      if (tier > 5) continue;
      weights[tier] =
          weightOverrides[tier] ??
          (label != null && label >= 1 && label <= 5 ? label : index + 1);
      if (!hasNumeric ||
          !hasNonNumeric ||
          (label != null && label >= 1 && label <= 5)) {
        participating.add(tier);
      }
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
      participatingTiers: Set.unmodifiable(participating),
      source: source,
    );
  }

  void replaceFromDocument(TierListDocument document) {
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
      source: 'library',
    );
  }

  void markModified() {
    if (!state.isModified) {
      state = TierModeSessionState(
        document: state.document,
        tiers: state.tiers,
        weights: state.weights,
        participatingTiers: state.participatingTiers,
        source: state.source,
        isModified: true,
      );
    }
  }

  void setParticipatingTiers(Set<int> tiers) {
    state = TierModeSessionState(
      document: state.document,
      tiers: state.tiers,
      weights: state.weights,
      participatingTiers: Set.unmodifiable(tiers),
      source: state.source,
      isModified: state.isModified,
    );
  }

  void updateTiers(Map<int, List<Player>> tiers) {
    state = TierModeSessionState(
      document: state.document,
      tiers: {
        for (final entry in tiers.entries)
          entry.key: List.unmodifiable(entry.value),
      },
      weights: state.weights,
      participatingTiers: state.participatingTiers,
      source: state.source,
      isModified: true,
    );
  }

  void updateWeight(int tier, int weight) {
    state = TierModeSessionState(
      document: state.document,
      tiers: state.tiers,
      weights: Map.unmodifiable({...state.weights, tier: weight}),
      participatingTiers: state.participatingTiers,
      source: state.source,
      isModified: true,
    );
  }

  int _nextPlayerId = 0;
}
