class Player {
  const Player({required this.name, this.tier, this.id});

  final String name;
  final int? tier;
  final String? id;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'tier': tier};

  factory Player.fromJson(Map<String, Object?> json) {
    final name = json['name'];
    final tier = json['tier'];
    final id = json['id'];
    if (name is! String ||
        (tier != null && tier is! int) ||
        (id != null && id is! String)) {
      throw const FormatException('Invalid player data');
    }
    return Player(name: name, tier: tier as int?, id: id as String?);
  }

  Player copyWith({String? name, int? tier, String? id}) {
    return Player(
      name: name ?? this.name,
      tier: tier ?? this.tier,
      id: id ?? this.id,
    );
  }

  @override
  String toString() => name;
}
