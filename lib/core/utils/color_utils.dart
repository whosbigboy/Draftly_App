import 'package:flutter/material.dart';

/// Разбирает цвет вида `#RRGGBB`; при ошибке возвращает [fallback].
Color parseHexColor(String hex, {Color fallback = const Color(0xFF808080)}) {
  final normalized = hex.trim().replaceFirst('#', '');
  if (normalized.length != 6) return fallback;
  final value = int.tryParse(normalized, radix: 16);
  if (value == null) return fallback;
  return Color(0xFF000000 | value);
}

/// Контрастный цвет текста для [color].
Color contrastColor(Color color) =>
    color.computeLuminance() > 0.45 ? Colors.black : Colors.white;
