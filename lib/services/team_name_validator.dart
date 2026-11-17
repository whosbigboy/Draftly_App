class TeamNameValidation {
  const TeamNameValidation({this.normalized, this.error});

  final String? normalized;
  final String? error;
}

class TeamNameValidator {
  const TeamNameValidator();

  static const maxLength = 24;

  String normalize(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  TeamNameValidation validate({
    required String value,
    required Iterable<String> existingNames,
    String? ignoreName,
  }) {
    final normalized = normalize(value);
    if (normalized.isEmpty) {
      return const TeamNameValidation(error: 'Название не может быть пустым');
    }
    if (normalized.runes.length > maxLength) {
      return TeamNameValidation(
        error: 'Максимум $maxLength символов',
      );
    }

    final duplicate = existingNames.any((name) {
      final candidate = normalize(name).toLowerCase();
      final ignored = ignoreName == null
          ? false
          : normalize(ignoreName).toLowerCase() == candidate;
      return !ignored && candidate == normalized.toLowerCase();
    });
    if (duplicate) {
      return const TeamNameValidation(error: 'Название уже используется');
    }

    for (final rune in normalized.runes) {
      final isLatin = (rune >= 65 && rune <= 90) ||
          (rune >= 97 && rune <= 122);
      final isCyrillic = (rune >= 0x0400 && rune <= 0x04FF);
      final isDigit = rune >= 48 && rune <= 57;
      final isSpace = rune == 32;
      final isEmoji = rune >= 0x1F000;
      if (!isLatin && !isCyrillic && !isDigit && !isSpace && !isEmoji) {
        return const TeamNameValidation(error: 'Недопустимый символ');
      }
    }
    return TeamNameValidation(normalized: normalized);
  }
}
