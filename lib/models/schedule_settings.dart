class ScheduleSettings {
  const ScheduleSettings({this.rounds = 1, this.fieldCount = 1});

  final int rounds;
  final int fieldCount;

  Map<String, Object?> toJson() => {'rounds': rounds, 'fieldCount': fieldCount};

  factory ScheduleSettings.fromJson(Map<String, Object?> json) {
    final rounds = json['rounds'];
    final fieldCount = json['fieldCount'];
    if (rounds is! int || fieldCount is! int) {
      throw const FormatException('Invalid schedule settings');
    }
    return ScheduleSettings(rounds: rounds, fieldCount: fieldCount);
  }

  ScheduleSettings copyWith({int? rounds, int? fieldCount}) {
    return ScheduleSettings(
      rounds: rounds ?? this.rounds,
      fieldCount: fieldCount ?? this.fieldCount,
    );
  }
}
