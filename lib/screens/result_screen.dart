import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/player.dart';
import '../models/split_result.dart';
import '../services/team_splitter.dart';
import '../services/tier_splitter.dart';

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
  late SplitResult _result;

  @override
  void initState() {
    super.initState();
    _result = _split();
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
      _result = _split();
    });
  }

  String _asText() {
    final buffer = StringBuffer('Draftly\n\n');
    for (final team in _result.teams) {
      buffer.writeln('Команда ${team.number}:');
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

  void _copy() {
    Clipboard.setData(ClipboardData(text: _asText()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Результат скопирован')),
    );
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
          IconButton(onPressed: _copy, tooltip: 'Копировать', icon: const Icon(Icons.copy)),
          IconButton(onPressed: _share, tooltip: 'Поделиться', icon: const Icon(Icons.share)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ..._result.teams.map(
            (team) => Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Команда ${team.number}', style: Theme.of(context).textTheme.titleLarge),
                    const Divider(),
                    ...team.players.map(
                      (player) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          child: Text(player.tier?.toString() ?? '${team.number}'),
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
            child: Text(widget.weights == null
                ? 'Разница: ${_result.difference} игрока'
                : 'Разница силы: ${_result.strengthDifference}'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _shuffle,
            icon: const Icon(Icons.shuffle),
            label: const Text('Перемешать заново'),
          ),
        ],
      ),
    );
  }
}
