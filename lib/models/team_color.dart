enum TeamColor {
  blue,
  green,
  orange,
  red,
  yellow,
  purple,
  pink,
  turquoise,
  white,
  black,
  multicolor,
}

extension TeamColorData on TeamColor {
  String get id => switch (this) {
    TeamColor.blue => 'blue',
    TeamColor.green => 'green',
    TeamColor.orange => 'orange',
    TeamColor.red => 'red',
    TeamColor.yellow => 'yellow',
    TeamColor.purple => 'purple',
    TeamColor.pink => 'pink',
    TeamColor.turquoise => 'turquoise',
    TeamColor.white => 'white',
    TeamColor.black => 'black',
    TeamColor.multicolor => 'multicolor',
  };

  bool get isMulticolor => this == TeamColor.multicolor;

  int get argb {
    switch (this) {
      case TeamColor.blue:
        return 0xFF1976D2;
      case TeamColor.green:
        return 0xFF98E86B;
      case TeamColor.orange:
        return 0xFFFF8A30;
      case TeamColor.red:
        return 0xFFE53935;
      case TeamColor.yellow:
        return 0xFFFFD54F;
      case TeamColor.purple:
        return 0xFF7E57C2;
      case TeamColor.pink:
        return 0xFFF06292;
      case TeamColor.turquoise:
        return 0xFF26C6DA;
      case TeamColor.white:
        return 0xFFFFFFFF;
      case TeamColor.black:
        return 0xFF212121;
      case TeamColor.multicolor:
        return 0xFF1976D2;
    }
  }

  bool get isDark => isMulticolor
      ? true
      : ((argb >> 16 & 0xff) * 299 +
                    (argb >> 8 & 0xff) * 587 +
                    (argb & 0xff) * 114) /
                1000 <
            128;

  String localizedName(String languageCode) {
    if (languageCode == 'ru') {
      switch (this) {
        case TeamColor.blue:
          return 'синие';
        case TeamColor.green:
          return 'салатовые';
        case TeamColor.orange:
          return 'оранжевые';
        case TeamColor.red:
          return 'красные';
        case TeamColor.yellow:
          return 'жёлтые';
        case TeamColor.purple:
          return 'фиолетовые';
        case TeamColor.pink:
          return 'розовые';
        case TeamColor.turquoise:
          return 'бирюзовые';
        case TeamColor.white:
          return 'белые';
        case TeamColor.black:
          return 'чёрные';
        case TeamColor.multicolor:
          return 'разноцветные';
      }
    }
    switch (this) {
      case TeamColor.blue:
        return 'Blue';
      case TeamColor.green:
        return 'Light green';
      case TeamColor.orange:
        return 'Orange';
      case TeamColor.red:
        return 'Red';
      case TeamColor.yellow:
        return 'Yellow';
      case TeamColor.purple:
        return 'Purple';
      case TeamColor.pink:
        return 'Pink';
      case TeamColor.turquoise:
        return 'Turquoise';
      case TeamColor.white:
        return 'White';
      case TeamColor.black:
        return 'Black';
      case TeamColor.multicolor:
        return 'Multicolor';
    }
  }

  static const defaultOrder = [
    TeamColor.blue,
    TeamColor.green,
    TeamColor.orange,
    TeamColor.red,
    TeamColor.yellow,
    TeamColor.purple,
    TeamColor.pink,
    TeamColor.turquoise,
    TeamColor.white,
    TeamColor.black,
  ];

  static TeamColor fromId(String id) {
    return switch (id) {
      'blue' => TeamColor.blue,
      'green' => TeamColor.green,
      'orange' => TeamColor.orange,
      'red' => TeamColor.red,
      'yellow' => TeamColor.yellow,
      'purple' => TeamColor.purple,
      'pink' => TeamColor.pink,
      'turquoise' => TeamColor.turquoise,
      'white' => TeamColor.white,
      'black' => TeamColor.black,
      'multicolor' => TeamColor.multicolor,
      _ => throw FormatException('Unknown team color id: $id'),
    };
  }
}
