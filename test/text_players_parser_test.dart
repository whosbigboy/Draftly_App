import 'package:flutter_test/flutter_test.dart';

import 'package:draftly_app/services/text_players_parser.dart';

void main() {
  const parser = TextPlayersParser();

  test('parses names separated by newlines, commas and semicolons', () {
    final players = parser.parse('  Аня\r\nБорис, Вика; Глеб\n');

    expect(players.map((player) => player.name).toList(), [
      'Аня',
      'Борис',
      'Вика',
      'Глеб',
    ]);
  });

  test('ignores empty and whitespace-only entries', () {
    final players = parser.parse(' \n; ,\r\nОлег\n\n');

    expect(players.map((player) => player.name), ['Олег']);
  });
}
