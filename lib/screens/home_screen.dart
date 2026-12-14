import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/tier_list_document.dart';
import '../state/app_settings_provider.dart';
import '../state/app_version_provider.dart';
import '../state/saved_schedules_provider.dart';
import 'saved_schedules_screen.dart';
import 'text_mode_screen.dart';
import 'tier_lists_screen.dart';
import 'tier_mode_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedSchedules = ref.watch(savedSchedulesProvider);
    final settings = ref.watch(appSettingsProvider);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Draftly'),
        actions: [
          Semantics(
            button: true,
            label: l10n.language,
            child: PopupMenuButton<AppLocalePreference>(
              key: const ValueKey('home_language_button'),
              tooltip: l10n.language,
              icon: const Icon(Icons.language),
              onSelected: (value) => unawaited(
                ref.read(appSettingsProvider.notifier).setLocale(value),
              ),
              itemBuilder: (context) => [
                _localeMenuItem(
                  AppLocalePreference.system,
                  l10n.systemDefault,
                  settings.locale,
                ),
                _localeMenuItem(
                  AppLocalePreference.ru,
                  'Русский',
                  settings.locale,
                ),
                _localeMenuItem(
                  AppLocalePreference.en,
                  'English',
                  settings.locale,
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: l10n.theme,
            child: PopupMenuButton<AppThemePreference>(
              key: const ValueKey('home_theme_button'),
              tooltip: l10n.theme,
              icon: Icon(_themeIcon(settings.theme)),
              onSelected: (value) => unawaited(
                ref.read(appSettingsProvider.notifier).setTheme(value),
              ),
              itemBuilder: (context) => [
                _themeMenuItem(
                  AppThemePreference.system,
                  l10n.systemDefault,
                  settings.theme,
                ),
                _themeMenuItem(
                  AppThemePreference.light,
                  l10n.lightTheme,
                  settings.theme,
                ),
                _themeMenuItem(
                  AppThemePreference.dark,
                  l10n.darkTheme,
                  settings.theme,
                ),
              ],
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final inputPlayersCard = _ModeCard(
            icon: Icons.edit_note,
            title: l10n.enterPlayers,
            description: l10n.enterPlayersDescription,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const TextModeScreen()),
            ),
          );
          final teamsFromTiersCard = _ModeCard(
            icon: Icons.groups,
            title: l10n.teamsFromTierList,
            description: l10n.teamsFromTierListDescription,
            onTap: () => _openTierMode(context),
          );
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                l10n.homeTitle,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.homeSubtitle,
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
              _SectionHeading(title: l10n.constructor),
              _ModeCard(
                icon: Icons.leaderboard,
                title: l10n.tierListConstructorTitle,
                description: l10n.tierListDescription,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const TierListsScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              _SectionHeading(title: l10n.modes),
              if (constraints.maxWidth >= 600)
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 14,
                  children: [inputPlayersCard, teamsFromTiersCard],
                )
              else
                inputPlayersCard,
              if (constraints.maxWidth < 600) teamsFromTiersCard,
              const SizedBox(height: 12),
              ref
                  .watch(appVersionProvider)
                  .when(
                    data: (version) {
                      final versionParts = version.split('.');
                      final displayVersion = versionParts.length >= 2
                          ? '${versionParts[0]}.${versionParts[1]}'
                          : version;
                      return Text(
                        'Draftly v$displayVersion',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (error, stackTrace) => const SizedBox.shrink(),
                  ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openTierMode(BuildContext context) async {
    final document = await Navigator.of(context).push<TierListDocument>(
      MaterialPageRoute<TierListDocument>(
        builder: (_) => const TierListsScreen(selecting: true),
      ),
    );
    if (document == null || !context.mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TierModeScreen(initialDocument: document),
      ),
    );
  }

  PopupMenuItem<AppLocalePreference> _localeMenuItem(
    AppLocalePreference value,
    String title,
    AppLocalePreference selected,
  ) {
    return PopupMenuItem<AppLocalePreference>(
      key: ValueKey('locale_option_${value.name}'),
      value: value,
      child: _MenuOption(title: title, selected: value == selected),
    );
  }

  PopupMenuItem<AppThemePreference> _themeMenuItem(
    AppThemePreference value,
    String title,
    AppThemePreference selected,
  ) {
    return PopupMenuItem<AppThemePreference>(
      key: ValueKey('theme_option_${value.name}'),
      value: value,
      child: _MenuOption(title: title, selected: value == selected),
    );
  }

  IconData _themeIcon(AppThemePreference theme) => switch (theme) {
    AppThemePreference.system => Icons.brightness_auto,
    AppThemePreference.light => Icons.light_mode,
    AppThemePreference.dark => Icons.dark_mode,
  };
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _MenuOption extends StatelessWidget {
  const _MenuOption({required this.title, required this.selected});

  final String title;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title)),
        if (selected) const Icon(Icons.check, size: 18),
      ],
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
