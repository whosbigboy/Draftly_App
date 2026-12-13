import '../models/player.dart';
import '../models/tier_list_document.dart';

class TierWeightSetting {
  const TierWeightSetting({
    required this.tierId,
    required this.position,
    required this.weight,
    required this.participates,
  });

  final String tierId;
  final int position;
  final int weight;
  final bool participates;

  TierWeightSetting copyWith({int? weight, bool? participates}) =>
      TierWeightSetting(
        tierId: tierId,
        position: position,
        weight: weight ?? this.weight,
        participates: participates ?? this.participates,
      );
}

class PreparedTierSplit {
  const PreparedTierSplit({required this.players, required this.weights});

  final List<Player> players;
  final Map<int, int> weights;
}

class TierSplitPreparation {
  const TierSplitPreparation();

  List<TierWeightSetting> defaultSettings(List<TierDefinition> tiers) {
    final labels = tiers
        .map((tier) => int.tryParse(tier.label.trim()))
        .toList();
    final allNumeric =
        labels.isNotEmpty && labels.every((label) => label != null);
    final noneNumeric = labels.every((label) => label == null);
    return [
      for (var index = 0; index < tiers.length; index++)
        TierWeightSetting(
          tierId: tiers[index].id,
          position: index + 1,
          weight: allNumeric
              ? labels[index]!
              : noneNumeric
              ? tiers.length - index
              : labels[index] ?? tiers.length - index,
          participates: allNumeric || noneNumeric || labels[index] != null,
        ),
    ];
  }

  List<TierWeightSetting> flipWeights(List<TierWeightSetting> settings) {
    final reversedWeights = settings
        .map((setting) => setting.weight)
        .toList()
        .reversed
        .toList();
    return [
      for (var index = 0; index < settings.length; index++)
        settings[index].copyWith(weight: reversedWeights[index]),
    ];
  }

  PreparedTierSplit prepare({
    required TierListDocument document,
    required List<TierWeightSetting> tierSettings,
    required Set<String> presentItemIds,
    bool poolParticipates = false,
    int poolWeight = 0,
  }) {
    final byTierId = {
      for (final setting in tierSettings) setting.tierId: setting,
    };
    final weights = <int, int>{
      for (final setting in tierSettings) setting.position: setting.weight,
      0: poolWeight,
    };
    final players = <Player>[];
    for (var index = 0; index < document.tiers.length; index++) {
      final tier = document.tiers[index];
      final setting = byTierId[tier.id];
      if (setting == null || !setting.participates) continue;
      for (final id in tier.itemIds) {
        final item = document.items[id];
        if (item == null || !presentItemIds.contains(id)) continue;
        players.add(Player(name: item.text, tier: setting.position, id: id));
      }
    }
    if (poolParticipates) {
      for (final id in document.pool) {
        final item = document.items[id];
        if (item == null || !presentItemIds.contains(id)) continue;
        players.add(Player(name: item.text, tier: 0, id: id));
      }
    }
    return PreparedTierSplit(
      players: List.unmodifiable(players),
      weights: Map.unmodifiable(weights),
    );
  }
}
