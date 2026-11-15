import '../models/player.dart';

class TextPlayersParser {
  const TextPlayersParser();

  List<Player> parse(String text) {
    return text
        .split(RegExp(r'[\r\n,;]'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .map((name) => Player(name: name))
        .toList(growable: false);
  }
}
