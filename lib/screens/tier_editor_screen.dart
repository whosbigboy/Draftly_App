import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/player.dart';
import '../state/tier_presence_provider.dart';

class TierEditor extends ConsumerWidget {
  const TierEditor({
    super.key,
    required this.controllers,
    this.importedTiers,
    this.editingTiers = const <int>{},
    this.onEditTier,
    this.onDeletePlayer,
    this.onRenamePlayer,
    this.addControllers,
    this.onAddPlayer,
    this.onManualPlayersChanged,
    this.participatingTiers = const <int>{1, 2, 3, 4, 5},
    this.onTierParticipationChanged,
    this.onPresenceChanged,
  });

  final List<TextEditingController> controllers;
  final Map<int, List<Player>>? importedTiers;
  final Set<int> editingTiers;
  final ValueChanged<int>? onEditTier;
  final void Function(int tier, Player player)? onDeletePlayer;
  final ValueChanged<Player>? onRenamePlayer;
  final List<TextEditingController>? addControllers;
  final void Function(int tier, String name)? onAddPlayer;
  final VoidCallback? onManualPlayersChanged;
  final Set<int> participatingTiers;
  final ValueChanged<int>? onTierParticipationChanged;
  final VoidCallback? onPresenceChanged;

  static const _colors = [
    Colors.red,
    Colors.orange,
    Colors.amber,
    Colors.lightGreen,
    Colors.blue,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final presentPlayerIds = ref.watch(tierPresenceProvider);
    return Column(
      children: [
        for (var index = 0; index < 5; index++)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    children: [
                      Chip(
                        label: Text('Тир ${index + 1}'),
                        avatar: CircleAvatar(backgroundColor: _colors[index]),
                      ),
                      if (importedTiers != null)
                        Switch(
                          key: ValueKey('participating_tier_${index + 1}'),
                          value: participatingTiers.contains(index + 1),
                          onChanged: (_) =>
                              onTierParticipationChanged?.call(index + 1),
                        ),
                      if (importedTiers != null)
                        IconButton(
                          tooltip: editingTiers.contains(index + 1)
                              ? 'Завершить редактирование'
                              : 'Редактировать тир',
                          onPressed: () => onEditTier?.call(index + 1),
                          icon: Icon(
                            editingTiers.contains(index + 1)
                                ? Icons.check
                                : Icons.edit,
                          ),
                        ),
                    ],
                  ),
                  if (importedTiers == null)
                    TextField(
                      controller: controllers[index],
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: 'Игроки тира ${index + 1}',
                        hintText: 'Имена через запятую или с новой строки',
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (_) => onManualPlayersChanged?.call(),
                    )
                  else
                    ...importedTiers![index + 1]!.map(
                      (player) => editingTiers.contains(index + 1)
                          ? ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                player.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    key: ValueKey(
                                      'rename_tier_player_${player.id}',
                                    ),
                                    tooltip: l10n.renamePlayer,
                                    onPressed: () =>
                                        onRenamePlayer?.call(player),
                                    icon: const Icon(Icons.edit),
                                  ),
                                  IconButton(
                                    tooltip: 'Удалить игрока из тира',
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () =>
                                        onDeletePlayer?.call(index + 1, player),
                                  ),
                                ],
                              ),
                            )
                          : CheckboxListTile(
                              key: ValueKey('present_tier_player_${player.id}'),
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              value: presentPlayerIds.contains(player.id),
                              title: Text(
                                player.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onChanged: (_) {
                                ref
                                    .read(tierPresenceProvider.notifier)
                                    .toggle(player.id!);
                                onPresenceChanged?.call();
                              },
                            ),
                    ),
                  if (editingTiers.contains(index + 1))
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: addControllers?[index],
                            decoration: const InputDecoration(
                              hintText: 'Имя нового игрока',
                              isDense: true,
                            ),
                            onSubmitted: (name) =>
                                onAddPlayer?.call(index + 1, name),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Добавить игрока',
                          icon: const Icon(Icons.add_circle),
                          onPressed: () => onAddPlayer?.call(
                            index + 1,
                            addControllers?[index].text ?? '',
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
