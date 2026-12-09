import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/match.dart';
import '../models/team.dart';
import '../models/team_color.dart';
import '../services/player_statistics_calculator.dart';
import '../state/match_scores_provider.dart';

class PlayerStatisticsTables extends StatelessWidget {
  const PlayerStatisticsTables({
    super.key,
    required this.statistics,
    required this.teams,
    required this.matchesWithScoresFrom,
  });

  final PlayerStatistics statistics;
  final List<Team> teams;
  final List<Match> Function(Map<int, Match>) matchesWithScoresFrom;

  Team _teamForId(int id) {
    return teams.firstWhere(
      (team) => (team.id ?? team.number) == id,
      orElse: () => teams.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        _PlayerStatisticsTableCard(
          title: l10n.topScorers,
          rows: statistics.topScorers,
          allRows: statistics.allScorers,
          tableId: 'scorers',
          teamsColumnTitle: l10n.team,
          metricColumnTitle: l10n.goals,
          metric: (row) => row.goals,
          l10n: l10n,
          teamForId: _teamForId,
          onShowAll: () => _showAll(
            context,
            title: l10n.topScorers,
            tableId: 'scorers',
            metric: (row) => row.goals,
            metricColumnTitle: l10n.goals,
            teamsColumnTitle: l10n.team,
          ),
        ),
        const SizedBox(height: 8),
        _PlayerStatisticsTableCard(
          title: l10n.topAssisters,
          rows: statistics.topAssisters,
          allRows: statistics.allAssisters,
          tableId: 'assisters',
          teamsColumnTitle: l10n.team,
          metricColumnTitle: l10n.assists,
          metric: (row) => row.assists,
          l10n: l10n,
          teamForId: _teamForId,
          onShowAll: () => _showAll(
            context,
            title: l10n.topAssisters,
            tableId: 'assisters',
            metric: (row) => row.assists,
            metricColumnTitle: l10n.assists,
            teamsColumnTitle: l10n.team,
          ),
        ),
      ],
    );
  }

  Future<void> _showAll(
    BuildContext context, {
    required String title,
    required String tableId,
    required int Function(PlayerStatisticsRow) metric,
    required String metricColumnTitle,
    required String teamsColumnTitle,
  }) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Consumer(
        builder: (context, ref, _) {
          final matches = matchesWithScoresFrom(ref.watch(matchScoresProvider));
          final currentStatistics = const PlayerStatisticsCalculator()
              .calculate(teams: teams, matches: matches);
          final currentRows = tableId == 'scorers'
              ? currentStatistics.allScorers
              : currentStatistics.allAssisters;
          final l10n = AppLocalizations.of(context);
          return Dialog.fullscreen(
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: l10n.close,
                          child: IconButton(
                            key: const ValueKey('player_stats_close'),
                            tooltip: l10n.close,
                            constraints: const BoxConstraints.tightFor(
                              width: 48,
                              height: 48,
                            ),
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            icon: const Icon(Icons.close),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Table(
                      columnWidths: const {
                        0: FixedColumnWidth(24),
                        1: FlexColumnWidth(2.2),
                        2: FlexColumnWidth(1.7),
                        3: FixedColumnWidth(38),
                        4: FixedColumnWidth(36),
                      },
                      defaultVerticalAlignment:
                          TableCellVerticalAlignment.middle,
                      children: [
                        TableRow(
                          children: [
                            Text(
                              '#',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            _StatisticsHeader(label: l10n.player),
                            _StatisticsHeader(label: teamsColumnTitle),
                            _StatisticsHeader(
                              label: l10n.gamesPlayed,
                              center: true,
                            ),
                            _StatisticsHeader(
                              label: metricColumnTitle,
                              center: true,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.builder(
                      key: const ValueKey('expanded_player_stats_list'),
                      itemCount: currentRows.length,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Table(
                          columnWidths: const {
                            0: FixedColumnWidth(24),
                            1: FlexColumnWidth(2.2),
                            2: FlexColumnWidth(1.7),
                            3: FixedColumnWidth(38),
                            4: FixedColumnWidth(36),
                          },
                          defaultVerticalAlignment:
                              TableCellVerticalAlignment.middle,
                          children: [
                            _playerStatisticsRow(
                              context: context,
                              place: index + 1,
                              row: currentRows[index],
                              metricValue: metric(currentRows[index]),
                              teamForId: _teamForId,
                              maxPlayerNameLines: 2,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PlayerStatisticsTableCard extends StatelessWidget {
  const _PlayerStatisticsTableCard({
    required this.title,
    required this.rows,
    required this.allRows,
    required this.tableId,
    required this.teamsColumnTitle,
    required this.metricColumnTitle,
    required this.metric,
    required this.l10n,
    required this.teamForId,
    required this.onShowAll,
  });

  final String title;
  final List<PlayerStatisticsRow> rows;
  final List<PlayerStatisticsRow> allRows;
  final String tableId;
  final String teamsColumnTitle;
  final String metricColumnTitle;
  final int Function(PlayerStatisticsRow) metric;
  final AppLocalizations l10n;
  final VoidCallback onShowAll;
  final Team Function(int) teamForId;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              key: ValueKey('player_stats_heading_$tableId'),
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    title,
                    key: ValueKey('player_stats_title_$tableId'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (allRows.length > rows.length)
                  Flexible(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        key: ValueKey('show_all_$tableId'),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.padded,
                          minimumSize: const Size(48, 48),
                          textStyle: Theme.of(context).textTheme.labelMedium,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: onShowAll,
                        child: Text(
                          l10n.showAll,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  l10n.noPlayerStatistics,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              Table(
                columnWidths: const {
                  0: FixedColumnWidth(24),
                  1: FlexColumnWidth(2.2),
                  2: FlexColumnWidth(1.7),
                  3: FixedColumnWidth(38),
                  4: FixedColumnWidth(36),
                },
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    children: [
                      Text('#', style: Theme.of(context).textTheme.labelSmall),
                      _StatisticsHeader(label: l10n.player),
                      _StatisticsHeader(label: teamsColumnTitle),
                      _StatisticsHeader(label: l10n.gamesPlayed, center: true),
                      _StatisticsHeader(label: metricColumnTitle, center: true),
                    ],
                  ),
                  for (var index = 0; index < rows.length; index++)
                    _playerStatisticsRow(
                      context: context,
                      place: index + 1,
                      row: rows[index],
                      metricValue: metric(rows[index]),
                      teamForId: teamForId,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _StatisticsHeader extends StatelessWidget {
  const _StatisticsHeader({required this.label, this.center = false});

  final String label;
  final bool center;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: center ? TextAlign.center : TextAlign.start,
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}

TableRow _playerStatisticsRow({
  required BuildContext context,
  required int place,
  required PlayerStatisticsRow row,
  required int metricValue,
  required Team Function(int) teamForId,
  int maxPlayerNameLines = 1,
}) {
  final team = teamForId(row.teamId);
  return TableRow(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Text(
          '$place',
          key: ValueKey('player_stats_place_${row.playerId}'),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Text(
          row.playerName,
          key: ValueKey('player_stats_name_${row.playerId}'),
          maxLines: maxPlayerNameLines,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: team.color.isMulticolor ? null : Color(team.color.argb),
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
              ),
            ),
            Expanded(
              child: Text(
                team.name ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      Text('${row.played}', textAlign: TextAlign.center),
      Text(
        '$metricValue',
        key: ValueKey('player_stats_metric_${row.playerId}'),
        textAlign: TextAlign.center,
      ),
    ],
  );
}
