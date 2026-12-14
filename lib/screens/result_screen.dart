import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../models/player.dart';
import '../models/split_result.dart';
import '../models/team.dart';
import '../models/team_color.dart';
import '../services/team_presentation.dart';
import '../services/team_splitter.dart';
import '../services/tier_splitter.dart';
import '../state/manual_teams_provider.dart';
import '../widgets/result_team_card.dart';
import '../widgets/schedule_settings_dialog.dart';
import '../widgets/team_color_picker.dart';
import '../widgets/team_rename_dialog.dart';
import 'schedule_screen.dart';

class ResultScreen extends ConsumerStatefulWidget {
  const ResultScreen({
    super.key,
    required this.players,
    required this.teamCount,
    this.weights,
    this.balancePlayerCount = true,
  });

  final List<Player> players;
  final int teamCount;
  final Map<int, int>? weights;
  final bool balancePlayerCount;

  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen> {
  final _scrollController = ScrollController();
  Timer? _autoScrollTimer;
  int _autoScrollDirection = 0;
  late final SplitResult _initialResult;
  bool _nameByColor = false;
  bool _dependenciesReady = false;
  bool _initialized = false;

  SplitResult get _result => ref.read(manualTeamsProvider).current;

  @override
  void initState() {
    super.initState();
    _initialResult = _split();
    _loadNameSetting();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dependenciesReady) {
      _dependenciesReady = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(manualTeamsProvider.notifier)
            .initialize(
              _applyPresentation(_initialResult),
              weights: widget.weights,
            );
        setState(() => _initialized = true);
      });
    }
  }

  @override
  void dispose() {
    _stopAutoScroll();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadNameSetting() async {
    final preferences = await SharedPreferences.getInstance();
    final nameByColor = preferences.getBool('name_teams_by_color') ?? false;
    if (!mounted) return;
    setState(() => _nameByColor = nameByColor);
    if (_initialized) {
      ref
          .read(manualTeamsProvider.notifier)
          .setResultPresentation(_applyPresentation(_result));
    }
  }

  SplitResult _applyPresentation(SplitResult result) {
    final locale = Localizations.localeOf(context).languageCode;
    final previous = {for (final team in _result.teams) team.number: team};
    final teams = result.teams.map((team) {
      final old = previous[team.number];
      final color =
          old?.color ??
          TeamColorData.defaultOrder[team.number <=
                  TeamColorData.defaultOrder.length
              ? team.number - 1
              : (team.number - 1) % TeamColorData.defaultOrder.length];
      final customName = old?.isCustomName ?? false;
      final name = customName
          ? old?.name ?? team.name
          : defaultTeamName(
              number: team.number,
              color: color,
              nameByColor: _nameByColor,
              languageCode: locale,
            );
      return team.copyWith(
        id: team.number,
        color: color,
        name: name,
        isCustomName: customName,
      );
    }).toList();
    return result.copyWith(teams: teams);
  }

  SplitResult _split() {
    final players = [
      for (var index = 0; index < widget.players.length; index++)
        widget.players[index].copyWith(
          id: widget.players[index].id ?? 'result-player-$index',
        ),
    ];
    if (widget.weights == null) {
      return TeamSplitter().split(players, widget.teamCount);
    }
    return TierSplitter().split(
      players: players,
      weights: widget.weights!,
      teamCount: widget.teamCount,
      balancePlayerCount: widget.balancePlayerCount,
    );
  }

  Future<void> _shuffle() async {
    final manualState = ref.read(manualTeamsProvider);
    if (manualState.hasManualChanges) {
      final l10n = AppLocalizations.of(context);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.reshuffleManualChangesTitle),
          content: Text(l10n.reshuffleManualChangesMessage),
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
      if (confirmed != true || !mounted) return;
    }
    ref
        .read(manualTeamsProvider.notifier)
        .initialize(_applyPresentation(_split()), weights: widget.weights);
  }

  String _asText() {
    final buffer = StringBuffer('Draftly\n\n');
    final locale = Localizations.localeOf(context).languageCode;
    for (final team in _result.teams) {
      buffer.writeln(
        '${team.name ?? 'Команда ${team.number}'} '
        '(${team.color.localizedName(locale)}):',
      );
      for (final player in team.players) {
        buffer.writeln('- ${player.name}');
      }
      buffer.writeln('Игроков: ${team.playerCount}');
      if (widget.weights != null) {
        buffer.writeln('Сила: ${team.strength}');
      }
      buffer.writeln();
    }
    final isRussian = locale == 'ru';
    buffer.writeln(
      isRussian
          ? 'Разница в количестве игроков: ${_result.difference}'
          : 'Player count difference: ${_result.difference}',
    );
    if (widget.weights != null) {
      buffer.writeln(
        isRussian
            ? 'Разница сил: ${_result.strengthDifference}'
            : 'Strength difference: ${_result.strengthDifference}',
      );
    }
    return buffer.toString();
  }

  Future<void> _setNameByColor(bool value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('name_teams_by_color', value);
    setState(() => _nameByColor = value);
    ref
        .read(manualTeamsProvider.notifier)
        .setResultPresentation(_applyPresentation(_result));
  }

  Future<void> _openRename(Team team) async {
    final locale = Localizations.localeOf(context).languageCode;
    final defaultName = defaultTeamName(
      number: team.number,
      color: team.color,
      nameByColor: _nameByColor,
      languageCode: locale,
    );
    final name = await TeamRenameDialog.show(
      context: context,
      team: team,
      defaultName: defaultName,
      existingNames: _result.teams
          .where((item) => item.number != team.number)
          .map((item) => item.name ?? ''),
    );
    if (name == null) return;
    final teams = _result.teams.map((item) {
      if (item.number != team.number) return item;
      return item.copyWith(name: name, isCustomName: name != defaultName);
    }).toList();
    ref
        .read(manualTeamsProvider.notifier)
        .setResultPresentation(_result.copyWith(teams: teams));
  }

  Future<void> _openColorPicker(Team team) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => TeamColorPicker(
        teams: _result.teams,
        currentTeam: team,
        onSelected: (color, occupiedBy) {
          Navigator.pop(context);
          final teams = _result.teams.map((item) {
            if (occupiedBy != null &&
                item.number == occupiedBy.number &&
                !occupiedBy.color.isMulticolor) {
              return item.copyWith(
                color: team.color,
                name: item.isCustomName
                    ? item.name
                    : defaultTeamName(
                        number: item.number,
                        color: team.color,
                        nameByColor: _nameByColor,
                        languageCode: Localizations.localeOf(
                          context,
                        ).languageCode,
                      ),
              );
            }
            if (item.number == team.number) {
              return item.copyWith(
                color: color,
                name: item.isCustomName
                    ? item.name
                    : defaultTeamName(
                        number: item.number,
                        color: color,
                        nameByColor: _nameByColor,
                        languageCode: Localizations.localeOf(
                          context,
                        ).languageCode,
                      ),
              );
            }
            return item;
          }).toList();
          ref
              .read(manualTeamsProvider.notifier)
              .setResultPresentation(_result.copyWith(teams: teams));
        },
      ),
    );
  }

  Future<void> _movePlayer(DraggedPlayer dragged, int targetTeamNumber) async {
    final controller = ref.read(manualTeamsProvider.notifier);
    final l10n = AppLocalizations.of(context);
    if (!await _confirmDraftScheduleReset()) return;

    final outcome = controller.movePlayer(dragged.player.id!, targetTeamNumber);
    if (!mounted) return;
    if (outcome == TeamMoveOutcome.sourceWouldBeEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.emptyTeamMoveDenied)));
      return;
    }
    if (outcome != TeamMoveOutcome.moved) return;
    final target = ref
        .read(manualTeamsProvider)
        .current
        .teams
        .firstWhere((team) => team.number == targetTeamNumber);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.playerMovedToTeam(
            dragged.player.name,
            target.name ?? l10n.teamNumber(target.number),
          ),
        ),
        action: SnackBarAction(label: l10n.undo, onPressed: controller.undo),
      ),
    );
  }

  Future<bool> _confirmDraftScheduleReset() async {
    final controller = ref.read(manualTeamsProvider.notifier);
    if (!ref.read(manualTeamsProvider).hasDraftSchedule) return true;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.draftScheduleResetTitle),
        content: Text(l10n.draftScheduleResetMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.resetToOriginal),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return false;
    controller.markDraftScheduleFinished();
    return true;
  }

  Future<void> _chooseTeam(Team source, Player player) async {
    final l10n = AppLocalizations.of(context);
    final target = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.chooseTeam),
        children: [
          for (final team in _result.teams)
            if (team.number != source.number)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, team.number),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: team.color.isMulticolor
                          ? Colors.blue
                          : Color(team.color.argb),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        team.name ?? l10n.teamNumber(team.number),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
    if (target == null || !mounted) return;
    await _movePlayer(
      DraggedPlayer(player: player, sourceTeamNumber: source.number),
      target,
    );
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_scrollController.hasClients) return;
    final height = MediaQuery.sizeOf(context).height;
    const edgeSize = 96.0;
    final direction = details.globalPosition.dy < edgeSize
        ? -1
        : details.globalPosition.dy > height - edgeSize
        ? 1
        : 0;
    if (direction == 0) {
      _stopAutoScroll();
      return;
    }
    if (_autoScrollTimer?.isActive == true &&
        direction == _autoScrollDirection) {
      return;
    }
    _stopAutoScroll();
    _autoScrollDirection = direction;
    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!_scrollController.hasClients) return;
      final position = _scrollController.position;
      final next = (position.pixels + direction * 14).clamp(
        0.0,
        position.maxScrollExtent,
      );
      if (next == position.pixels) {
        _stopAutoScroll();
      } else {
        _scrollController.jumpTo(next);
      }
    });
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    _autoScrollDirection = 0;
  }

  Future<void> _resetTeams() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.resetTeamsTitle),
        content: Text(l10n.resetTeamsMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.resetToOriginal),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    if (!await _confirmDraftScheduleReset() || !mounted) return;
    ref.read(manualTeamsProvider.notifier).resetToOriginal();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.teamsReset)));
  }

  void _copy() {
    Clipboard.setData(ClipboardData(text: _asText()));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Результат скопирован')));
  }

  Future<void> _share() async {
    await SharePlus.instance.share(ShareParams(text: _asText()));
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final state = ref.watch(manualTeamsProvider);
    final result = state.current;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Результат'),
        actions: [
          IconButton(
            onPressed: _copy,
            tooltip: 'Копировать',
            icon: const Icon(Icons.copy),
          ),
          IconButton(
            onPressed: _share,
            tooltip: 'Поделиться',
            icon: const Icon(Icons.share),
          ),
        ],
      ),
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              Localizations.localeOf(context).languageCode == 'ru'
                  ? 'Называть команды по цвету'
                  : 'Name teams by color',
            ),
            value: _nameByColor,
            onChanged: _setNameByColor,
          ),
          if (state.hasManualChanges) ...[
            Text(
              l10n.manualRosterChanged,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _resetTeams,
                icon: const Icon(Icons.restart_alt),
                label: Text(l10n.resetToOriginal),
              ),
            ),
          ],
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            alignment: Alignment.topCenter,
            child: Column(
              children: [
                for (final team in result.teams)
                  ResultTeamCard(
                    team: team,
                    showStrength: widget.weights != null,
                    onColorPressed: () => _openColorPicker(team),
                    onRenamePressed: () => _openRename(team),
                    onMovePlayer: (dragged) =>
                        _movePlayer(dragged, team.number),
                    onChooseTeam: _chooseTeam,
                    onDragUpdate: _onDragUpdate,
                    onDragEnd: _stopAutoScroll,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              widget.weights == null
                  ? l10n.playerCountDifference(result.difference)
                  : l10n.strengthDifference(result.strengthDifference),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _shuffle,
            icon: const Icon(Icons.shuffle),
            label: const Text('Перемешать заново'),
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: _result.teams.length < 2
                ? null
                : () async {
                    final settings = await ScheduleSettingsDialog.show(
                      context: context,
                      teamCount: _result.teams.length,
                    );
                    if (settings == null || !context.mounted) return;
                    ref
                        .read(manualTeamsProvider.notifier)
                        .markDraftScheduleCreated();
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ScheduleScreen(
                          teams: result.teams,
                          initialSettings: settings,
                          onScheduleSubmitted: ref
                              .read(manualTeamsProvider.notifier)
                              .markDraftScheduleFinished,
                          onUnsavedScheduleDiscarded: ref
                              .read(manualTeamsProvider.notifier)
                              .markDraftScheduleFinished,
                          onTeamPresentationChanged: (teams) => ref
                              .read(manualTeamsProvider.notifier)
                              .setResultPresentation(
                                _result.copyWith(teams: teams),
                              ),
                        ),
                      ),
                    );
                  },
            icon: const Icon(Icons.calendar_month),
            label: Text(
              Localizations.localeOf(context).languageCode == 'ru'
                  ? 'Составить расписание'
                  : 'Create schedule',
            ),
          ),
        ],
      ),
    );
  }
}
