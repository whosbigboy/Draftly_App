import 'package:flutter/material.dart';

import '../models/standing_row.dart';
import '../models/team.dart';
import '../models/team_color.dart';

class TeamStandingsTable extends StatelessWidget {
  const TeamStandingsTable({
    super.key,
    required this.standings,
    required this.teamForId,
    required this.hasResults,
    required this.languageCode,
    required this.onTeamNamePressed,
  });

  final List<StandingRow> standings;
  final Team Function(int) teamForId;
  final bool hasResults;
  final String languageCode;
  final ValueChanged<Team> onTeamNamePressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Table(
            columnWidths: const {
              0: FixedColumnWidth(28),
              1: FlexColumnWidth(),
              2: FixedColumnWidth(26),
              3: FixedColumnWidth(24),
              4: FixedColumnWidth(24),
              5: FixedColumnWidth(24),
              6: FixedColumnWidth(34),
              7: FixedColumnWidth(38),
            },
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                children: [
                  const Text('#', textAlign: TextAlign.center),
                  Text(languageCode == 'ru' ? 'Команда' : 'Team'),
                  Text(
                    languageCode == 'ru' ? 'И' : 'P',
                    textAlign: TextAlign.center,
                  ),
                  const Text('W', textAlign: TextAlign.center),
                  const Text('D', textAlign: TextAlign.center),
                  const Text('L', textAlign: TextAlign.center),
                  Text(
                    languageCode == 'ru' ? 'РМ' : 'GD',
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    languageCode == 'ru' ? 'Очки' : 'Pts',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
              ...standings.asMap().entries.map((entry) {
                final row = entry.value;
                final team = teamForId(row.teamId);
                return TableRow(
                  decoration: hasResults && entry.key == 0
                      ? BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer
                              .withValues(alpha: 0.35),
                        )
                      : null,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('${row.place}', textAlign: TextAlign.center),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            margin: const EdgeInsets.only(right: 5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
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
                              color: team.color.isMulticolor
                                  ? null
                                  : Color(team.color.argb),
                            ),
                          ),
                          Expanded(
                            child: InkWell(
                              key: ValueKey(
                                'rename_standings_team_${team.id ?? team.number}',
                              ),
                              onTap: () => onTeamNamePressed(team),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Text(
                                  team.name ?? 'Команда ${team.number}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text('${row.played}', textAlign: TextAlign.center),
                    Text('${row.wins}', textAlign: TextAlign.center),
                    Text('${row.draws}', textAlign: TextAlign.center),
                    Text('${row.losses}', textAlign: TextAlign.center),
                    Text('${row.goalDifference}', textAlign: TextAlign.center),
                    Text('${row.points}', textAlign: TextAlign.center),
                  ],
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
