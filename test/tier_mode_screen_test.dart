import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:draftly_app/l10n/app_localizations.dart';
import 'package:draftly_app/screens/tier_mode_screen.dart';
import 'package:draftly_app/services/tier_list_repository.dart';
import 'package:draftly_app/services/tier_mode_file_service.dart';
import 'package:draftly_app/state/tier_mode_session_provider.dart';
import 'package:draftly_app/state/tier_presence_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'last_tiers_file_path': 'old.tiers',
    });
  });

  testWidgets('replacement button is right-aligned and replaces the session', (
    tester,
  ) async {
    final oldFile = _file('Old list', {
      '1': ['Old player', 'Second player'],
    });

    final newFile = _file('New title', {
      '2': ['New player', 'Another player'],
    });
    final service = _FakeTierModeFileService(oldFile, replacement: newFile);
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();

    final button = find.byTooltip('Другой файл .tiers');
    final appBar = tester.getRect(find.byType(AppBar));
    expect(tester.getRect(button).right, closeTo(appBar.right, 1));
    expect(find.text('Old player'), findsOneWidget);

    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(find.text('New player'), findsOneWidget);
    expect(find.text('Old player'), findsNothing);
    expect(find.text('New title'), findsOneWidget);
    expect(find.text('Присутствуют: 2 из 2'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -1800));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('tier_mode_team_count')))
          .controller!
          .text,
      '2',
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField &&
            widget.key == const ValueKey('tier_mode_team_count'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Сохранить в мои тир-листы'), findsOneWidget);
    expect(
      (await SharedPreferences.getInstance()).getString(
        SharedPreferencesTierListRepository.storageKey,
      ),
      isNull,
    );
    expect(service.pickCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'file button fits a 320dp screen at 2x text scale in both themes',
    (tester) async {
      tester.view.physicalSize = const Size(640, 1280);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final oldFile = _file('Old list', {
        '1': ['Old player'],
      });
      for (final theme in [ThemeData.light(), ThemeData.dark()]) {
        await tester.pumpWidget(
          _app(
            _FakeTierModeFileService(oldFile, replacement: null),
            theme: theme,
            textScaler: const TextScaler.linear(2),
          ),
        );
        await tester.pumpAndSettle();
        final button = find.byTooltip('Другой файл .tiers');
        expect(tester.getRect(button).right, closeTo(320, 1));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('cancelled selection leaves the current file unchanged', (
    tester,
  ) async {
    final oldFile = _file('Old list', {
      '1': ['Old player'],
    });
    final service = _FakeTierModeFileService(oldFile, replacement: null);
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();
    expect(find.text('Загрузить'), findsNothing);

    await tester.tap(find.byTooltip('Другой файл .tiers'));
    await tester.pumpAndSettle();

    expect(find.text('Old player'), findsOneWidget);
    expect(find.text('Новый игрок'), findsNothing);
    expect(find.text('Загрузить'), findsNothing);
  });

  testWidgets(
    'modified session asks before replacement and cancel preserves it',
    (tester) async {
      final oldFile = _file('Old list', {
        '1': ['Old player'],
      });
      final service = _FakeTierModeFileService(
        oldFile,
        replacement: _file('New list', {
          '1': ['New player'],
        }),
      );
      await tester.pumpWidget(_app(service));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('present_tier_player_tier-player-0')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Другой файл .tiers'));
      await tester.pumpAndSettle();
      expect(
        find.text('Текущие изменения будут потеряны. Загрузить другой файл?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();
      expect(find.text('Old player'), findsOneWidget);
      expect(find.text('Присутствуют: 0 из 1'), findsOneWidget);
    },
  );

  testWidgets('modified session replaces only after Load is confirmed', (
    tester,
  ) async {
    final oldFile = _file('Old list', {
      '1': ['Old player'],
    });
    final service = _FakeTierModeFileService(
      oldFile,
      replacement: _file('New list', {
        '3': ['New player'],
      }),
    );
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('present_tier_player_tier-player-0')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Другой файл .tiers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Загрузить'));
    await tester.pumpAndSettle();

    expect(find.text('New player'), findsOneWidget);
    expect(find.text('Old player'), findsNothing);
    expect(find.text('Присутствуют: 1 из 1'), findsOneWidget);
    expect(find.byTooltip('Сохранить в мои тир-листы'), findsOneWidget);
  });

  testWidgets('import errors are shown without replacing current players', (
    tester,
  ) async {
    final oldFile = _file('Old list', {
      '1': ['Old player'],
    });
    final service = _FakeTierModeFileService(
      oldFile,
      replacement: null,
      pickError: const FormatException('bad extension'),
    );
    await tester.pumpWidget(_app(service));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Другой файл .tiers'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Не удалось прочитать файл .tiers'),
      findsOneWidget,
    );
    expect(find.text('Old player'), findsOneWidget);
  });

  test(
    'replaceFromFile derives mixed-tier participation and resets presence',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final file = _file('Mixed list', {
        '3': ['Numeric'],
        'Silver': ['Named'],
      });

      container.read(tierModeSessionProvider.notifier).replaceFromFile(file);

      final session = container.read(tierModeSessionProvider);
      expect(session.weights[3], 3);
      expect(session.weights[2], 2);
      expect(session.participatingTiers, {3});
      expect(container.read(tierPresenceProvider), {
        'tier-player-0',
        'tier-player-1',
      });
    },
  );

  test('file service rejects invalid extensions and damaged archives', () {
    const service = PlatformTierModeFileService();
    expect(
      () => service.parseBytes([1, 2, 3], 'not-a-tiers-file.txt'),
      throwsFormatException,
    );
    expect(
      () => service.parseBytes([1, 2, 3], 'broken.tiers'),
      throwsFormatException,
    );
  });
}

Widget _app(
  TierModeFileService service, {
  ThemeData? theme,
  TextScaler textScaler = TextScaler.noScaling,
}) => ProviderScope(
  overrides: [tierModeFileServiceProvider.overrideWithValue(service)],
  child: MaterialApp(
    locale: const Locale('ru'),
    theme: theme,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: textScaler),
      child: child!,
    ),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: const TierModeScreen(),
  ),
);

TierModeFile _file(String title, Map<String, List<String>> tiers) {
  final itemEntries = <String, Object?>{};
  final tierEntries = <Map<String, Object?>>[];
  var nextId = 0;
  for (final entry in tiers.entries) {
    final ids = <String>[];
    for (final name in entry.value) {
      final id = 'player-${nextId++}';
      ids.add(id);
      itemEntries[id] = {'src': 'text', 'name': name};
    }
    tierEntries.add({'label': entry.key, 'items': ids});
  }
  final archive = Archive()
    ..addFile(
      ArchiveFile.string(
        'manifest.json',
        jsonEncode({
          'title': title,
          'tiers': tierEntries,
          'items': itemEntries,
        }),
      ),
    );
  return const PlatformTierModeFileService().parseBytes(
    ZipEncoder().encode(archive),
    '$title.tiers',
  );
}

class _FakeTierModeFileService implements TierModeFileService {
  _FakeTierModeFileService(
    this.initialFile, {
    required this.replacement,
    this.pickError,
  });

  final TierModeFile initialFile;
  final TierModeFile? replacement;
  final Object? pickError;
  int pickCount = 0;

  @override
  Future<TierModeFile?> pickAndParse() async {
    pickCount++;
    if (pickError != null) throw pickError!;
    return replacement;
  }

  @override
  Future<TierModeFile> parsePath(String path) async => initialFile;
}
