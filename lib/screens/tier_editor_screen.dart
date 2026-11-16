import 'package:flutter/material.dart';

class TierEditor extends StatelessWidget {
  const TierEditor({
    super.key,
    required this.controllers,
    this.importedTiers,
    this.selectedPlayers = const <String>{},
    this.onSelectionChanged,
    this.editingTiers = const <int>{},
    this.onEditTier,
    this.onDeletePlayer,
    this.addControllers,
    this.onAddPlayer,
  });

  final List<TextEditingController> controllers;
  final Map<int, List<String>>? importedTiers;
  final Set<String> selectedPlayers;
  final ValueChanged<String>? onSelectionChanged;
  final Set<int> editingTiers;
  final ValueChanged<int>? onEditTier;
  final void Function(int tier, String name)? onDeletePlayer;
  final List<TextEditingController>? addControllers;
  final void Function(int tier, String name)? onAddPlayer;

  static const _colors = [
    Colors.red,
    Colors.orange,
    Colors.amber,
    Colors.lightGreen,
    Colors.blue,
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < 5; index++)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Chip(
                        label: Text('Тир ${index + 1}'),
                        avatar: CircleAvatar(backgroundColor: _colors[index]),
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
                    )
                  else
                    ...importedTiers![index + 1]!.map(
                      (name) => editingTiers.contains(index + 1)
                          ? ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(name),
                              trailing: IconButton(
                                tooltip: 'Удалить игрока из тира',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () =>
                                    onDeletePlayer?.call(index + 1, name),
                              ),
                            )
                          : CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              value: selectedPlayers.contains(name),
                              title: Text(name),
                              onChanged: (_) =>
                                  onSelectionChanged?.call(name),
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
