import 'dart:io';

import 'package:draftly_app/app.dart';
import 'package:draftly_app/core/constants/settings_keys.dart';
import 'package:draftly_app/state/app_settings_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('home exposes language and theme menus with selected options', (
    tester,
  ) async {
    await tester.pumpWidget(
      const DraftlyApp(
        initialSettings: AppSettings(
          locale: AppLocalePreference.ru,
          theme: AppThemePreference.system,
        ),
      ),
    );

    expect(find.byKey(const ValueKey('home_language_button')), findsOneWidget);
    expect(find.byKey(const ValueKey('home_theme_button')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home_language_button')));
    await tester.pumpAndSettle();
    expect(find.text('Как в системе'), findsOneWidget);
    expect(find.text('Русский'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(find.text('Русский'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('home_theme_button')));
    await tester.pumpAndSettle();
    expect(find.text('Как в системе'), findsOneWidget);
    expect(find.text('Светлая'), findsOneWidget);
    expect(find.text('Тёмная'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets('theme choice applies immediately and persists', (tester) async {
    await tester.pumpWidget(
      const DraftlyApp(
        initialSettings: AppSettings(locale: AppLocalePreference.ru),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('home_theme_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Тёмная'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(settingsThemeModeKey), 'dark');

    await tester.tap(find.byKey(const ValueKey('home_theme_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Как в системе'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
    expect(preferences.getString(settingsThemeModeKey), 'system');
  });

  testWidgets('language choice applies and restores after app recreation', (
    tester,
  ) async {
    await tester.pumpWidget(const DraftlyApp());
    await tester.tap(find.byKey(const ValueKey('home_language_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Enter players'), findsOneWidget);
    expect(find.text('Ввести игроков'), findsNothing);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(settingsLocaleKey), 'en');

    await tester.pumpWidget(const SizedBox.shrink());
    final restored = await AppSettings.load();
    await tester.pumpWidget(DraftlyApp(initialSettings: restored));
    await tester.pumpAndSettle();
    expect(find.text('Enter players'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home_language_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('System default'));
    await tester.pumpAndSettle();
    expect(preferences.getString(settingsLocaleKey), 'system');
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).locale, isNull);
  });

  testWidgets('unknown saved settings fall back to system defaults', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      settingsThemeModeKey: 123,
      settingsLocaleKey: 'xx',
    });
    final settings = await AppSettings.load();

    await tester.pumpWidget(DraftlyApp(initialSettings: settings));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
    expect(tester.takeException(), isNull);
  });

  for (final theme in AppThemePreference.values) {
    testWidgets('home fits 320dp at 2x text scale in ${theme.name} theme', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 800),
            textScaler: TextScaler.linear(2),
          ),
          child: DraftlyApp(
            initialSettings: AppSettings(
              locale: AppLocalePreference.ru,
              theme: theme,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }

  test('pubspec and README identify version 8.3 consistently', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final readme = File('README.md').readAsStringSync();
    final version = RegExp(
      r'^version:\s*(\d+\.\d+)\.0\+(\d+)$',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(version, isNotNull);
    expect(version!.group(1), '8.3');
    expect(version.group(2), '17');
    expect(readme, contains('Текущая версия: 8.3'));
    expect(
      readme.indexOf('| 8.3 | малая |'),
      lessThan(readme.indexOf('| 8.2 | малая |')),
    );
    expect(
      readme.indexOf('| 8.2 | малая |'),
      lessThan(readme.indexOf('| 8.0 | большая |')),
    );
  });
}
