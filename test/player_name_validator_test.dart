import 'package:draftly_app/services/player_name_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const validator = PlayerNameValidator();

  test(
    'normalizes whitespace and accepts names with punctuation and emoji',
    () {
      final result = validator.validate(
        value: '  Alex   (A) ⚽  ',
        existingNames: const [],
      );

      expect(result.normalized, 'Alex (A) ⚽');
      expect(result.isValid, isTrue);
      expect(result.hasDuplicate, isFalse);
    },
  );

  test('rejects empty and overlong names', () {
    expect(
      validator.validate(value: '   ', existingNames: const []).error,
      'empty',
    );
    expect(
      validator
          .validate(value: List.filled(31, 'x').join(), existingNames: const [])
          .error,
      'tooLong',
    );
  });

  test('warns about duplicate names but leaves them valid', () {
    final result = validator.validate(
      value: 'ALEX',
      existingNames: const ['Alex'],
    );

    expect(result.isValid, isTrue);
    expect(result.hasDuplicate, isTrue);
  });
}
