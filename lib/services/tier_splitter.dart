import 'dart:math';

import '../models/player.dart';
import '../models/split_result.dart';
import '../models/team.dart';
import '../models/team_color.dart';

class TierSplitter {
  TierSplitter({Random? random, this.attempts = 500})
    : _random = random ?? Random();

  final Random _random;
  final int attempts;

  SplitResult split({
    required List<Player> players,
    required Map<int, int> weights,
    required int teamCount,
    bool balancePlayerCount = true,
  }) {
    if (teamCount < 2 || teamCount > players.length) {
      throw ArgumentError.value(teamCount, 'teamCount');
    }
    final shuffled = List<Player>.of(players)..shuffle(_random);
    shuffled.sort(
      (a, b) => (weights[b.tier] ?? 0).compareTo(weights[a.tier] ?? 0),
    );
    final buckets = List.generate(teamCount, (_) => <Player>[]);
    final sums = List.filled(teamCount, 0);

    for (final player in shuffled) {
      var minLength = 0;
      if (balancePlayerCount) {
        minLength = buckets[0].length;
        for (var i = 1; i < teamCount; i++) {
          if (buckets[i].length < minLength) minLength = buckets[i].length;
        }
      }
      final candidates = <int>[];
      var minimum = 0;
      for (var i = 0; i < teamCount; i++) {
        if (balancePlayerCount && buckets[i].length != minLength) continue;
        if (candidates.isEmpty || sums[i] < minimum) minimum = sums[i];
        candidates.add(i);
      }
      final tied = [
        for (final i in candidates)
          if (sums[i] == minimum) i,
      ];
      final index = tied[_random.nextInt(tied.length)];
      buckets[index].add(player);
      sums[index] += weights[player.tier] ?? 0;
    }

    var best = _score(buckets, weights, balancePlayerCount);
    for (var attempt = 0; attempt < attempts; attempt++) {
      final first = _random.nextInt(teamCount);
      final second = _random.nextInt(teamCount);
      if (first == second ||
          buckets[first].isEmpty ||
          buckets[second].isEmpty) {
        continue;
      }
      final left = _random.nextInt(buckets[first].length);
      final right = _random.nextInt(buckets[second].length);
      final candidate = List.generate(
        teamCount,
        (index) => List<Player>.of(buckets[index]),
      );
      final player = candidate[first][left];
      candidate[first][left] = candidate[second][right];
      candidate[second][right] = player;
      final score = _score(candidate, weights, balancePlayerCount);
      if (score < best) {
        for (var index = 0; index < teamCount; index++) {
          buckets[index]
            ..clear()
            ..addAll(candidate[index]);
        }
        best = score;
      }
    }

    return SplitResult(
      teams: List.generate(
        teamCount,
        (index) => Team(
          number: index + 1,
          id: index + 1,
          players: List.unmodifiable(buckets[index]),
          strength: _sum(buckets[index], weights),
          color:
              TeamColorData.defaultOrder[index <
                      TeamColorData.defaultOrder.length
                  ? index
                  : index % TeamColorData.defaultOrder.length],
          name: 'Команда ${index + 1}',
        ),
        growable: false,
      ),
    );
  }

  int _score(
    List<List<Player>> buckets,
    Map<int, int> weights,
    bool balancePlayerCount,
  ) {
    final sums = buckets.map((bucket) => _sum(bucket, weights)).toList();
    final spread = sums.reduce(max) - sums.reduce(min);
    final counts = buckets.map((bucket) => bucket.length).toList();
    final countSpread = counts.reduce(max) - counts.reduce(min);
    return spread * 1000 + (balancePlayerCount ? countSpread : 0);
  }

  int _sum(List<Player> players, Map<int, int> weights) {
    return players.fold(0, (sum, player) => sum + (weights[player.tier] ?? 0));
  }
}
