import 'package:flutter/material.dart';

import '../models/team.dart';
import '../models/team_color.dart';

class TeamRosterCard extends StatelessWidget {
  const TeamRosterCard({
    super.key,
    required this.team,
    required this.teamName,
    required this.showTiers,
    required this.playersCountLabel,
    required this.tierLabel,
  });

  final Team team;
  final String teamName;
  final bool showTiers;
  final String playersCountLabel;
  final String Function(int tier) tierLabel;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: team.color.isMulticolor
                        ? null
                        : Color(team.color.argb),
                    gradient: team.color.isMulticolor
                        ? const LinearGradient(
                            colors: [
                              Colors.red,
                              Colors.yellow,
                              Colors.green,
                              Colors.blue,
                            ],
                          )
                        : null,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    teamName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              playersCountLabel,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Divider(),
            for (final player in team.players)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  player.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: showTiers && player.tier != null
                    ? Text(
                        tierLabel(player.tier!),
                        style: Theme.of(context).textTheme.bodySmall,
                      )
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}
