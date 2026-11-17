import 'package:flutter_test/flutter_test.dart';

import 'package:draftly_app/services/schedule_settings_validator.dart';

void main() {
  test('rounds accept 1-10 and reject empty or out-of-range', () {
    expect(ScheduleSettingsValidator.roundsError(''), 'required');
    expect(ScheduleSettingsValidator.roundsError('0'), 'range');
    expect(ScheduleSettingsValidator.roundsError('11'), 'range');
    expect(ScheduleSettingsValidator.roundsError('1'), isNull);
    expect(ScheduleSettingsValidator.roundsError('10'), isNull);
  });

  test('fields accept 1-floor(teamCount/2)', () {
    expect(ScheduleSettingsValidator.fieldsError('', 1), 'required');
    expect(ScheduleSettingsValidator.fieldsError('0', 3), 'range');
    expect(ScheduleSettingsValidator.fieldsError('4', 3), 'range');
    expect(ScheduleSettingsValidator.fieldsError('1', 1), isNull);
    expect(ScheduleSettingsValidator.fieldsError('3', 3), isNull);
  });

  test('saved values are clamped to current limits', () {
    expect(ScheduleSettingsValidator.clampRounds(20), 10);
    expect(ScheduleSettingsValidator.clampRounds(0), 1);
    expect(ScheduleSettingsValidator.clampFields(20, 4), 4);
    expect(ScheduleSettingsValidator.clampFields(0, 4), 1);
  });
}
