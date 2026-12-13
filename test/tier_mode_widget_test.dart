import 'package:draftly_app/l10n/app_localizations.dart';
import 'package:draftly_app/models/tier_list_document.dart';
import 'package:draftly_app/screens/tier_mode_screen.dart';
import 'package:draftly_app/services/tier_list_import_service.dart';
import 'package:draftly_app/services/tier_list_operations.dart';
import 'package:draftly_app/services/tier_list_repository.dart';
import 'package:draftly_app/state/tier_lists_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('team mode selects a saved list before showing players', (
    tester,
  ) async {
    final document = _documentWithPlayers(
      title: 'League',
      playersByTier: {
        '1': ['Alice'],
      },
    );
    await SharedPreferencesTierListRepository().save(document);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('League'), findsOneWidget);
    expect(find.text('Присутствуют: 1 из 1'), findsNothing);
    await tester.tap(find.text('League'));
    await tester.pumpAndSettle();

    expect(find.text('Команды по тир-листу'), findsOneWidget);
    expect(find.text('Присутствуют: 1 из 1'), findsOneWidget);
    expect(find.text('Alice'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('excluded mixed tier is dimmed and not counted', (tester) async {
    final document = _documentWithPlayers(
      title: 'Mixed',
      playersByTier: {
        '1': ['Ranked'],
        'Чирлидерши': ['Cheerleader'],
      },
    );
    await SharedPreferencesTierListRepository().save(document);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mixed'));
    await tester.pumpAndSettle();

    expect(find.text('Присутствуют: 1 из 1'), findsOneWidget);
    expect(find.text('Cheerleader'), findsOneWidget);
    expect(find.text('Не участвует'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('session rename does not modify the saved list', (tester) async {
    final document = _documentWithPlayers(
      title: 'Snapshot',
      playersByTier: {
        '1': ['Alice'],
      },
    );
    final repository = SharedPreferencesTierListRepository();
    await repository.save(document);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Snapshot'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Переименовать игрока').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('rename_player_field')),
      'Alicia',
    );
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(find.text('Alicia'), findsOneWidget);
    expect(
      (await repository.get(document.id))!.items.values.single.text,
      'Alice',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('an imported list can be saved to the library', (tester) async {
    final imported = _documentWithPlayers(
      title: 'Imported',
      playersByTier: {
        '1': ['Alice'],
      },
    );
    final importer = _FakeImportService(imported);
    await tester.pumpWidget(_app(importService: importer));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Загрузить из файла (.tiers)'));
    await tester.pumpAndSettle();
    expect(importer.pickCount, 1);
    expect(find.text('Сохранить в мои тир-листы'), findsOneWidget);

    await tester.tap(find.text('Сохранить в мои тир-листы'));
    await tester.pumpAndSettle();
    final lists = await SharedPreferencesTierListRepository().list();
    expect(lists, hasLength(1));
    expect(lists.single.items.values.single.text, 'Alice');
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty tier-list selector links to the constructor', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Нет тир-листов. Создайте список в разделе «Тир-лист» или загрузите файл.',
      ),
      findsOneWidget,
    );
    expect(find.text('Загрузить из файла (.tiers)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('team settings fit a narrow screen at 2x text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1280);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final document = _documentWithPlayers(
      title: 'Narrow',
      playersByTier: {
        '1': ['Alice', 'Bob'],
        '2': ['Casey', 'Drew'],
        '3': ['Elliot', 'Frank'],
      },
    );
    await SharedPreferencesTierListRepository().save(document);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 1280),
          textScaler: TextScaler.linear(2),
        ),
        child: _app(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Narrow'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

TierListDocument _documentWithPlayers({
  required String title,
  required Map<String, List<String>> playersByTier,
}) {
  final operations = TierListOperations();
  var document = operations.create(
    title: title,
    template: TierListTemplate.empty,
  );
  for (final entry in playersByTier.entries) {
    final tier = operations.addTier(
      document,
      label: entry.key,
      colorHex: '#F2545B',
    );
    document = tier;
    for (final name in entry.value) {
      document = operations.addItems(document, name);
      final itemId = document.pool.last;
      document = operations.moveItem(
        document,
        itemId,
        targetTierId: document.tiers.last.id,
      );
    }
  }
  return document;
}

Widget _app({TierListImportService? importService}) => ProviderScope(
  overrides: importService == null
      ? const []
      : [tierListImportServiceProvider.overrideWithValue(importService)],
  child: const MaterialApp(
    locale: Locale('ru'),
    localizationsDelegates: [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: TierModeScreen(),
  ),
);

class _FakeImportService implements TierListImportService {
  _FakeImportService(this.document);

  final TierListDocument document;
  var pickCount = 0;

  @override
  Future<TierListDocument?> pickAndParse() async {
    pickCount++;
    return document;
  }
}
