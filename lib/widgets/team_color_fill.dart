import 'package:flutter/material.dart';

import '../models/team_color.dart';

/// Радужный градиент для «разноцветной» команды.
const multicolorGradient = LinearGradient(
  colors: [
    Colors.red,
    Colors.orange,
    Colors.yellow,
    Colors.green,
    Colors.blue,
    Colors.purple,
  ],
);

/// Заливка маркера команды: цвет или `null` для радужного градиента.
Color? teamColorFill(TeamColor color) =>
    color.isMulticolor ? null : Color(color.argb);

/// Градиент маркера команды или `null` для обычного цвета.
LinearGradient? teamColorGradient(TeamColor color) =>
    color.isMulticolor ? multicolorGradient : null;
