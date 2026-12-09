import 'package:flutter/material.dart';

import '../models/team.dart';
import '../models/team_color.dart';

class TeamColorPicker extends StatelessWidget {
  const TeamColorPicker({
    super.key,
    required this.teams,
    required this.currentTeam,
    required this.onSelected,
  });

  final List<Team> teams;
  final Team currentTeam;
  final void Function(TeamColor selected, Team? occupiedBy) onSelected;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              locale == 'ru' ? 'Выбрать цвет команды' : 'Choose team color',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                ...TeamColor.values.map((color) {
                  Team? occupiedBy;
                  for (final team in teams) {
                    if (team.id != currentTeam.id && team.color == color) {
                      occupiedBy = team;
                      break;
                    }
                  }
                  final isOccupied = !color.isMulticolor && occupiedBy != null;
                  return InkWell(
                    onTap: () => onSelected(color, occupiedBy),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: color.isMulticolor
                                ? const LinearGradient(
                                    colors: [
                                      Colors.red,
                                      Colors.yellow,
                                      Colors.green,
                                      Colors.blue,
                                      Colors.purple,
                                    ],
                                  )
                                : null,
                            color: color.isMulticolor
                                ? null
                                : Color(color.argb),
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outline,
                            ),
                          ),
                          child: isOccupied
                              ? Icon(
                                  Icons.swap_horiz,
                                  color: color.isDark
                                      ? Colors.white
                                      : Colors.black,
                                )
                              : null,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          color.localizedName(locale),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
