import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';
import '../models/match.dart';
import '../models/saved_schedule.dart';
import '../models/schedule.dart';
import '../models/schedule_settings.dart';
import '../models/team.dart';
import '../models/team_color.dart';
import '../services/player_statistics_calculator.dart';
import '../services/saved_schedule_repository.dart';
import '../services/schedule_generator.dart';
import '../services/standings_calculator.dart';
import '../state/match_scores_provider.dart';
import '../state/saved_schedules_provider.dart';
import '../widgets/save_schedule_dialog.dart';
import '../widgets/team_roster_card.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({
    super.key,
    required this.teams,
    required this.initialSettings,
    this.savedSchedule,
  });

  final List<Team> teams;
  final ScheduleSettings initialSettings;
  final SavedSchedule? savedSchedule;

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen>
    with SingleTickerProviderStateMixin {
  late List<Team> _teams;
  late Schedule _schedule;
  late TabController _tabController;
  String? _savedScheduleId;
  String? _savedScheduleName;
  DateTime? _createdAt;
  Timer? _saveDebounce;
  Future<void> _saveQueue = Future<void>.value();
  bool _initializingScores = true;
  bool _allowPop = false;
  bool _exitPromptActive = false;

  @override
  void initState() {
    super.initState();
    final savedSchedule = widget.savedSchedule;
    _teams = List<Team>.of(savedSchedule?.teams ?? widget.teams);
    _savedScheduleId = savedSchedule?.id;
    _savedScheduleName = savedSchedule?.name;
    _createdAt = savedSchedule?.createdAt;
    _tabController = TabController(length: 3, vsync: this);
    _schedule =
        savedSchedule?.toSchedule() ??
        ScheduleGenerator().generate(
          _teams.map((team) => team.id ?? team.number).toList(),
          widget.initialSettings,
        );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scoreNotifier = ref.read(matchScoresProvider.notifier);
      scoreNotifier.clear();
      if (savedSchedule != null) {
        for (final savedMatch in savedSchedule.matches) {
          final match = savedMatch.match;
          if (match.isPlayed || match.goals.isNotEmpty) {
            scoreNotifier.restoreMatch(match);
          }
        }
      }
      _initializingScores = false;
    });
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _generate({bool clearScores = false}) {
    _saveDebounce?.cancel();
    if (clearScores) {
      _initializingScores = true;
      ref.read(matchScoresProvider.notifier).clear();
    }
    setState(() {
      _schedule = ScheduleGenerator().generate(
        _teams.map((team) => team.id ?? team.number).toList(),
        widget.initialSettings,
      );
    });
    if (clearScores) _initializingScores = false;
    if (_savedScheduleId != null) _queueAutoSave();
  }

  Future<void> _shuffle() async {
    final scores = ref.read(matchScoresProvider);
    final hasResults = scores.values.any(
      (match) => match.isPlayed || match.goals.isNotEmpty,
    );
    if (_savedScheduleId != null || hasResults) {
      final l10n = AppLocalizations.of(context);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            _savedScheduleId != null
                ? l10n.replaceSavedScheduleTitle
                : l10n.resetResultsTitle,
          ),
          content: Text(
            _savedScheduleId != null
                ? l10n.replaceSavedScheduleMessage
                : l10n.resetResultsMessage,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.mixSchedule),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    _generate(clearScores: true);
  }

  Map<int, Match> get _currentScores => ref.read(matchScoresProvider);

  List<Match> _matchesWithScoresFrom(Map<int, Match> scores) {
    return [
      for (final slot in _schedule.slots)
        for (final match in slot.matches)
          _matchWithScore(match, scores[match.id]),
    ];
  }

  Match _matchWithScore(Match match, Match? score) {
    return match.copyWith(
      goals: score?.goals ?? match.goals,
      isPlayed: score?.isPlayed ?? match.isPlayed,
    );
  }

  Team _team(int id) {
    return _teams.firstWhere(
      (team) => (team.id ?? team.number) == id,
      orElse: () => _teams.first,
    );
  }

  List<Match> get _matchesWithScores {
    final scores = ref.watch(matchScoresProvider);
    return _matchesWithScoresFrom(scores);
  }

  SavedSchedule _savedSchedule({
    required String id,
    required String name,
    required DateTime createdAt,
  }) {
    final matches = _matchesWithScoresFrom(_currentScores);
    return SavedSchedule(
      id: id,
      name: name,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      settings: widget.savedSchedule?.settings ?? widget.initialSettings,
      teams: List.unmodifiable(_teams),
      matches: SavedSchedule.matchesFromSchedule(_schedule, {
        for (final match in matches) match.id: match,
      }),
    );
  }

  String _defaultScheduleName(DateTime createdAt) {
    final locale = Localizations.localeOf(context).languageCode;
    final date = DateFormat('dd.MM.yyyy HH:mm', locale).format(createdAt);
    return AppLocalizations.of(context).defaultScheduleName(date);
  }

  Future<bool> _submitSchedule() async {
    final l10n = AppLocalizations.of(context);
    final createdAt = _createdAt ?? DateTime.now();
    final id = _savedScheduleId ?? SavedSchedule.createId(now: createdAt);
    final defaultName = _savedScheduleName ?? _defaultScheduleName(createdAt);
    try {
      final snapshot = await ref.read(savedSchedulesProvider.future);
      if (!mounted) return false;
      final name = await SaveScheduleDialog.show(
        context: context,
        initialName: defaultName,
        existingNames: snapshot.schedules
            .where((schedule) => schedule.id != id)
            .map((schedule) => schedule.name)
            .toList(),
        excludingName: _savedScheduleName,
      );
      if (name == null || !mounted) return false;
      final saved = await ref
          .read(savedSchedulesProvider.notifier)
          .save(_savedSchedule(id: id, name: name, createdAt: createdAt));
      if (!mounted) return false;
      setState(() {
        _savedScheduleId = saved.id;
        _savedScheduleName = saved.name;
        _createdAt = saved.createdAt;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.scheduleSaved)));
      return true;
    } catch (error) {
      if (mounted) _showStorageError(error);
      return false;
    }
  }

  void _queueAutoSave() {
    if (_savedScheduleId == null || _initializingScores) return;
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 600), () {
      _saveDebounce = null;
      unawaited(_persistSavedSchedule());
    });
  }

  Future<void> _persistSavedSchedule() {
    final id = _savedScheduleId;
    final name = _savedScheduleName;
    final createdAt = _createdAt;
    if (id == null || name == null || createdAt == null) {
      return Future<void>.value();
    }
    final savedSchedule = _savedSchedule(
      id: id,
      name: name,
      createdAt: createdAt,
    );
    _saveQueue = _saveQueue
        .then((_) async {
          if (!mounted) return;
          await ref.read(savedSchedulesProvider.notifier).save(savedSchedule);
        })
        .catchError((Object error) {
          if (mounted) _showStorageError(error);
        });
    return _saveQueue;
  }

  Future<void> _flushAutoSave() async {
    final hadPendingWrite = _saveDebounce != null;
    _saveDebounce?.cancel();
    _saveDebounce = null;
    await _saveQueue;
    if (hadPendingWrite) await _persistSavedSchedule();
  }

  void _showStorageError(Object error) {
    final l10n = AppLocalizations.of(context);
    final message = error is SavedScheduleLimitException
        ? l10n.scheduleLimitReached
        : l10n.scheduleSaveError;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleExit() async {
    if (_exitPromptActive) return;
    _exitPromptActive = true;
    try {
      if (_savedScheduleId != null) {
        await _flushAutoSave();
        _popScreen();
        return;
      }
      final l10n = AppLocalizations.of(context);
      final action = await showDialog<_ExitAction>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.saveScheduleQuestion),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, _ExitAction.cancel),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, _ExitAction.discard),
              child: Text(l10n.dontSave),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, _ExitAction.save),
              child: Text(l10n.save),
            ),
          ],
        ),
      );
      if (!mounted || action == null || action == _ExitAction.cancel) return;
      if (action == _ExitAction.discard || await _submitSchedule()) {
        _popScreen();
      }
    } finally {
      _exitPromptActive = false;
    }
  }

  void _popScreen() {
    if (!mounted) return;
    setState(() => _allowPop = true);
    Navigator.of(context).pop();
  }

  int _gameNumber(int slotIndex, int matchIndex) {
    var number = 1;
    for (var slot = 0; slot < slotIndex; slot++) {
      number += _schedule.slots[slot].matches.length;
    }
    return number + matchIndex;
  }

  void _changeScore(Match match, Team team, int delta) {
    final notifier = ref.read(matchScoresProvider.notifier);
    final teamId = team.id ?? team.number;
    if (delta > 0) {
      unawaited(_addGoalAndEdit(match, team));
      return;
    }
    final removed = notifier.removeLastGoal(match, teamId);
    if (removed == null ||
        (!removed.isOwnGoal &&
            removed.scorerPlayerId == null &&
            removed.assistPlayerId == null)) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.goalRemoved),
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () => notifier.restoreGoal(match, removed),
        ),
      ),
    );
  }

  void _markPlayed(Match match) {
    ref.read(matchScoresProvider.notifier).markPlayed(match);
  }

  void _resetPlayed(Match match) {
    ref.read(matchScoresProvider.notifier).resetPlayed(match);
  }

  String _matchText() {
    final l10n = AppLocalizations.of(context);
    final buffer = StringBuffer('Draftly\n\n');
    var gameNumber = 1;
    final matches = _matchesWithScoresFrom(ref.read(matchScoresProvider));
    for (final match in matches) {
      final teamA = _team(match.teamA);
      final teamB = _team(match.teamB);
      buffer.writeln(
        l10n.gameScoreShare(
          l10n.game,
          gameNumber,
          _teamName(teamA),
          match.scoreA,
          match.scoreB,
          _teamName(teamB),
        ),
      );
      for (final goal in match.goals) {
        final team = _team(goal.teamId);
        final scorer = goal.isOwnGoal
            ? l10n.ownGoalShort
            : _playerName(team, goal.scorerPlayerId) ?? l10n.authorNotSpecified;
        final assistant = goal.isOwnGoal
            ? null
            : _playerName(team, goal.assistPlayerId);
        buffer.writeln(
          assistant == null
              ? l10n.goalShareLine(scorer, _teamName(team))
              : l10n.goalShareWithAssist(scorer, assistant, _teamName(team)),
        );
      }
      gameNumber++;
    }

    final standings = const StandingsCalculator().calculate(
      teamIds: _teams.map((team) => team.id ?? team.number).toList(),
      matches: matches,
    );
    buffer.writeln();
    buffer.writeln(l10n.standings);
    for (final row in standings) {
      final team = _team(row.teamId);
      buffer.writeln(
        l10n.standingShareLine(
          row.place,
          _teamName(team),
          row.played,
          row.wins,
          row.draws,
          row.losses,
          row.goalDifference,
          row.points,
        ),
      );
    }
    return buffer.toString();
  }

  String _teamName(Team team) =>
      team.name ?? AppLocalizations.of(context).teamNumber(team.number);

  void _copy() {
    Clipboard.setData(ClipboardData(text: _matchText()));
  }

  Future<void> _share() async {
    await SharePlus.instance.share(ShareParams(text: _matchText()));
  }

  Widget _teamBadge(Team team) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _teamColorMarker(team),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              _teamName(team),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _teamColorMarker(Team team, {double size = 14, Key? key}) {
    final outline = team.color.isDark ? Colors.white70 : Colors.black54;
    return Container(
      key: key ?? ValueKey('goal_color_${team.id ?? team.number}'),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: team.color.isMulticolor ? null : Color(team.color.argb),
        gradient: team.color.isMulticolor
            ? const LinearGradient(
                colors: [Colors.red, Colors.orange, Colors.green, Colors.blue],
              )
            : null,
        border: Border.all(color: outline, width: 1),
      ),
    );
  }

  Widget _scoreStepper(Match match, Team team, AppLocalizations l10n) {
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
              onPressed: score > 0 ? () => _changeScore(match, team, -1) : null,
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
              onPressed: score < 99 ? () => _changeScore(match, team, 1) : null,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              icon: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }

  Future<_GoalEditorResult?> _showGoalEditor(
    Team team,
    MatchGoal goal, {
    bool canDelete = false,
    bool showSkip = false,
  }) {
    return showModalBottomSheet<_GoalEditorResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _GoalEditorSheet(
        team: team,
        goal: goal,
        canDelete: canDelete,
        showSkip: showSkip,
      ),
    );
  }

  Future<void> _addGoalAndEdit(Match match, Team team) async {
    final notifier = ref.read(matchScoresProvider.notifier);
    final teamId = team.id ?? team.number;
    if (!notifier.addGoal(match, teamId) || team.players.isEmpty) return;
    final updatedMatch = notifier.matchFor(match);
    final teamGoalIndex =
        updatedMatch.goals.where((goal) => goal.teamId == teamId).length - 1;
    final goal = updatedMatch.goals
        .where((entry) => entry.teamId == teamId)
        .last;
    final result = await _showGoalEditor(team, goal, showSkip: true);
    if (!mounted || result == null || result.goal == null) return;
    _updateGoal(match, team, teamGoalIndex, result.goal!);
  }

  Future<void> _editGoal(
    Match match,
    Team team,
    int teamGoalIndex,
    MatchGoal goal,
  ) async {
    if (team.players.isEmpty) return;
    final result = await _showGoalEditor(team, goal, canDelete: true);
    if (!mounted || result == null) return;
    if (result.delete) {
      _deleteGoal(match, team, teamGoalIndex);
    } else if (result.goal != null) {
      _updateGoal(match, team, teamGoalIndex, result.goal!);
    }
  }

  void _updateGoal(
    Match match,
    Team team,
    int teamGoalIndex,
    MatchGoal updatedGoal,
  ) {
    final teamId = team.id ?? team.number;
    final score = ref.read(matchScoresProvider)[match.id] ?? match;
    final updatedGoals = List<MatchGoal>.of(score.goals);
    var seen = 0;
    for (var index = 0; index < score.goals.length; index++) {
      if (score.goals[index].teamId != teamId) continue;
      if (seen++ == teamGoalIndex) {
        updatedGoals[index] = updatedGoal;
        break;
      }
    }
    ref.read(matchScoresProvider.notifier).setGoals(match, updatedGoals);
  }

  void _deleteGoal(Match match, Team team, int teamGoalIndex) {
    final teamId = team.id ?? team.number;
    final current = ref.read(matchScoresProvider)[match.id] ?? match;
    final updatedGoals = List<MatchGoal>.of(current.goals);
    var seen = 0;
    for (var index = 0; index < updatedGoals.length; index++) {
      if (updatedGoals[index].teamId != teamId) continue;
      if (seen++ == teamGoalIndex) {
        updatedGoals.removeAt(index);
        break;
      }
    }
    ref.read(matchScoresProvider.notifier).setGoals(match, updatedGoals);
  }

  String? _playerName(Team team, String? playerId) {
    if (playerId == null) return null;
    for (var index = 0; index < team.players.length; index++) {
      if (team.playerIdAt(index) == playerId) return team.players[index].name;
    }
    return null;
  }

  Widget _goalSummaries(
    Match match,
    Team teamA,
    Team teamB,
    AppLocalizations l10n,
  ) {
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
                  Expanded(child: _teamGoalColumn(match, teamA, l10n)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        12,
                        0,
                        12,
                        0,
                      ),
                      child: _teamGoalColumn(match, teamB, l10n),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _teamGoalColumn(Match match, Team team, AppLocalizations l10n) {
    final teamId = team.id ?? team.number;
    final goals = match.goals.where((goal) => goal.teamId == teamId).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < goals.length; index++)
          _goalRow(match, team, index, goals[index], l10n),
      ],
    );
  }

  Widget _goalRow(
    Match match,
    Team team,
    int teamGoalIndex,
    MatchGoal goal,
    AppLocalizations l10n,
  ) {
    final teamId = team.id ?? team.number;
    final scorer = goal.isOwnGoal
        ? l10n.ownGoalShort
        : _playerName(team, goal.scorerPlayerId) ?? l10n.authorNotSpecified;
    final assistant = goal.isOwnGoal
        ? null
        : _playerName(team, goal.assistPlayerId);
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
            : () => _editGoal(match, team, teamGoalIndex, goal),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: _teamColorMarker(
                  team,
                  size: 12,
                  key: ValueKey(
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

  String _finishedText(Match match, Team teamA, Team teamB) {
    if (!match.isFinished) return '';
    final l10n = AppLocalizations.of(context);
    if (match.scoreA == match.scoreB) {
      return l10n.draw;
    }
    if (match.scoreA > match.scoreB) {
      return l10n.winner(_teamName(teamA));
    }
    return l10n.winner(_teamName(teamB));
  }

  Widget _gamesTab(AppLocalizations l10n) {
    final matchesWithScores = _matchesWithScores;
    final cards = <Widget>[
      FilledButton.tonalIcon(
        onPressed: _shuffle,
        icon: const Icon(Icons.shuffle),
        label: Text(l10n.mixSchedule),
      ),
      const SizedBox(height: 12),
    ];
    for (var slotIndex = 0; slotIndex < _schedule.slots.length; slotIndex++) {
      final slot = _schedule.slots[slotIndex];
      for (var matchIndex = 0; matchIndex < slot.matches.length; matchIndex++) {
        final match = matchesWithScores[_gameNumber(slotIndex, matchIndex) - 1];
        final teamA = _team(match.teamA);
        final teamB = _team(match.teamB);
        cards.add(
          Card(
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
                            '${l10n.game} ${_gameNumber(slotIndex, matchIndex)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        if (slot.matches.length > 1) const SizedBox(width: 8),
                        if (slot.matches.length > 1)
                          Text(
                            '${l10n.field} ${matchIndex + 1}',
                            maxLines: 1,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _teamBadge(teamA),
                        const SizedBox(width: 8),
                        _teamBadge(teamB),
                      ],
                    ),
                    Row(
                      key: ValueKey('score_controls_${match.id}'),
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _scoreStepper(match, teamA, l10n),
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
                        _scoreStepper(match, teamB, l10n),
                      ],
                    ),
                    if (match.scoreA == 0 &&
                        match.scoreB == 0 &&
                        !match.isPlayed)
                      Center(
                        child: TextButton(
                          key: ValueKey('played_${match.id}'),
                          onPressed: () => _markPlayed(match),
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
                          onPressed: () => _resetPlayed(match),
                          child: Text(l10n.resetPlayed),
                        ),
                      ),
                    if (match.goals.isNotEmpty) const Divider(height: 1),
                    _goalSummaries(match, teamA, teamB, l10n),
                    if (match.isFinished)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          _finishedText(match, teamA, teamB),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
    }
    return ListView(padding: const EdgeInsets.all(16), children: cards);
  }

  Widget _standingsTab(AppLocalizations l10n) {
    final matches = _matchesWithScores;
    final standings = const StandingsCalculator().calculate(
      teamIds: _teams.map((team) => team.id ?? team.number).toList(),
      matches: matches,
    );
    final hasResults = matches.any((match) => match.isFinished);
    final locale = Localizations.localeOf(context).languageCode;
    final playerStats = const PlayerStatisticsCalculator().calculate(
      teams: _teams,
      matches: matches,
    );
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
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
                      Text(locale == 'ru' ? 'Команда' : 'Team'),
                      Text(
                        locale == 'ru' ? 'И' : 'P',
                        textAlign: TextAlign.center,
                      ),
                      const Text('W', textAlign: TextAlign.center),
                      const Text('D', textAlign: TextAlign.center),
                      const Text('L', textAlign: TextAlign.center),
                      Text(
                        locale == 'ru' ? 'РМ' : 'GD',
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        locale == 'ru' ? 'Очки' : 'Pts',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                  ...standings.asMap().entries.map((entry) {
                    final row = entry.value;
                    final team = _team(row.teamId);
                    return TableRow(
                      decoration: hasResults && entry.key == 0
                          ? BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer
                                  .withValues(alpha: 0.35),
                            )
                          : null,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            '${row.place}',
                            textAlign: TextAlign.center,
                          ),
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
                                child: Text(
                                  team.name ?? 'Команда ${team.number}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text('${row.played}', textAlign: TextAlign.center),
                        Text('${row.wins}', textAlign: TextAlign.center),
                        Text('${row.draws}', textAlign: TextAlign.center),
                        Text('${row.losses}', textAlign: TextAlign.center),
                        Text(
                          '${row.goalDifference}',
                          textAlign: TextAlign.center,
                        ),
                        Text('${row.points}', textAlign: TextAlign.center),
                      ],
                    );
                  }),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        _playerStatsTable(
          title: l10n.topScorers,
          rows: playerStats.topScorers,
          allRows: playerStats.allScorers,
          tableId: 'scorers',
          teamsColumnTitle: l10n.team,
          metricColumnTitle: l10n.goals,
          metric: (row) => row.goals,
          l10n: l10n,
        ),
        const SizedBox(height: 8),
        _playerStatsTable(
          title: l10n.topAssisters,
          rows: playerStats.topAssisters,
          allRows: playerStats.allAssisters,
          tableId: 'assisters',
          teamsColumnTitle: l10n.team,
          metricColumnTitle: l10n.assists,
          metric: (row) => row.assists,
          l10n: l10n,
        ),
      ],
    );
  }

  Widget _playerStatsTable({
    required String title,
    required List<PlayerStatisticsRow> rows,
    required List<PlayerStatisticsRow> allRows,
    required String tableId,
    required String teamsColumnTitle,
    required String metricColumnTitle,
    required int Function(PlayerStatisticsRow) metric,
    required AppLocalizations l10n,
  }) {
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
                        onPressed: () => _showAllPlayerStats(
                          title: title,
                          tableId: tableId,
                          metric: metric,
                          metricColumnTitle: metricColumnTitle,
                          teamsColumnTitle: teamsColumnTitle,
                        ),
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
                      _statsHeader(l10n.player),
                      _statsHeader(teamsColumnTitle),
                      _statsHeader(l10n.gamesPlayed, center: true),
                      _statsHeader(metricColumnTitle, center: true),
                    ],
                  ),
                  for (var index = 0; index < rows.length; index++)
                    _playerStatsRow(
                      place: index + 1,
                      row: rows[index],
                      metricValue: metric(rows[index]),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAllPlayerStats({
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
          final matches = _matchesWithScoresFrom(
            ref.watch(matchScoresProvider),
          );
          final statistics = const PlayerStatisticsCalculator().calculate(
            teams: _teams,
            matches: matches,
          );
          final currentRows = tableId == 'scorers'
              ? statistics.allScorers
              : statistics.allAssisters;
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
                            _statsHeader(l10n.player),
                            _statsHeader(teamsColumnTitle),
                            _statsHeader(l10n.gamesPlayed, center: true),
                            _statsHeader(metricColumnTitle, center: true),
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
                            _playerStatsRow(
                              place: index + 1,
                              row: currentRows[index],
                              metricValue: metric(currentRows[index]),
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

  Widget _statsHeader(String label, {bool center = false}) {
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

  TableRow _playerStatsRow({
    required int place,
    required PlayerStatisticsRow row,
    required int metricValue,
    int maxPlayerNameLines = 1,
  }) {
    final team = _team(row.teamId);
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

  Widget _rostersTab(AppLocalizations l10n) {
    final showTiers = _teams.any(
      (team) => team.players.any((player) => player.tier != null),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final team in _teams)
          TeamRosterCard(
            team: team,
            teamName: team.name ?? '${l10n.team} ${team.number}',
            showTiers: showTiers,
            playersCountLabel: l10n.playersCount(team.playerCount),
            tierLabel: l10n.playerTier,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(matchScoresProvider, (previous, next) {
      if (!_initializingScores) _queueAutoSave();
    });
    return PopScope<Object?>(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_handleExit());
      },
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text(_savedScheduleName ?? l10n.schedule),
            bottom: TabBar(
              controller: _tabController,
              tabs: [
                Tab(text: l10n.games),
                Tab(text: l10n.standings),
                Tab(text: l10n.rosters),
              ],
            ),
            actions: [
              IconButton(
                tooltip: l10n.copy,
                onPressed: _copy,
                icon: const Icon(Icons.copy),
              ),
              IconButton(
                tooltip: l10n.share,
                onPressed: _share,
                icon: const Icon(Icons.share),
              ),
            ],
          ),
          body: TabBarView(
            controller: _tabController,
            children: [_gamesTab(l10n), _standingsTab(l10n), _rostersTab(l10n)],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton.icon(
                onPressed: _savedScheduleId == null
                    ? () => unawaited(_submitSchedule())
                    : null,
                icon: Icon(
                  _savedScheduleId == null
                      ? Icons.check_circle_outline
                      : Icons.check_circle,
                ),
                label: Text(
                  _savedScheduleId == null ? l10n.submit : l10n.saved,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _ExitAction { save, discard, cancel }

class _GoalEditorResult {
  const _GoalEditorResult.updated(this.goal) : delete = false;

  const _GoalEditorResult.deleted() : goal = null, delete = true;

  final MatchGoal? goal;
  final bool delete;
}

class _GoalEditorSheet extends StatefulWidget {
  const _GoalEditorSheet({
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
  State<_GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends State<_GoalEditorSheet> {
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
                        const _GoalEditorResult.deleted(),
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
                            _GoalEditorResult.updated(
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
