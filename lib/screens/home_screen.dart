import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../state/saved_schedules_provider.dart';
import 'saved_schedules/saved_schedules_screen.dart';
import 'text_mode_screen.dart';
import 'tier_mode_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedSchedules = ref.watch(savedSchedulesProvider);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Draftly')),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final cards = [
            _ModeCard(
              icon: Icons.edit_note,
              title: 'Ввести игроков',
              description:
                  'Введите имена вручную или загрузите список из .txt.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const TextModeScreen()),
              ),
            ),
            _ModeCard(
              icon: Icons.leaderboard,
              title: 'Тир-лист',
              description: 'Балансируйте команды с учётом силы игроков.',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const TierModeScreen()),
              ),
            ),
          ];
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Честно делите игроков на команды',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Выберите режим, добавьте игроков и получите случайные команды.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              FilledButton.tonalIcon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SavedSchedulesScreen(),
                  ),
                ),
                icon: const Icon(Icons.bookmarks_outlined),
                label: Text(
                  savedSchedules.when(
                    data: (snapshot) =>
                        l10n.savedSchedulesCount(snapshot.schedules.length),
                    loading: () => l10n.savedSchedules,
                    error: (_, _) => l10n.savedSchedules,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (constraints.maxWidth >= 600)
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 14,
                  children: cards,
                )
              else
                ...cards,
            ],
          );
        },
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(
                icon,
                size: 36,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(description),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
