import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/settings_keys.dart';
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
import '../services/team_presentation.dart';
import '../state/match_scores_provider.dart';
import '../state/saved_schedules_provider.dart';
import '../widgets/goal_editor_sheet.dart';
import '../widgets/player_statistics_tables.dart';
import '../widgets/save_schedule_dialog.dart';
import '../widgets/schedule_match_card.dart';
import '../widgets/schedule_settings_dialog.dart';
import '../widgets/team_color_picker.dart';
import '../widgets/team_rename_dialog.dart';
import '../widgets/team_roster_card.dart';
import '../widgets/team_standings_table.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({
    super.key,
    required this.teams,
    required this.initialSettings,
    this.savedSchedule,
    this.onScheduleSubmitted,
    this.onUnsavedScheduleDiscarded,
    this.onTeamPresentationChanged,
  });

  final List<Team> teams;
  final ScheduleSettings initialSettings;
  final SavedSchedule? savedSchedule;
  final VoidCallback? onScheduleSubmitted;
  final VoidCallback? onUnsavedScheduleDiscarded;
  final ValueChanged<List<Team>>? onTeamPresentationChanged;

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late List<Team> _teams;
  late Schedule _schedule;
  late ScheduleSettings _settings;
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
    WidgetsBinding.instance.addObserver(this);
    final savedSchedule = widget.savedSchedule;
    _teams = List<Team>.of(savedSchedule?.teams ?? widget.teams);
    _savedScheduleId = savedSchedule?.id;
    _savedScheduleName = savedSchedule?.name;
    _createdAt = savedSchedule?.createdAt;
    _settings = savedSchedule?.settings ?? widget.initialSettings;
    _tabController = TabController(length: 3, vsync: this);
    _schedule =
        savedSchedule?.toSchedule() ??
        ScheduleGenerator().generate(
          _teams.map((team) => team.id ?? team.number).toList(),
          _settings,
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
    WidgetsBinding.instance.removeObserver(this);
    _saveDebounce?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_flushAutoSave());
    }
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
        _settings,
      );
    });
    if (clearScores) _initializingScores = false;
    if (_savedScheduleId != null) _queueAutoSave();
  }

  Future<bool> _confirmReplaceResults() async {
    final scores = ref.read(matchScoresProvider);
    final hasResults = scores.values.any(
      (match) => match.isPlayed || match.goals.isNotEmpty,
    );
    if (_savedScheduleId == null && !hasResults) return true;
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
    return confirmed == true;
  }

  Future<void> _shuffle() async {
    if (!await _confirmReplaceResults() || !mounted) return;
    _generate(clearScores: true);
  }

  Future<void> _editSettings() async {
    final settings = await ScheduleSettingsDialog.show(
      context: context,
      teamCount: _teams.length,
      initialSettings: _settings,
    );
    if (settings == null || !mounted) return;
    if (settings.rounds == _settings.rounds &&
        settings.fieldCount == _settings.fieldCount) {
      return;
    }
    if (!await _confirmReplaceResults() || !mounted) return;
    _settings = settings;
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
      orElse: () => Team(number: id, players: const []),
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
      settings: _settings,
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
      widget.onScheduleSubmitted?.call();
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
      if (action == _ExitAction.discard) {
        widget.onUnsavedScheduleDiscarded?.call();
        _popScreen();
      } else if (await _submitSchedule()) {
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
    if (removed == null) return;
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
          _teamShareName(teamA),
          match.scoreA,
          match.scoreB,
          _teamShareName(teamB),
        ),
      );
      for (final goal in match.goals) {
        final team = _team(goal.teamId);
        final scorer = goal.isOwnGoal
            ? l10n.ownGoalShort
            : team.playerNameForId(goal.scorerPlayerId) ??
                  l10n.authorNotSpecified;
        final assistant = goal.isOwnGoal
            ? null
            : team.playerNameForId(goal.assistPlayerId);
        buffer.writeln(
          assistant == null
              ? l10n.goalShareLine(scorer, _teamShareName(team))
              : l10n.goalShareWithAssist(
                  scorer,
                  assistant,
                  _teamShareName(team),
                ),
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
          _teamShareName(team),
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

  String _teamShareName(Team team) {
    final locale = Localizations.localeOf(context).languageCode;
    return '${_teamName(team)} (${team.color.localizedName(locale)})';
  }

  Future<void> _openColorPicker(Team team) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => TeamColorPicker(
        teams: _teams,
        currentTeam: team,
        onSelected: (color, occupiedBy) async {
          final preferences = await SharedPreferences.getInstance();
          if (!mounted) return;
          final locale = Localizations.localeOf(context).languageCode;
          final nameByColor = preferences.getBool(nameTeamsByColorKey) ?? false;
          setState(() {
            _teams = [
              for (final item in _teams)
                if (occupiedBy != null &&
                    (item.id ?? item.number) ==
                        (occupiedBy.id ?? occupiedBy.number) &&
                    !occupiedBy.color.isMulticolor)
                  item.copyWith(
                    color: team.color,
                    name: item.isCustomName
                        ? item.name
                        : defaultTeamName(
                            number: item.number,
                            color: team.color,
                            nameByColor: nameByColor,
                            languageCode: locale,
                          ),
                  )
                else if ((item.id ?? item.number) == (team.id ?? team.number))
                  item.copyWith(
                    color: color,
                    name: item.isCustomName
                        ? item.name
                        : defaultTeamName(
                            number: item.number,
                            color: color,
                            nameByColor: nameByColor,
                            languageCode: locale,
                          ),
                  )
                else
                  item,
            ];
          });
          widget.onTeamPresentationChanged?.call(List.unmodifiable(_teams));
          _queueAutoSave();
          if (sheetContext.mounted) Navigator.pop(sheetContext);
        },
      ),
    );
  }

  Future<void> _renameTeam(Team team) async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    final languageCode = Localizations.localeOf(context).languageCode;
    final defaultName = defaultTeamName(
      number: team.number,
      color: team.color,
      nameByColor: preferences.getBool(nameTeamsByColorKey) ?? false,
      languageCode: languageCode,
    );
    final name = await TeamRenameDialog.show(
      context: context,
      team: team,
      defaultName: defaultName,
      existingNames: _teams
          .where((item) => item.number != team.number)
          .map((item) => item.name ?? ''),
    );
    if (name == null || !mounted) return;
    setState(() {
      _teams = [
        for (final item in _teams)
          if (item.number == team.number)
            item.copyWith(name: name, isCustomName: name != defaultName)
          else
            item,
      ];
    });
    _queueAutoSave();
  }

  Future<void> _copy() async {
    final l10n = AppLocalizations.of(context);
    try {
      await Clipboard.setData(ClipboardData(text: _matchText()));
    } on Object {
      _showMessage(l10n.copyError);
    }
  }

  Future<void> _share() async {
    final l10n = AppLocalizations.of(context);
    try {
      await SharePlus.instance.share(ShareParams(text: _matchText()));
    } on Object {
      _showMessage(l10n.shareError);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<GoalEditorResult?> _showGoalEditor(
    Team team,
    MatchGoal goal, {
    bool canDelete = false,
    bool showSkip = false,
  }) {
    return showModalBottomSheet<GoalEditorResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => GoalEditorSheet(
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
          ScheduleMatchCard(
            match: match,
            teamA: teamA,
            teamB: teamB,
            gameNumber: _gameNumber(slotIndex, matchIndex),
            fieldNumber: slot.matches.length > 1 ? matchIndex + 1 : null,
            onChangeScore: _changeScore,
            onMarkPlayed: _markPlayed,
            onResetPlayed: _resetPlayed,
            onEditGoal: _editGoal,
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
    final languageCode = Localizations.localeOf(context).languageCode;
    final playerStats = const PlayerStatisticsCalculator().calculate(
      teams: _teams,
      matches: matches,
    );
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        TeamStandingsTable(
          standings: standings,
          teamForId: _team,
          hasResults: hasResults,
          languageCode: languageCode,
          onTeamNamePressed: (team) => unawaited(_renameTeam(team)),
          onTeamColorPressed: (team) => unawaited(_openColorPicker(team)),
        ),
        const SizedBox(height: 12),
        PlayerStatisticsTables(
          statistics: playerStats,
          teams: _teams,
          matchesWithScoresFrom: _matchesWithScoresFrom,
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
            teamName: team.name ?? l10n.teamNumber(team.number),
            showTiers: showTiers,
            playersCountLabel: l10n.playersCount(team.playerCount),
            tierLabel: l10n.playerTier,
            onRename: () => unawaited(_renameTeam(team)),
            onColorPressed: () => unawaited(_openColorPicker(team)),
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
              tooltip: l10n.scheduleSettings,
              onPressed: () => unawaited(_editSettings()),
              icon: const Icon(Icons.tune),
            ),
            IconButton(
              tooltip: l10n.copy,
              onPressed: () => unawaited(_copy()),
              icon: const Icon(Icons.copy),
            ),
            IconButton(
              tooltip: l10n.share,
              onPressed: () => unawaited(_share()),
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
              label: Text(_savedScheduleId == null ? l10n.submit : l10n.saved),
            ),
          ),
        ),
      ),
    );
  }
}

enum _ExitAction { save, discard, cancel }
