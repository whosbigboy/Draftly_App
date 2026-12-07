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
import '../services/saved_schedule_repository.dart';
import '../services/schedule_generator.dart';
import '../services/player_statistics_calculator.dart';
import '../services/standings_calculator.dart';
import '../state/match_scores_provider.dart';
import '../state/saved_schedules_provider.dart';
import '../widgets/save_schedule_dialog.dart';
import '../widgets/team_roster_card.dart';

const _ownGoalValue = '__own_goal__';
const _noScorerValue = '__no_scorer__';
const _noAssistantValue = '__no_assistant__';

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
          if (match.scoreA != null ||
              match.scoreB != null ||
              match.goals.isNotEmpty) {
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
      (score) => score.scoreA != null || score.scoreB != null,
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

  Map<int, MatchScore> get _currentScores => ref.read(matchScoresProvider);

  List<Match> _matchesWithScoresFrom(Map<int, MatchScore> scores) {
    return [
      for (final slot in _schedule.slots)
        for (final match in slot.matches)
          _matchWithScore(match, scores[match.id]),
    ];
  }

  Match _matchWithScore(Match match, MatchScore? score) {
    return match.copyWith(
      scoreA: score?.scoreA,
      scoreB: score?.scoreB,
      goals: score?.goals ?? match.goals,
      clearScoreA: score != null && score.scoreA == null,
      clearScoreB: score != null && score.scoreB == null,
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

  void _setScoreA(Match match, String value) {
    final score = value.isEmpty ? null : int.tryParse(value)?.clamp(0, 99);
    ref
        .read(matchScoresProvider.notifier)
        .setScoreA(match.id, score, teamId: match.teamA);
  }

  void _setScoreB(Match match, String value) {
    final score = value.isEmpty ? null : int.tryParse(value)?.clamp(0, 99);
    ref
        .read(matchScoresProvider.notifier)
        .setScoreB(match.id, score, teamId: match.teamB);
  }

  String _matchText() {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final buffer = StringBuffer('Draftly\n\n');
    var gameNumber = 1;
    final matches = _matchesWithScoresFrom(ref.read(matchScoresProvider));
    for (final match in matches) {
      final teamA = _team(match.teamA);
      final teamB = _team(match.teamB);
      buffer.write(
        '${l10n.game} $gameNumber: '
        '${teamA.name} (${teamA.color.localizedName(locale)}) — '
        '${teamB.name} (${teamB.color.localizedName(locale)})',
      );
      if (match.isFinished) {
        buffer.write(' ${match.scoreA}:${match.scoreB}');
      }
      buffer.writeln();
      gameNumber++;
    }

    final standings = const StandingsCalculator().calculate(
      teamIds: _teams.map((team) => team.id ?? team.number).toList(),
      matches: matches,
    );
    buffer.writeln();
    buffer.writeln(locale == 'ru' ? 'Таблица' : 'Standings');
    for (final row in standings) {
      final team = _team(row.teamId);
      buffer.writeln(
        '${row.place}. ${team.name} (${team.color.localizedName(locale)}) '
        '${locale == 'ru' ? 'И' : 'P'} ${row.played}, '
        'W ${row.wins}, D ${row.draws}, L ${row.losses}, '
        '${locale == 'ru' ? 'РМ' : 'GD'} ${row.goalDifference}, '
        '${locale == 'ru' ? 'Очки' : 'Pts'} ${row.points}',
      );
    }
    return buffer.toString();
  }

  void _copy() {
    Clipboard.setData(ClipboardData(text: _matchText()));
  }

  Future<void> _share() async {
    await SharePlus.instance.share(ShareParams(text: _matchText()));
  }

  Widget _teamBadge(Team team) {
    final foreground = team.color.isDark ? Colors.white : Colors.black;
    return Expanded(
      child: Container(
        constraints: const BoxConstraints(minHeight: 42),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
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
          color: team.color.isMulticolor ? null : Color(team.color.argb),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 20,
              height: 20,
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
                border: Border.all(color: foreground),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                team.name ?? 'Команда ${team.number}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scoreField(Match match, {required bool isTeamA}) {
    final scores = ref.watch(matchScoresProvider);
    final score = scores[match.id];
    return _ScoreField(
      key: ValueKey('score_${match.id}_${isTeamA ? 'a' : 'b'}'),
      value: isTeamA ? score?.scoreA : score?.scoreB,
      onChanged: (value) {
        if (isTeamA) {
          _setScoreA(match, value);
        } else {
          _setScoreB(match, value);
        }
      },
    );
  }

  Widget _goalEditor(Match match, Team team, AppLocalizations l10n) {
    final teamId = team.id ?? team.number;
    final goals = match.goals.where((goal) => goal.teamId == teamId).toList();
    if (goals.isEmpty) return const SizedBox.shrink();
    final players = [
      for (var index = 0; index < team.players.length; index++)
        (id: team.playerIdAt(index), name: team.players[index].name),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < goals.length; index++)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l10n.goalNumber(index + 1)} · ${l10n.whoScored}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                DropdownButtonFormField<String>(
                  key: ValueKey('scorer_${match.id}_${team.id}_$index'),
                  initialValue: goals[index].isOwnGoal
                      ? _ownGoalValue
                      : goals[index].scorerPlayerId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l10n.choosePlayer,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: _noScorerValue,
                      child: Text(l10n.choosePlayer),
                    ),
                    for (final player in players)
                      DropdownMenuItem(
                        value: player.id,
                        child: Text(
                          player.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    DropdownMenuItem(
                      value: _ownGoalValue,
                      child: Text(l10n.ownGoal),
                    ),
                  ],
                  onTap: () => FocusScope.of(context).unfocus(),
                  onChanged: (value) {
                    final updated = goals[index];
                    _updateGoal(
                      match,
                      team,
                      index,
                      updated.copyWith(
                        scorerPlayerId:
                            value == null ||
                                value == _ownGoalValue ||
                                value == _noScorerValue
                            ? null
                            : value,
                        clearScorer:
                            value == null ||
                            value == _ownGoalValue ||
                            value == _noScorerValue,
                        assistantPlayerId: null,
                        clearAssistant: true,
                        isOwnGoal: value == _ownGoalValue,
                      ),
                    );
                  },
                ),
                if (!goals[index].isOwnGoal)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('assistant_${match.id}_${team.id}_$index'),
                      initialValue:
                          goals[index].assistantPlayerId ?? _noAssistantValue,
                      isExpanded: true,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: l10n.whoAssisted,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: _noAssistantValue,
                          child: Text(l10n.noAssistant),
                        ),
                        for (final player in players)
                          if (player.id != goals[index].scorerPlayerId)
                            DropdownMenuItem(
                              value: player.id,
                              child: Text(
                                player.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                      ],
                      onTap: () => FocusScope.of(context).unfocus(),
                      onChanged: (value) => _updateGoal(
                        match,
                        team,
                        index,
                        goals[index].copyWith(
                          assistantPlayerId: value == _noAssistantValue
                              ? null
                              : value,
                          clearAssistant: value == _noAssistantValue,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  void _updateGoal(
    Match match,
    Team team,
    int teamGoalIndex,
    MatchGoal updatedGoal,
  ) {
    final score = ref.read(matchScoresProvider)[match.id];
    if (score == null) return;
    final teamId = team.id ?? team.number;
    final updatedGoals = List<MatchGoal>.of(score.goals);
    var seen = 0;
    for (var index = 0; index < score.goals.length; index++) {
      if (score.goals[index].teamId != teamId) continue;
      if (seen++ == teamGoalIndex) {
        updatedGoals[index] = updatedGoal;
        break;
      }
    }
    ref.read(matchScoresProvider.notifier).setGoals(match.id, updatedGoals);
  }

  String _goalSummary(Match match, Team team, AppLocalizations l10n) {
    final parts = <String>[];
    final teamId = team.id ?? team.number;
    for (final goal in match.goals.where((goal) => goal.teamId == teamId)) {
      if (goal.isOwnGoal) {
        parts.add(l10n.ownGoalShort);
        continue;
      }
      final scorer = _playerName(team, goal.scorerPlayerId);
      if (scorer == null) continue;
      final assistant = _playerName(team, goal.assistantPlayerId);
      parts.add(
        assistant == null
            ? scorer
            : '$scorer (${l10n.assistAbbreviation} $assistant)',
      );
    }
    return parts.join(', ');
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
    final summaryA = _goalSummary(match, teamA, l10n);
    final summaryB = _goalSummary(match, teamB, l10n);
    if (summaryA.isEmpty && summaryB.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              summaryA,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              summaryB,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _goalManagement(
    Match match,
    Team teamA,
    Team teamB,
    AppLocalizations l10n,
  ) {
    if (match.goals.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      dense: true,
      title: Text(
        l10n.goalsAndAssists,
        style: Theme.of(context).textTheme.labelLarge,
      ),
      children: [
        _goalEditor(match, teamA, l10n),
        _goalEditor(match, teamB, l10n),
      ],
    );
  }

  String _finishedText(Match match, Team teamA, Team teamB) {
    if (!match.isFinished) return '';
    final isRussian = Localizations.localeOf(context).languageCode == 'ru';
    if (match.scoreA == match.scoreB) {
      return isRussian ? 'Ничья' : 'Draw';
    }
    if (match.scoreA! > match.scoreB!) {
      return isRussian ? 'Победила: ${teamA.name}' : 'Winner: ${teamA.name}';
    }
    return isRussian ? 'Победила: ${teamB.name}' : 'Winner: ${teamB.name}';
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
      final resting = _teams
          .where((team) => !slot.teamIdsInSlot.contains(team.id ?? team.number))
          .toList();
      final firstGame = _gameNumber(slotIndex, 0);
      final lastGame = firstGame + slot.matches.length - 1;
      final matchCards = <Widget>[];
      for (var matchIndex = 0; matchIndex < slot.matches.length; matchIndex++) {
        final match = matchesWithScores[_gameNumber(slotIndex, matchIndex) - 1];
        final teamA = _team(match.teamA);
        final teamB = _team(match.teamB);
        matchCards.add(
          Card(
            key: ValueKey('schedule_match_${match.id}'),
            margin: const EdgeInsets.only(top: 10),
            color: match.isFinished
                ? Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.65)
                : null,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (slot.matches.length > 1)
                    Text(
                      '${l10n.field} ${matchIndex + 1}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _teamBadge(teamA),
                      const SizedBox(width: 6),
                      _scoreField(match, isTeamA: true),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Text(':'),
                      ),
                      _scoreField(match, isTeamA: false),
                      const SizedBox(width: 6),
                      _teamBadge(teamB),
                    ],
                  ),
                  _goalSummaries(match, teamA, teamB, l10n),
                  _goalManagement(match, teamA, teamB, l10n),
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
        );
      }
      cards.add(
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slot.matches.length == 1
                      ? '${l10n.game} $firstGame'
                      : '${l10n.game} $firstGame–$lastGame',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                ...matchCards,
                if (resting.isNotEmpty)
                  Text(
                    '${l10n.resting}: '
                    '${resting.map((team) => team.name).join(', ')}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ),
      );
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
                      Text('#', textAlign: TextAlign.center),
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
          teamsColumnTitle: l10n.team,
          metricColumnTitle: l10n.goals,
          metric: (row) => row.goals,
          l10n: l10n,
        ),
        const SizedBox(height: 8),
        _playerStatsTable(
          title: l10n.topAssisters,
          rows: playerStats.topAssisters,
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
            Text(title, style: Theme.of(context).textTheme.titleMedium),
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
  }) {
    final team = _team(row.teamId);
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text('$place'),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Text(
            row.playerName,
            maxLines: 1,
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
        Text('$metricValue', textAlign: TextAlign.center),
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

class _ScoreField extends StatefulWidget {
  const _ScoreField({super.key, required this.value, required this.onChanged});

  final int? value;
  final ValueChanged<String> onChanged;

  @override
  State<_ScoreField> createState() => _ScoreFieldState();
}

class _ScoreFieldState extends State<_ScoreField> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _textFor(widget.value));
    _focusNode = FocusNode()..addListener(_handleFocusChanged);
  }

  @override
  void didUpdateWidget(covariant _ScoreField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) _syncExternalValue();
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocusChanged)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  String _textFor(int? value) => value?.toString() ?? '';

  void _handleFocusChanged() {
    if (!_focusNode.hasFocus) _syncExternalValue();
  }

  void _syncExternalValue() {
    if (_focusNode.hasFocus) return;
    final text = _textFor(widget.value);
    if (_controller.text == text) return;
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 46,
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(2),
        ],
        onChanged: widget.onChanged,
      ),
    );
  }
}
