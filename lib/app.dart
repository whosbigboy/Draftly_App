import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'l10n/app_localizations.dart';
import 'screens/home_screen.dart';
import 'state/app_settings_provider.dart';

class DraftlyApp extends StatelessWidget {
  const DraftlyApp({super.key, this.initialSettings = const AppSettings()});

  final AppSettings initialSettings;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        initialAppSettingsProvider.overrideWithValue(initialSettings),
      ],
      child: const _DraftlyMaterialApp(),
    );
  }
}

class _DraftlyMaterialApp extends ConsumerWidget {
  const _DraftlyMaterialApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    return MaterialApp(
      title: 'Draftly',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          border: OutlineInputBorder(),
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          border: OutlineInputBorder(),
        ),
      ),
      themeMode: settings.themeMode,
      locale: settings.localeOverride,
      supportedLocales: const [Locale('ru'), Locale('en')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const HomeScreen(),
    );
  }
}
