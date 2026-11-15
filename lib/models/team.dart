import 'player.dart';

class Team {
  const Team({
    required this.number,
    required this.players,
  });

  final int number;
  final List<Player> players;

  int get playerCount => players.length;

  Team copyWith({
    int? number,
    List<Player>? players,
  }) {
    return Team(
      number: number ?? this.number,
      players: List.unmodifiable(players ?? this.players),
    );
  }
}
