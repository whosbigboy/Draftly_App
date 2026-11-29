enum ScheduleNameError { empty, tooLong, duplicate }

class ScheduleNameValidationResult {
  const ScheduleNameValidationResult({required this.name, this.error});

  final String name;
  final ScheduleNameError? error;

  bool get isValid => error == null;
}

class ScheduleNameValidator {
  const ScheduleNameValidator();

  static const maxLength = 40;

  ScheduleNameValidationResult validate(
    String input, {
    Iterable<String> existingNames = const [],
    String? excludingName,
  }) {
    final name = input.trim();
    if (name.isEmpty) {
      return ScheduleNameValidationResult(
        name: name,
        error: ScheduleNameError.empty,
      );
    }
    if (name.length > maxLength) {
      return ScheduleNameValidationResult(
        name: name,
        error: ScheduleNameError.tooLong,
      );
    }
    final normalized = name.toLowerCase();
    final excluded = excludingName?.trim().toLowerCase();
    if (existingNames.any(
      (existing) =>
          existing.trim().toLowerCase() == normalized &&
          existing.trim().toLowerCase() != excluded,
    )) {
      return ScheduleNameValidationResult(
        name: name,
        error: ScheduleNameError.duplicate,
      );
    }
    return ScheduleNameValidationResult(name: name);
  }
}
