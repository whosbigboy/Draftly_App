import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/team.dart';
import 'team_color_marker.dart';

class TeamRosterCard extends StatelessWidget {
  const TeamRosterCard({
    super.key,
    required this.team,
    required this.teamName,
    required this.showTiers,
    required this.playersCountLabel,
    required this.tierLabel,
    this.onRename,
    this.onColorPressed,
  });

  final Team team;
  final String teamName;
  final bool showTiers;
  final String playersCountLabel;
  final String Function(int tier) tierLabel;
  final VoidCallback? onRename;
  final VoidCallback? onColorPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TeamColorMarker(team: team, onPressed: onColorPressed),
                Expanded(
                  child: Text(
                    teamName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (onRename != null)
                  IconButton(
                    key: ValueKey(
                      'rename_schedule_team_${team.id ?? team.number}',
                    ),
                    tooltip: l10n.rename,
                    onPressed: onRename,
                    icon: const Icon(Icons.edit),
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
