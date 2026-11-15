class Player {
  const Player({
    required this.name,
    this.tier,
  });

  final String name;
  final int? tier;

  Player copyWith({
    String? name,
    int? tier,
  }) {
    return Player(
      name: name ?? this.name,
      tier: tier ?? this.tier,
    );
  }

  @override
  String toString() => name;
}
