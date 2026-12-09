import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/settings_keys.dart';

enum AppThemePreference { system, light, dark }

enum AppLocalePreference { system, ru, en }

class AppSettings {
  const AppSettings({
    this.theme = AppThemePreference.system,
    this.locale = AppLocalePreference.system,
  });

  final AppThemePreference theme;
  final AppLocalePreference locale;

  ThemeMode get themeMode => switch (theme) {
    AppThemePreference.system => ThemeMode.system,
    AppThemePreference.light => ThemeMode.light,
    AppThemePreference.dark => ThemeMode.dark,
  };

  Locale? get localeOverride => switch (locale) {
    AppLocalePreference.system => null,
    AppLocalePreference.ru => const Locale('ru'),
    AppLocalePreference.en => const Locale('en'),
  };

  static Future<AppSettings> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return AppSettings(
        theme: _themeFromValue(preferences.get(settingsThemeModeKey)),
        locale: _localeFromValue(preferences.get(settingsLocaleKey)),
      );
    } on Object catch (error, stackTrace) {
      developer.log(
        'Could not load app settings; using system defaults.',
        error: error,
        stackTrace: stackTrace,
      );
      return const AppSettings();
    }
  }

  static AppThemePreference _themeFromValue(Object? value) => switch (value) {
    'light' => AppThemePreference.light,
    'dark' => AppThemePreference.dark,
    _ => AppThemePreference.system,
  };

  static AppLocalePreference _localeFromValue(Object? value) => switch (value) {
    'ru' => AppLocalePreference.ru,
    'en' => AppLocalePreference.en,
    _ => AppLocalePreference.system,
  };
}

final initialAppSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

final appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
    );

class AppSettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(initialAppSettingsProvider);

  Future<void> setTheme(AppThemePreference theme) async {
    state = AppSettings(theme: theme, locale: state.locale);
    await _save(settingsThemeModeKey, theme.name);
  }

  Future<void> setLocale(AppLocalePreference locale) async {
    state = AppSettings(theme: state.theme, locale: locale);
    await _save(settingsLocaleKey, locale.name);
  }

  Future<void> _save(String key, String value) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(key, value);
    } on Object catch (error, stackTrace) {
      developer.log(
        'Could not persist app setting "$key".',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
