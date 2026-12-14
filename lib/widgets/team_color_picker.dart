import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/team.dart';
import '../models/team_color.dart';

class TeamColorPicker extends StatelessWidget {
  const TeamColorPicker({
    super.key,
    required this.teams,
    required this.currentTeam,
    required this.onSelected,
  });

  final List<Team> teams;
  final Team currentTeam;
  final void Function(TeamColor selected, Team? occupiedBy) onSelected;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                locale == 'ru' ? 'Выбрать цвет команды' : 'Choose team color',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 4,
                childAspectRatio: 0.75,
                shrinkWrap: true,
                primary: false,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  ...TeamColor.values.map((color) {
                    Team? occupiedBy;
                    final assignedTo = <Team>[];
                    for (final team in teams) {
                      if ((team.id ?? team.number) !=
                              (currentTeam.id ?? currentTeam.number) &&
                          team.color == color) {
                        assignedTo.add(team);
                      }
                    }
                    if (assignedTo.isNotEmpty) occupiedBy = assignedTo.first;
                    final isOccupied =
                        !color.isMulticolor &&
                        occupiedBy != null &&
                        teams.length <= TeamColorData.defaultOrder.length;
                    return InkWell(
                      onTap: () async {
                        if (isOccupied) {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(
                                AppLocalizations.of(
                                  context,
                                ).confirmSwapColorsTitle,
                              ),
                              content: Text(
                                AppLocalizations.of(
                                  context,
                                ).confirmSwapColorsMessage(
                                  currentTeam.name ??
                                      AppLocalizations.of(
                                        context,
                                      ).teamNumber(currentTeam.number),
                                  occupiedBy!.name ??
                                      AppLocalizations.of(
                                        context,
                                      ).teamNumber(occupiedBy.number),
                                ),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: Text(
                                    AppLocalizations.of(context).cancel,
                                  ),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: Text(
                                    AppLocalizations.of(context).swapColors,
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return;
                        }
                        onSelected(color, isOccupied ? occupiedBy : null);
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: color.isMulticolor
                                  ? const LinearGradient(
                                      colors: [
                                        Colors.red,
                                        Colors.yellow,
                                        Colors.green,
                                        Colors.blue,
                                        Colors.purple,
                                      ],
                                    )
                                  : null,
                              color: color.isMulticolor
                                  ? null
                                  : Color(color.argb),
                              border: Border.all(
                                color: Theme.of(context).colorScheme.outline,
                              ),
                            ),
                            child: isOccupied
                                ? Icon(
                                    Icons.swap_horiz,
                                    color: color.isDark
                                        ? Colors.white
                                        : Colors.black,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            assignedTo.isNotEmpty
                                ? '${color.localizedName(locale)} · ${assignedTo.map((team) => team.number).join(', ')}'
                                : color.localizedName(locale),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
