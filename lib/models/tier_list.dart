import 'player.dart';

class TierList {
  TierList({
    Map<int, List<Player>>? tiers,
    List<Player>? unranked,
    Map<int, int>? weights,
  })  : tiers = {
          for (var tier = 1; tier <= 5; tier++)
            tier: List.unmodifiable(tiers?[tier] ?? const <Player>[]),
        },
        unranked = List.unmodifiable(unranked ?? const <Player>[]),
        weights = {
          for (var tier = 1; tier <= 5; tier++) tier: weights?[tier] ?? tier,
        };

  final Map<int, List<Player>> tiers;
  final List<Player> unranked;
  final Map<int, int> weights;

  List<Player> get rankedPlayers => [
        for (var tier = 1; tier <= 5; tier++) ...tiers[tier]!,
      ];

  List<Player> get allPlayers => [...rankedPlayers, ...unranked];

  TierList copyWith({
    Map<int, List<Player>>? tiers,
    List<Player>? unranked,
    Map<int, int>? weights,
  }) {
    return TierList(
      tiers: tiers ?? this.tiers,
      unranked: unranked ?? this.unranked,
      weights: weights ?? this.weights,
    );
  }
}
