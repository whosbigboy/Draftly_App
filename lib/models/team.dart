import 'player.dart';

class Team {
  const Team({
    required this.number,
    required this.players,
    this.strength = 0,
  });

  final int number;
  final List<Player> players;
  final int strength;

  int get playerCount => players.length;

  Team copyWith({
    int? number,
    List<Player>? players,
    int? strength,
  }) {
    return Team(
      number: number ?? this.number,
      players: List.unmodifiable(players ?? this.players),
      strength: strength ?? this.strength,
    );
  }
}
