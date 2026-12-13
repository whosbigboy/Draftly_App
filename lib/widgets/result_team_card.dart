import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../l10n/app_localizations.dart';
import '../models/player.dart';
import '../models/team.dart';
import '../models/team_color.dart';

class DraggedPlayer {
  const DraggedPlayer({required this.player, required this.sourceTeamNumber});

  final Player player;
  final int sourceTeamNumber;
}

class ResultTeamCard extends StatelessWidget {
  const ResultTeamCard({
    super.key,
    required this.team,
    required this.showStrength,
    required this.onColorPressed,
    required this.onRenamePressed,
    required this.onMovePlayer,
    required this.onChooseTeam,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final Team team;
  final bool showStrength;
  final VoidCallback onColorPressed;
  final VoidCallback onRenamePressed;
  final ValueChanged<DraggedPlayer> onMovePlayer;
  final void Function(Team source, Player player) onChooseTeam;
  final ValueChanged<DragUpdateDetails> onDragUpdate;
  final VoidCallback onDragEnd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DragTarget<DraggedPlayer>(
      onWillAcceptWithDetails: (details) =>
          details.data.sourceTeamNumber != team.number,
      onAcceptWithDetails: (details) => onMovePlayer(details.data),
      builder: (context, candidates, rejected) {
        final highlighted = candidates.isNotEmpty;
        return AnimatedContainer(
          key: ValueKey('result_team_card_${team.number}'),
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: highlighted ? Color(team.color.argb) : Colors.transparent,
              width: 3,
            ),
          ),
          child: Card(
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
                      color: team.color.isMulticolor
                          ? null
                          : Color(team.color.argb),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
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
                            team.name ?? l10n.teamNumber(team.number),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: team.color.isDark
                                      ? Colors.white
                                      : Colors.black,
                                ),
                          ),
                        ),
                        IconButton(
                          tooltip:
                              Localizations.localeOf(context).languageCode ==
                                  'ru'
                              ? 'Переименовать'
                              : 'Rename',
                          onPressed: onRenamePressed,
                          icon: Icon(
                            Icons.edit,
                            color: team.color.isDark
                                ? Colors.white
                                : Colors.black,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  ...team.players.map((player) {
                    final playerId = team.playerIdAt(
                      team.players.indexOf(player),
                    );
                    final data = DraggedPlayer(
                      player: player,
                      sourceTeamNumber: team.number,
                    );
                    return Semantics(
                      key: ValueKey('move_player_semantics_$playerId'),
                      customSemanticsActions: {
                        CustomSemanticsAction(
                          label: l10n.movePlayerToTeam,
                        ): () =>
                            onChooseTeam(team, player),
                      },
                      child: LongPressDraggable<DraggedPlayer>(
                        key: ValueKey('drag_player_$playerId'),
                        data: data,
                        onDragUpdate: onDragUpdate,
                        onDragEnd: (_) => onDragEnd(),
                        feedback: Material(
                          color: Colors.transparent,
                          child: Chip(
                            avatar: CircleAvatar(
                              backgroundColor: team.color.isMulticolor
                                  ? Colors.blue
                                  : Color(team.color.argb),
                            ),
                            label: Text(player.name),
                          ),
                        ),
                        childWhenDragging: Opacity(
                          opacity: 0.3,
                          child: _playerTile(context, player, team),
                        ),
                        child: _playerTile(context, player, team),
                      ),
                    );
                  }),
                  Text(l10n.playerCountLabel(team.playerCount)),
                  if (showStrength) Text(l10n.teamStrengthLabel(team.strength)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _playerTile(BuildContext context, Player player, Team team) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(player.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      leading: CircleAvatar(
        child: Text(player.tier?.toString() ?? '${team.number}'),
      ),
    );
  }
}
