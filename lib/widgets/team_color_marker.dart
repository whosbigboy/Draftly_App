import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/team.dart';
import '../models/team_color.dart';

class TeamColorMarker extends StatelessWidget {
  const TeamColorMarker({super.key, required this.team, this.onPressed});

  final Team team;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final color = team.color;
    final marker = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.isMulticolor ? null : Color(color.argb),
            gradient: color.isMulticolor
                ? const LinearGradient(
                    colors: [
                      Colors.red,
                      Colors.orange,
                      Colors.yellow,
                      Colors.green,
                      Colors.blue,
                      Colors.purple,
                    ],
                  )
                : null,
            border: Border.all(
              color: color.isDark ? Colors.white70 : Colors.black54,
              width: 1,
            ),
          ),
        ),
        Positioned(
          right: -2,
          bottom: -2,
          child: Icon(
            Icons.colorize,
            size: 12,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
    if (onPressed == null) {
      return SizedBox(width: 32, height: 32, child: Center(child: marker));
    }
    final label = AppLocalizations.of(context).changeTeamColor(
      team.name ?? AppLocalizations.of(context).teamNumber(team.number),
    );
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        key: ValueKey('change_team_color_${team.id ?? team.number}'),
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(width: 48, height: 48, child: Center(child: marker)),
      ),
    );
  }
}
