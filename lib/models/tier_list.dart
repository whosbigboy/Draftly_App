import 'player.dart';

class TierList {
  TierList({
    Map<int, List<Player>>? tiers,
    List<Player>? unranked,
    Map<int, int>? weights,
  }) : tiers = Map.unmodifiable({
         for (final tier in _tierNumbers(tiers))
           tier: List<Player>.unmodifiable(tiers?[tier] ?? const <Player>[]),
       }),
       unranked = List<Player>.unmodifiable(unranked ?? const <Player>[]),
       weights = Map.unmodifiable({
         for (final tier in {..._tierNumbers(tiers), ...?weights?.keys})
           tier: weights?[tier] ?? tier,
       });

  static List<int> _tierNumbers(Map<int, List<Player>>? tiers) {
    final numbers = tiers == null
        ? <int>{1, 2, 3, 4, 5}
        : Set<int>.of(tiers.keys);
    numbers.remove(0);
    return numbers.toList()..sort();
  }

  final Map<int, List<Player>> tiers;
  final List<Player> unranked;
  final Map<int, int> weights;

  List<Player> get rankedPlayers => [
    for (final tier in tiers.keys) ...tiers[tier]!,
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
