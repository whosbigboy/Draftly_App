import '../models/team_color.dart';

String defaultTeamName({
  required int number,
  required TeamColor color,
  required bool nameByColor,
  required String languageCode,
}) {
  if (nameByColor) {
    final colorName = color.localizedName(languageCode);
    if (languageCode == 'ru') return _uppercase(colorName);
    return '${colorName.isEmpty ? colorName : colorName[0].toUpperCase()}${colorName.substring(1)}';
  }
  return languageCode == 'ru' ? 'Команда $number' : 'Team $number';
}

String _uppercase(String value) =>
    value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';
