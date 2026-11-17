import 'player.dart';
import 'team_color.dart';

class Team {
  const Team({
    required this.number,
    required this.players,
    this.strength = 0,
    this.id,
    this.name,
    this.color = TeamColor.blue,
    this.isCustomName = false,
  });

  final int number;
  final List<Player> players;
  final int strength;
  final int? id;
  final String? name;
  final TeamColor color;
  final bool isCustomName;

  int get playerCount => players.length;

  Team copyWith({
    int? number,
    List<Player>? players,
    int? strength,
    int? id,
    String? name,
    TeamColor? color,
    bool? isCustomName,
  }) {
    return Team(
      number: number ?? this.number,
      players: List.unmodifiable(players ?? this.players),
      strength: strength ?? this.strength,
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      isCustomName: isCustomName ?? this.isCustomName,
    );
  }
}
