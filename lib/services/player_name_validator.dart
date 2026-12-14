class PlayerNameValidation {
  const PlayerNameValidation({
    required this.normalized,
    required this.hasDuplicate,
    this.error,
  });

  final String normalized;
  final bool hasDuplicate;
  final String? error;

  bool get isValid => error == null && !hasDuplicate;
}

class PlayerNameValidator {
  const PlayerNameValidator();

  static const maxLength = 30;

  String normalize(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');

  PlayerNameValidation validate({
    required String value,
    required Iterable<String> existingNames,
    String? ignoreName,
  }) {
    final normalized = normalize(value);
    if (normalized.isEmpty) {
      return PlayerNameValidation(
        normalized: normalized,
        hasDuplicate: false,
        error: 'empty',
      );
    }
    if (normalized.runes.length > maxLength) {
      return PlayerNameValidation(
        normalized: normalized,
        hasDuplicate: false,
        error: 'tooLong',
      );
    }
    final ignored = ignoreName == null
        ? null
        : normalize(ignoreName).toLowerCase();
    final hasDuplicate = existingNames.any((name) {
      final candidate = normalize(name).toLowerCase();
      return candidate == normalized.toLowerCase() && candidate != ignored;
    });
    return PlayerNameValidation(
      normalized: normalized,
      hasDuplicate: hasDuplicate,
    );
  }
}
