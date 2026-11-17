class ScheduleSettings {
  const ScheduleSettings({
    this.rounds = 1,
    this.fieldCount = 1,
  });

  final int rounds;
  final int fieldCount;

  ScheduleSettings copyWith({
    int? rounds,
    int? fieldCount,
  }) {
    return ScheduleSettings(
      rounds: rounds ?? this.rounds,
      fieldCount: fieldCount ?? this.fieldCount,
    );
  }
}
