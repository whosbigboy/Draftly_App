class Player {
  const Player({required this.name, this.tier});

  final String name;
  final int? tier;

  Map<String, Object?> toJson() => {'name': name, 'tier': tier};

  factory Player.fromJson(Map<String, Object?> json) {
    final name = json['name'];
    final tier = json['tier'];
    if (name is! String || (tier != null && tier is! int)) {
      throw const FormatException('Invalid player data');
    }
    return Player(name: name, tier: tier as int?);
  }

  Player copyWith({String? name, int? tier}) {
    return Player(name: name ?? this.name, tier: tier ?? this.tier);
  }

  @override
  String toString() => name;
}
