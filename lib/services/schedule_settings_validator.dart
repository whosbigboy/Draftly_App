class ScheduleSettingsValidator {
  const ScheduleSettingsValidator();

  static String? roundsError(String text) {
    final value = int.tryParse(text.trim());
    if (value == null) return 'required';
    if (value < 1 || value > 10) return 'range';
    return null;
  }

  static String? fieldsError(String text, int maximum) {
    final value = int.tryParse(text.trim());
    if (value == null) return 'required';
    if (value < 1 || value > maximum) return 'range';
    return null;
  }

  static int clampRounds(int value) => value < 1
      ? 1
      : value > 10
      ? 10
      : value;

  static int clampFields(int value, int maximum) => value < 1
      ? 1
      : value > maximum
      ? maximum
      : value;
}
