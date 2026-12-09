import 'package:flutter/material.dart';

import '../models/team.dart';
import '../models/team_color.dart';

class ResultTeamCard extends StatelessWidget {
  const ResultTeamCard({
    super.key,
    required this.team,
    required this.showStrength,
    required this.onColorPressed,
    required this.onRenamePressed,
  });

  final Team team;
  final bool showStrength;
  final VoidCallback onColorPressed;
  final VoidCallback onRenamePressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: team.color.isMulticolor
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
                color: team.color.isMulticolor ? null : Color(team.color.argb),
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  InkWell(
                    onTap: onColorPressed,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: team.color.isMulticolor
                            ? const LinearGradient(
                                colors: [
                                  Colors.red,
                                  Colors.orange,
                                  Colors.green,
                                  Colors.blue,
                                ],
                              )
                            : null,
                        color: team.color.isMulticolor
                            ? null
                            : Color(team.color.argb),
                        border: Border.all(
                          color: team.color.isDark
                              ? Colors.white
                              : Colors.black,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      team.name ?? 'Команда ${team.number}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: team.color.isDark ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Переименовать',
                    onPressed: onRenamePressed,
                    icon: Icon(
                      Icons.edit,
                      color: team.color.isDark ? Colors.white : Colors.black,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            ...team.players.map(
              (player) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  child: Text(player.tier?.toString() ?? '${team.number}'),
                ),
                title: Text(player.name),
              ),
            ),
            Text('Игроков: ${team.playerCount}'),
            if (showStrength) Text('Сумма силы: ${team.strength}'),
          ],
        ),
      ),
    );
  }
}
