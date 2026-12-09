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

  String playerIdAt(int index) {
    final player = players[index];
    return player.id ?? 'team:${id ?? number}:player:$index';
  }

  String? playerNameForId(String? playerId) {
    if (playerId == null) return null;
    for (var index = 0; index < players.length; index++) {
      if (playerIdAt(index) == playerId) return players[index].name;
    }
    return null;
  }

  Map<String, Object?> toJson() => {
    'id': id ?? number,
    'number': number,
    'name': name,
    'color': color.id,
    'isCustomName': isCustomName,
    'strength': strength,
    'players': [
      for (var index = 0; index < players.length; index++)
        {...players[index].toJson(), 'id': playerIdAt(index)},
    ],
  };

  factory Team.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final number = json['number'];
    final name = json['name'];
    final colorId = json['color'];
    final isCustomName = json['isCustomName'];
    final strength = json['strength'];
    final rawPlayers = json['players'];
    if (id is! int ||
        number is! int ||
        (name != null && name is! String) ||
        colorId is! String ||
        (isCustomName != null && isCustomName is! bool) ||
        (strength != null && strength is! int) ||
        rawPlayers is! List) {
      throw const FormatException('Invalid team data');
    }
    return Team(
      id: id,
      number: number,
      name: name as String?,
      color: TeamColorData.fromId(colorId),
      isCustomName: isCustomName as bool? ?? false,
      strength: strength as int? ?? 0,
      players: List.unmodifiable(
        rawPlayers.asMap().entries.map((entry) {
          final player = entry.value;
          if (player is! Map) {
            throw const FormatException('Invalid player data');
          }
          final decoded = Player.fromJson(Map<String, Object?>.from(player));
          return decoded.id == null
              ? decoded.copyWith(id: 'team:$id:player:${entry.key}')
              : decoded;
        }),
      ),
    );
  }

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
