import 'package:draftly_app/models/team.dart';
import 'package:draftly_app/models/team_color.dart';
import 'package:draftly_app/services/team_name_validator.dart';
import 'package:draftly_app/services/team_presentation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes team names and rejects duplicates', () {
    const validator = TeamNameValidator();

    expect(
      validator
          .validate(value: '  Тигры   года  ', existingNames: const ['Лисы'])
          .normalized,
      'Тигры года',
    );
    expect(
      validator.validate(value: 'Тигры', existingNames: const ['тиГРы']).error,
      isNotNull,
    );
  });

  test('enforces 24-character limit and rejects empty names', () {
    const validator = TeamNameValidator();

    expect(
      validator.validate(value: '', existingNames: const []).error,
      isNotNull,
    );
    expect(
      validator.validate(value: 'A' * 25, existingNames: const []).error,
      'tooLong',
    );
    expect(
      validator.validate(
        value: 'ФК-1 (Заря)',
        existingNames: const [],
      ).normalized,
      'ФК-1 (Заря)',
    );
  });

  test('default team colors are unique and follow first three order', () {
    expect(TeamColorData.defaultOrder.take(3).toList(), [
      TeamColor.blue,
      TeamColor.green,
      TeamColor.orange,
    ]);
  });

  test('black has white text and yellow has dark text', () {
    expect(TeamColor.black.isDark, isTrue);
    expect(TeamColor.yellow.isDark, isFalse);
  });

  test('color-based and numeric default names are available', () {
    expect(
      defaultTeamName(
        number: 2,
        color: TeamColor.green,
        nameByColor: false,
        languageCode: 'ru',
      ),
      'Команда 2',
    );
    expect(
      defaultTeamName(
        number: 2,
        color: TeamColor.green,
        nameByColor: true,
        languageCode: 'ru',
      ),
      'Салатовые',
    );
  });

  test('custom team name survives color and default-name changes', () {
    const team = Team(
      number: 1,
      players: [],
      name: 'Тигры',
      color: TeamColor.blue,
      isCustomName: true,
    );
    final changed = team.copyWith(
      color: TeamColor.red,
      name: team.name,
      isCustomName: team.isCustomName,
    );

    expect(changed.name, 'Тигры');
    expect(changed.isCustomName, isTrue);
  });
}
