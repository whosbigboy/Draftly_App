import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/match.dart';
import '../models/team.dart';
import '../models/team_color.dart';

class ScheduleMatchCard extends StatelessWidget {
  const ScheduleMatchCard({
    super.key,
    required this.match,
    required this.teamA,
    required this.teamB,
    required this.gameNumber,
    required this.onChangeScore,
    required this.onMarkPlayed,
    required this.onResetPlayed,
    required this.onEditGoal,
    this.fieldNumber,
  });

  final Match match;
  final Team teamA;
  final Team teamB;
  final int gameNumber;
  final int? fieldNumber;
  final void Function(Match, Team, int) onChangeScore;
  final ValueChanged<Match> onMarkPlayed;
  final ValueChanged<Match> onResetPlayed;
  final Future<void> Function(Match, Team, int, MatchGoal) onEditGoal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      key: ValueKey('schedule_match_${match.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      color: match.isPlayed
          ? Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.65)
          : null,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${l10n.game} $gameNumber',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  if (fieldNumber != null) const SizedBox(width: 8),
                  if (fieldNumber != null)
                    Text(
                      '${l10n.field} $fieldNumber',
                      maxLines: 1,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _TeamBadge(team: teamA)),
                  const SizedBox(width: 8),
                  Expanded(child: _TeamBadge(team: teamB)),
                ],
              ),
              Row(
                key: ValueKey('score_controls_${match.id}'),
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ScoreStepper(
                    match: match,
                    team: teamA,
                    onChangeScore: onChangeScore,
                  ),
                  SizedBox(
                    width: 8,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        ':',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  _ScoreStepper(
                    match: match,
                    team: teamB,
                    onChangeScore: onChangeScore,
                  ),
                ],
              ),
              if (match.scoreA == 0 && match.scoreB == 0 && !match.isPlayed)
                Center(
                  child: TextButton(
                    key: ValueKey('played_${match.id}'),
                    onPressed: () => onMarkPlayed(match),
                    child: Text(l10n.playedZeroZero),
                  ),
                )
              else if (match.scoreA == 0 &&
                  match.scoreB == 0 &&
                  match.isPlayed &&
                  match.goals.isEmpty)
                Center(
                  child: TextButton(
                    key: ValueKey('reset_played_${match.id}'),
                    onPressed: () => onResetPlayed(match),
                    child: Text(l10n.resetPlayed),
                  ),
                ),
              if (match.goals.isNotEmpty) const Divider(height: 1),
              _GoalSummaries(
                match: match,
                teamA: teamA,
                teamB: teamB,
                onEditGoal: onEditGoal,
              ),
              if (match.isFinished)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _finishedText(match, teamA, teamB, l10n),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamBadge extends StatelessWidget {
  const _TeamBadge({required this.team});

  final Team team;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _TeamColorMarker(team: team),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            team.name ?? l10n.teamNumber(team.number),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}

class _TeamColorMarker extends StatelessWidget {
  const _TeamColorMarker({required this.team, this.size = 14, this.markerKey});

  final Team team;
  final double size;
  final Key? markerKey;

  @override
  Widget build(BuildContext context) {
    final color = team.color;
    return Container(
      key: markerKey ?? ValueKey('goal_color_${team.id ?? team.number}'),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.isMulticolor ? null : Color(color.argb),
        gradient: color.isMulticolor
            ? const LinearGradient(
                colors: [Colors.red, Colors.orange, Colors.green, Colors.blue],
              )
            : null,
        border: Border.all(
          color: color.isDark ? Colors.white70 : Colors.black54,
          width: 1,
        ),
      ),
    );
  }
}

class _ScoreStepper extends StatelessWidget {
  const _ScoreStepper({
    required this.match,
    required this.team,
    required this.onChangeScore,
  });

  final Match match;
  final Team team;
  final void Function(Match, Team, int) onChangeScore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final teamId = team.id ?? team.number;
    final score = teamId == match.teamA ? match.scoreA : match.scoreB;
    return SizedBox(
      width: 120,
      child: Row(
        children: [
          Semantics(
            button: true,
            enabled: score > 0,
            label: l10n.removeGoalTeam(
              team.name ?? l10n.teamNumber(team.number),
            ),
            child: IconButton(
              key: ValueKey('score_${match.id}_${teamId}_minus'),
              onPressed: score > 0
                  ? () => onChangeScore(match, team, -1)
                  : null,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              icon: const Icon(Icons.remove),
            ),
          ),
          SizedBox(
            width: 24,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$score',
                key: ValueKey('score_${match.id}_${teamId}_value'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: match.isPlayed
                      ? Theme.of(context).colorScheme.onSurface
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            enabled: score < 99,
            label: l10n.addGoalTeam(team.name ?? l10n.teamNumber(team.number)),
            child: IconButton(
              key: ValueKey('score_${match.id}_${teamId}_plus'),
              onPressed: score < 99
                  ? () => onChangeScore(match, team, 1)
                  : null,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              icon: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalSummaries extends StatelessWidget {
  const _GoalSummaries({
    required this.match,
    required this.teamA,
    required this.teamB,
    required this.onEditGoal,
  });

  final Match match;
  final Team teamA;
  final Team teamB;
  final Future<void> Function(Match, Team, int, MatchGoal) onEditGoal;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      alignment: Alignment.topCenter,
      child: match.goals.isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _GoalTeamColumn(
                      match: match,
                      team: teamA,
                      onEditGoal: onEditGoal,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        12,
                        0,
                        12,
                        0,
                      ),
                      child: _GoalTeamColumn(
                        match: match,
                        team: teamB,
                        onEditGoal: onEditGoal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _GoalTeamColumn extends StatelessWidget {
  const _GoalTeamColumn({
    required this.match,
    required this.team,
    required this.onEditGoal,
  });

  final Match match;
  final Team team;
  final Future<void> Function(Match, Team, int, MatchGoal) onEditGoal;

  @override
  Widget build(BuildContext context) {
    final teamId = team.id ?? team.number;
    final goals = match.goals.where((goal) => goal.teamId == teamId).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < goals.length; index++)
          _GoalRow(
            match: match,
            team: team,
            teamGoalIndex: index,
            goal: goals[index],
            onEditGoal: onEditGoal,
          ),
      ],
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.match,
    required this.team,
    required this.teamGoalIndex,
    required this.goal,
    required this.onEditGoal,
  });

  final Match match;
  final Team team;
  final int teamGoalIndex;
  final MatchGoal goal;
  final Future<void> Function(Match, Team, int, MatchGoal) onEditGoal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final teamId = team.id ?? team.number;
    final scorer = goal.isOwnGoal
        ? l10n.ownGoalShort
        : team.playerNameForId(goal.scorerPlayerId) ?? l10n.authorNotSpecified;
    final assistant = goal.isOwnGoal
        ? null
        : team.playerNameForId(goal.assistPlayerId);
    final noScorer = !goal.isOwnGoal && goal.scorerPlayerId == null;
    return Semantics(
      button: team.players.isNotEmpty,
      label: '${l10n.goalNumber(teamGoalIndex + 1)}: $scorer',
      child: InkWell(
        key: ValueKey(
          'goal_entry_${match.id}_${team.id ?? team.number}_$teamGoalIndex',
        ),
        borderRadius: BorderRadius.circular(8),
        onTap: team.players.isEmpty
            ? null
            : () => onEditGoal(match, team, teamGoalIndex, goal),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: _TeamColorMarker(
                  team: team,
                  size: 12,
                  markerKey: ValueKey(
                    'goal_color_${match.id}_${teamId}_$teamGoalIndex',
                  ),
                ),
              ),
              const SizedBox(width: 5),
              if (noScorer)
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 3),
                  child: Icon(
                    Icons.sports_soccer,
                    size: 14,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scorer,
                      key: ValueKey(
                        'goal_scorer_text_${match.id}_${teamId}_$teamGoalIndex',
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: noScorer
                            ? Theme.of(context).colorScheme.onSurfaceVariant
                            : null,
                      ),
                      textAlign: TextAlign.start,
                    ),
                    if (assistant != null)
                      Text(
                        l10n.assistLine(assistant),
                        key: ValueKey(
                          'goal_assist_text_${match.id}_${teamId}_$teamGoalIndex',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.start,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _finishedText(
  Match match,
  Team teamA,
  Team teamB,
  AppLocalizations l10n,
) {
  if (!match.isFinished) return '';
  if (match.scoreA == match.scoreB) return l10n.draw;
  final winner = match.scoreA > match.scoreB ? teamA : teamB;
  return l10n.winner(winner.name ?? l10n.teamNumber(winner.number));
}
