class TeamNameValidation {
  const TeamNameValidation({this.normalized, this.error});

  final String? normalized;

  /// Код ошибки: `empty`, `tooLong`, `duplicate` или `invalidCharacter`.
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
      return const TeamNameValidation(error: 'empty');
    }
    if (normalized.runes.length > maxLength) {
      return const TeamNameValidation(error: 'tooLong');
    }

    final duplicate = existingNames.any((name) {
      final candidate = normalize(name).toLowerCase();
      final ignored = ignoreName == null
          ? false
          : normalize(ignoreName).toLowerCase() == candidate;
      return !ignored && candidate == normalized.toLowerCase();
    });
    if (duplicate) {
      return const TeamNameValidation(error: 'duplicate');
    }

    for (final rune in normalized.runes) {
      final isLatin = (rune >= 65 && rune <= 90) || (rune >= 97 && rune <= 122);
      final isCyrillic = (rune >= 0x0400 && rune <= 0x04FF);
      final isDigit = rune >= 48 && rune <= 57;
      final isSpace = rune == 32;
      final isEmoji = rune >= 0x1F000;
      final isPunctuation = const {
        0x2D, // -
        0x2E, // .
        0x2C, // ,
        0x27, // '
        0x28, // (
        0x29, // )
        0x26, // &
        0x5F, // _
        0x2116, // №
      }.contains(rune);
      if (!isLatin &&
          !isCyrillic &&
          !isDigit &&
          !isSpace &&
          !isEmoji &&
          !isPunctuation) {
        return const TeamNameValidation(error: 'invalidCharacter');
      }
    }
    return TeamNameValidation(normalized: normalized);
  }
}
