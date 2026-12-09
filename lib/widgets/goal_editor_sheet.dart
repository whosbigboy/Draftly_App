import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/match.dart';
import '../models/team.dart';
import '../models/team_color.dart';

class GoalEditorResult {
  const GoalEditorResult.updated(this.goal) : delete = false;

  const GoalEditorResult.deleted() : goal = null, delete = true;

  final MatchGoal? goal;
  final bool delete;
}

class GoalEditorSheet extends StatefulWidget {
  const GoalEditorSheet({
    super.key,
    required this.team,
    required this.goal,
    required this.canDelete,
    required this.showSkip,
  });

  final Team team;
  final MatchGoal goal;
  final bool canDelete;
  final bool showSkip;

  @override
  State<GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends State<GoalEditorSheet> {
  late String? _scorerPlayerId = widget.goal.scorerPlayerId;
  late String? _assistPlayerId = widget.goal.assistPlayerId;
  late bool _isOwnGoal = widget.goal.isOwnGoal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    final canSave = _isOwnGoal || _scorerPlayerId != null;
    final teamColor = widget.team.color;
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: teamColor.isMulticolor ? null : Color(teamColor.argb),
                  gradient: teamColor.isMulticolor
                      ? const LinearGradient(
                          colors: [
                            Colors.red,
                            Colors.orange,
                            Colors.green,
                            Colors.blue,
                          ],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: teamColor.isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
                child: Row(
                  children: [
                    _TeamColorDot(color: teamColor, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.whoScoredTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: teamColor.isMulticolor
                              ? theme.colorScheme.onSurface
                              : teamColor.isDark
                              ? Colors.white
                              : Colors.black,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              for (var index = 0; index < widget.team.players.length; index++)
                _playerOption(
                  key: ValueKey(
                    'goal_scorer_${widget.team.id ?? widget.team.number}_'
                    '${widget.team.playerIdAt(index)}',
                  ),
                  name: widget.team.players[index].name,
                  selected:
                      _scorerPlayerId == widget.team.playerIdAt(index) &&
                      !_isOwnGoal,
                  onTap: () => setState(() {
                    _scorerPlayerId = widget.team.playerIdAt(index);
                    _assistPlayerId = null;
                    _isOwnGoal = false;
                  }),
                ),
              _playerOption(
                key: ValueKey(
                  'goal_own_${widget.team.id ?? widget.team.number}',
                ),
                name: l10n.ownGoal,
                selected: _isOwnGoal,
                onTap: () => setState(() {
                  _scorerPlayerId = null;
                  _assistPlayerId = null;
                  _isOwnGoal = true;
                }),
              ),
              if (_scorerPlayerId != null && !_isOwnGoal) ...[
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    l10n.whoAssisted,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                _playerOption(
                  key: ValueKey(
                    'goal_no_assist_${widget.team.id ?? widget.team.number}',
                  ),
                  name: l10n.noAssistant,
                  selected: _assistPlayerId == null,
                  onTap: () => setState(() => _assistPlayerId = null),
                ),
                for (var index = 0; index < widget.team.players.length; index++)
                  if (widget.team.playerIdAt(index) != _scorerPlayerId)
                    _playerOption(
                      key: ValueKey(
                        'goal_assist_${widget.team.id ?? widget.team.number}_'
                        '${widget.team.playerIdAt(index)}',
                      ),
                      name: widget.team.players[index].name,
                      selected:
                          _assistPlayerId == widget.team.playerIdAt(index),
                      onTap: () => setState(
                        () => _assistPlayerId = widget.team.playerIdAt(index),
                      ),
                    ),
              ],
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (widget.canDelete)
                    TextButton(
                      key: const ValueKey('goal_delete_btn'),
                      onPressed: () => Navigator.pop(
                        context,
                        const GoalEditorResult.deleted(),
                      ),
                      child: Text(l10n.deleteGoal),
                    )
                  else if (widget.showSkip)
                    TextButton(
                      key: const ValueKey('goal_skip_btn'),
                      onPressed: () => Navigator.pop(context),
                      child: Text(l10n.skip),
                    ),
                  FilledButton(
                    key: const ValueKey('goal_save_btn'),
                    onPressed: canSave
                        ? () => Navigator.pop(
                            context,
                            GoalEditorResult.updated(
                              widget.goal.copyWith(
                                scorerPlayerId: _scorerPlayerId,
                                clearScorer: _isOwnGoal,
                                assistPlayerId: _assistPlayerId,
                                clearAssistant:
                                    _isOwnGoal || _assistPlayerId == null,
                                isOwnGoal: _isOwnGoal,
                              ),
                            ),
                          )
                        : null,
                    child: Text(l10n.save),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _playerOption({
    required Key key,
    required String name,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      key: key,
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: _TeamColorDot(color: widget.team.color),
      title: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: selected
          ? Icon(Icons.check_circle, color: colorScheme.primary)
          : null,
      onTap: onTap,
    );
  }
}

class _TeamColorDot extends StatelessWidget {
  const _TeamColorDot({required this.color, this.size = 14});

  final TeamColor color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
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
        ),
      ),
    );
  }
}
