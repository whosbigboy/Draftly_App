import 'package:draftly_app/services/schedule_name_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const validator = ScheduleNameValidator();

  test('trims whitespace and accepts names up to 40 characters', () {
    final result = validator.validate('  Practice  ');

    expect(result.name, 'Practice');
    expect(result.isValid, isTrue);
    expect(validator.validate('a' * 40).isValid, isTrue);
  });

  test('rejects empty names and names longer than 40 characters', () {
    expect(validator.validate('   ').error, ScheduleNameError.empty);
    expect(validator.validate('a' * 41).error, ScheduleNameError.tooLong);
  });

  test('detects duplicates case-insensitively and allows current name', () {
    expect(
      validator.validate('draft', existingNames: ['Draft']).error,
      ScheduleNameError.duplicate,
    );
    expect(
      validator
          .validate(
            'Draft',
            existingNames: ['Draft', 'Other'],
            excludingName: 'Draft',
          )
          .isValid,
      isTrue,
    );
  });
}
