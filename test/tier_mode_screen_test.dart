import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:draftly_app/l10n/app_localizations.dart';
import 'package:draftly_app/models/player.dart';
import 'package:draftly_app/models/tier_list_document.dart';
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
    SharedPreferences.setMockInitialValues({});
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
    await _seedLibrary(newFile);
    final service = _FakeTierModeFileService(oldFile, replacement: newFile);
    await tester.pumpWidget(_app(service, document: oldFile.document));
    await tester.pumpAndSettle();

    final button = find.byTooltip('Другой тир-лист');
    final appBar = tester.getRect(find.byType(AppBar));
    expect(tester.getRect(button).right, closeTo(appBar.right, 1));
    expect(find.text('Old player'), findsOneWidget);

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('New title'), findsOneWidget);
    await tester.tap(find.text('New title'));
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
    expect(find.byTooltip('Сохранить в мои тир-листы'), findsNothing);
    expect(service.pickCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'tier-list button fits a 320dp screen at 2x text scale in both themes',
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
            document: oldFile.document,
            theme: theme,
            textScaler: const TextScaler.linear(2),
          ),
        );
        await tester.pumpAndSettle();
        final button = find.byTooltip('Другой тир-лист');
        expect(tester.getRect(button).right, closeTo(320, 1));
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('cancelled library selection leaves the current list unchanged', (
    tester,
  ) async {
    final oldFile = _file('Old list', {
      '1': ['Old player'],
    });
    final service = _FakeTierModeFileService(oldFile, replacement: null);
    await tester.pumpWidget(_app(service, document: oldFile.document));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Другой тир-лист'));
    await tester.pumpAndSettle();
    expect(find.text('Тир-листы'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.text('Old player'), findsOneWidget);
    expect(service.pickCount, 0);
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
      await _seedLibrary(service.replacement!);
      await tester.pumpWidget(_app(service, document: oldFile.document));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('present_tier_player_player-0')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Другой тир-лист'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New list'));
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
    await _seedLibrary(service.replacement!);
    await tester.pumpWidget(_app(service, document: oldFile.document));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('present_tier_player_player-0')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Другой тир-лист'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Загрузить'));
    await tester.pumpAndSettle();

    expect(find.text('New player'), findsOneWidget);
    expect(find.text('Old player'), findsNothing);
    expect(find.text('Присутствуют: 1 из 1'), findsOneWidget);
    expect(find.byTooltip('Сохранить в мои тир-листы'), findsNothing);
  });

  testWidgets('replacement choices are saved lists, not system file picker', (
    tester,
  ) async {
    final oldFile = _file('Old list', {
      '1': ['Old player'],
    });
    final service = _FakeTierModeFileService(oldFile, replacement: null);
    await tester.pumpWidget(_app(service, document: oldFile.document));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Другой тир-лист'));
    await tester.pumpAndSettle();

    expect(find.text('Тир-листы'), findsOneWidget);
    expect(find.text('Импортировать .tiers'), findsOneWidget);
    expect(service.pickCount, 0);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Old player'), findsOneWidget);
  });

  test(
    'replaceFromFile derives weights from labels and resets presence',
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
      expect(container.read(tierPresenceProvider), {'player-0', 'player-1'});
    },
  );

  test('replaceFromDocument loads a library entry as a clean session', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final document = _file('Library list', {
      '3': ['Player from library'],
    }).document;

    container
        .read(tierModeSessionProvider.notifier)
        .replaceFromDocument(document);

    final session = container.read(tierModeSessionProvider);
    expect(session.title, 'Library list');
    expect(session.source, 'library');
    expect(session.canSaveToLibrary, isFalse);
    expect(session.tiers[3]!.single.name, 'Player from library');
    expect(session.isModified, isFalse);
  });

  testWidgets('saving the session writes edited players to the library', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final file = _file('Old list', {
      '1': ['Old player'],
    });
    await tester.pumpWidget(
      _app(
        _FakeTierModeFileService(file, replacement: null),
        document: file.document,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Сохранить в мои тир-листы'), findsNothing);

    await tester.tap(find.byTooltip('Изменить тир').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rename_tier_player_player-0')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('rename_player_field')),
      'Renamed player',
    );
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Сохранить в мои тир-листы'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(
      SharedPreferencesTierListRepository.storageKey,
    );
    expect(raw, contains('Renamed player'));
    expect(raw, contains('"id":"player-0"'));
    expect(find.byTooltip('Сохранить в мои тир-листы'), findsNothing);
  });

  testWidgets('tiers file can be opened from the app bar', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final oldFile = _file('Old list', {
      '1': ['Old player'],
    });
    final newFile = _file('File list', {
      '2': ['File player'],
    });
    final service = _FakeTierModeFileService(oldFile, replacement: newFile);
    await tester.pumpWidget(_app(service, document: oldFile.document));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Сохранить в мои тир-листы'), findsNothing);

    await tester.tap(find.byTooltip('Загрузить из файла (.tiers)'));
    await tester.pumpAndSettle();

    expect(find.text('File player'), findsOneWidget);
    expect(find.text('Old player'), findsNothing);
    expect(service.pickCount, 1);
    expect(find.byTooltip('Сохранить в мои тир-листы'), findsOneWidget);
  });

  test('buildDocument keeps item ids, renames and added players', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final file = _file('Library list', {
      '1': ['Original'],
    });
    final controller = container.read(tierModeSessionProvider.notifier);
    controller.replaceFromDocument(file.document);
    final session = container.read(tierModeSessionProvider);
    final original = session.tiers[1]!.single;
    controller.updateTiers({
      ...session.tiers,
      1: [
        original.copyWith(name: 'Renamed'),
        const Player(id: 'added-1', name: 'Added', tier: 1),
      ],
    });

    final document = controller.buildDocument();
    expect(document.tiers.first.itemIds, ['player-0', 'added-1']);
    expect(document.items['player-0']!.text, 'Renamed');
    expect(document.items['added-1']!.text, 'Added');
    expect(document.tiers.first.label, '1');
  });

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

Future<void> _seedLibrary(TierModeFile file) async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.setString(
    SharedPreferencesTierListRepository.storageKey,
    jsonEncode({
      'schemaVersion': SharedPreferencesTierListRepository.currentSchemaVersion,
      'tierLists': [file.document.toJson()],
    }),
  );
}

Widget _app(
  TierModeFileService service, {
  required TierListDocument document,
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
    home: TierModeScreen(initialDocument: document),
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
  _FakeTierModeFileService(this.initialFile, {required this.replacement});

  final TierModeFile initialFile;
  final TierModeFile? replacement;
  int pickCount = 0;

  @override
  Future<TierModeFile?> pickAndParse() async {
    pickCount++;
    return replacement;
  }

}
