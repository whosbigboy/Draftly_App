import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../../models/saved_schedule.dart';
import '../../models/team_color.dart';
import '../../services/saved_schedule_repository.dart';
import '../../state/saved_schedules_provider.dart';
import '../../widgets/save_schedule_dialog.dart';
import '../schedule_screen.dart';

class SavedSchedulesScreen extends ConsumerStatefulWidget {
  const SavedSchedulesScreen({super.key});

  @override
  ConsumerState<SavedSchedulesScreen> createState() =>
      _SavedSchedulesScreenState();
}

class _SavedSchedulesScreenState extends ConsumerState<SavedSchedulesScreen> {
  Future<void> _openSchedule(SavedSchedule schedule) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ScheduleScreen(
          teams: schedule.teams,
          initialSettings: schedule.settings,
          savedSchedule: schedule,
        ),
      ),
    );
    if (mounted) await ref.read(savedSchedulesProvider.notifier).refresh();
  }

  Future<void> _rename(SavedSchedule schedule) async {
    final snapshot = ref.read(savedSchedulesProvider).asData?.value;
    if (snapshot == null) return;
    final name = await SaveScheduleDialog.show(
      context: context,
      initialName: schedule.name,
      existingNames: snapshot.schedules
          .where((saved) => saved.id != schedule.id)
          .map((saved) => saved.name)
          .toList(),
      excludingName: schedule.name,
    );
    if (name == null || !mounted) return;
    try {
      await ref.read(savedSchedulesProvider.notifier).rename(schedule.id, name);
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  Future<bool> _confirmDelete(SavedSchedule schedule) async {
    final l10n = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.confirmDeleteScheduleTitle),
            content: Text(l10n.confirmDeleteScheduleMessage),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.deleteSchedule),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _delete(SavedSchedule schedule) async {
    try {
      await ref.read(savedSchedulesProvider.notifier).delete(schedule.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).scheduleDeleted)),
        );
      }
    } catch (error) {
      if (mounted) _showError(error);
    }
  }

  void _showError(Object error) {
    final l10n = AppLocalizations.of(context);
    final message = error is SavedScheduleLimitException
        ? l10n.scheduleLimitReached
        : l10n.scheduleSaveError;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final savedSchedules = ref.watch(savedSchedulesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.savedSchedules)),
      body: savedSchedules.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.scheduleLoadError),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () =>
                      ref.read(savedSchedulesProvider.notifier).refresh(),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
        data: (snapshot) {
          if (snapshot.schedules.isEmpty &&
              !snapshot.hasCorruptRecords &&
              !snapshot.hasNewerSchema) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_month_outlined,
                      size: 56,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(l10n.noSavedSchedules, textAlign: TextAlign.center),
                  ],
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (snapshot.hasCorruptRecords)
                _WarningBanner(message: l10n.partialSchedulesLoad),
              if (snapshot.hasNewerSchema)
                _WarningBanner(message: l10n.newerSchedulesVersion),
              ...snapshot.schedules.map(
                (schedule) => _scheduleTile(schedule, l10n),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _scheduleTile(SavedSchedule schedule, AppLocalizations l10n) {
    final locale = Localizations.localeOf(context).languageCode;
    final played = schedule.matches
        .where((savedMatch) => savedMatch.match.isFinished)
        .length;
    return Dismissible(
      key: ValueKey(schedule.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDelete(schedule),
      onDismissed: (_) => _delete(schedule),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.delete, color: Theme.of(context).colorScheme.onError),
      ),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          onTap: () => _openSchedule(schedule),
          title: Text(
            schedule.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(DateFormat.yMMMd(locale).format(schedule.updatedAt)),
                const SizedBox(height: 2),
                Text(
                  l10n.savedScheduleStats(
                    schedule.teams.length,
                    schedule.matches.length,
                  ),
                ),
                Text(l10n.playedProgress(played, schedule.matches.length)),
                if (schedule.teams.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    children: [
                      for (final team in schedule.teams)
                        _TeamColorDot(color: team.color),
                    ],
                  ),
                ],
              ],
            ),
          ),
          trailing: PopupMenuButton<_ScheduleAction>(
            tooltip: l10n.moreOptions,
            onSelected: (action) async {
              if (action == _ScheduleAction.rename) {
                await _rename(schedule);
              } else if (await _confirmDelete(schedule) && mounted) {
                await _delete(schedule);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _ScheduleAction.rename,
                child: Text(l10n.renameSchedule),
              ),
              PopupMenuItem(
                value: _ScheduleAction.delete,
                child: Text(l10n.deleteSchedule),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _ScheduleAction { rename, delete }

class _TeamColorDot extends StatelessWidget {
  const _TeamColorDot({required this.color});

  final TeamColor color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.isMulticolor ? null : Color(color.argb),
        gradient: color.isMulticolor
            ? const LinearGradient(
                colors: [Colors.red, Colors.yellow, Colors.green, Colors.blue],
              )
            : null,
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.tertiaryContainer,
      child: Padding(padding: const EdgeInsets.all(12), child: Text(message)),
    );
  }
}
