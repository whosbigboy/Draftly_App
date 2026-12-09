import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/player.dart';
import '../models/split_result.dart';
import '../models/team.dart';
import '../models/team_color.dart';
import '../services/team_presentation.dart';
import '../services/team_splitter.dart';
import '../services/tier_splitter.dart';
import '../widgets/schedule_settings_dialog.dart';
import '../widgets/team_color_picker.dart';
import '../widgets/team_rename_dialog.dart';
import 'schedule_screen.dart';

class ResultScreen extends StatefulWidget {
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
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  SplitResult _result = const SplitResult(teams: []);
  bool _nameByColor = false;
  bool _dependenciesReady = false;

  @override
  void initState() {
    super.initState();
    _result = _split();
    _loadNameSetting();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dependenciesReady) {
      _dependenciesReady = true;
      setState(() {
        _result = _applyPresentation(_result);
      });
    }
  }

  Future<void> _loadNameSetting() async {
    final preferences = await SharedPreferences.getInstance();
    final nameByColor = preferences.getBool('name_teams_by_color') ?? false;
    if (!mounted) return;
    setState(() {
      _nameByColor = nameByColor;
      _result = _applyPresentation(_result);
    });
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
    if (widget.weights == null) {
      return TeamSplitter().split(widget.players, widget.teamCount);
    }
    return TierSplitter().split(
      players: widget.players,
      weights: widget.weights!,
      teamCount: widget.teamCount,
      balancePlayerCount: widget.balancePlayerCount,
    );
  }

  void _shuffle() {
    setState(() {
      _result = _applyPresentation(_split());
    });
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
    buffer.writeln('Разница в количестве игроков: ${_result.difference}');
    return buffer.toString();
  }

  Future<void> _setNameByColor(bool value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('name_teams_by_color', value);
    setState(() {
      _nameByColor = value;
      _result = _applyPresentation(_result);
    });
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
    setState(() {
      final teams = _result.teams.map((item) {
        if (item.number != team.number) return item;
        return item.copyWith(name: name, isCustomName: name != defaultName);
      }).toList();
      _result = _result.copyWith(teams: teams);
    });
  }

  Future<void> _openColorPicker(Team team) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => TeamColorPicker(
        teams: _result.teams,
        currentTeam: team,
        onSelected: (color, occupiedBy) {
          Navigator.pop(context);
          setState(() {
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
            _result = _result.copyWith(teams: teams);
          });
        },
      ),
    );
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
          ..._result.teams.map(
            (team) => Card(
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
                            onTap: () => _openColorPicker(team),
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
                              team.name ?? 'Команда ${team.number}',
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
                            tooltip: 'Переименовать',
                            onPressed: () => _openRename(team),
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
                    ...team.players.map(
                      (player) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          child: Text(
                            player.tier?.toString() ?? '${team.number}',
                          ),
                        ),
                        title: Text(player.name),
                      ),
                    ),
                    Text('Игроков: ${team.playerCount}'),
                    if (widget.weights != null)
                      Text('Сумма силы: ${team.strength}'),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              widget.weights == null
                  ? 'Разница: ${_result.difference} игрока'
                  : 'Разница силы: ${_result.strengthDifference}',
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
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ScheduleScreen(
                          teams: _result.teams,
                          initialSettings: settings,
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
