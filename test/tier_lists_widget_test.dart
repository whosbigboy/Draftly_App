import 'dart:convert';
import 'dart:io';

import 'package:draftly_app/l10n/app_localizations.dart';
import 'package:draftly_app/models/tier_list_document.dart';
import 'package:draftly_app/screens/tier_list_editor_screen.dart';
import 'package:draftly_app/screens/tier_lists_screen.dart';
import 'package:draftly_app/services/tier_list_export_service.dart';
import 'package:draftly_app/services/tier_list_import_service.dart';
import 'package:draftly_app/services/tier_list_operations.dart';
import 'package:draftly_app/services/tier_list_repository.dart';
import 'package:draftly_app/services/tiers_file_parser.dart';
import 'package:draftly_app/state/tier_lists_provider.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('empty library creates the five-tier template and autosaves', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const TierListsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Пока нет тир-листов'), findsOneWidget);
    await tester.tap(find.text('Создать тир-лист'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('new_tier_list_title')),
      'Моя лига',
    );
    await tester.tap(find.text('Создать').last);
    await tester.pumpAndSettle();

    expect(find.text('Моя лига'), findsOneWidget);
    expect(find.text('Расставлено 0 из 0'), findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Добавить в список'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('tier_list_new_items')),
      'Алиса\nБоб 🏆',
    );
    await tester.tap(find.text('Добавить в список').last);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(find.text('Расставлено 0 из 2'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    final decoded =
        jsonDecode(
              preferences.getString(
                SharedPreferencesTierListRepository.storageKey,
              )!,
            )
            as Map<String, dynamic>;
    final lists = decoded['tierLists'] as List<dynamic>;
    final saved = TierListDocument.fromJson(
      Map<String, Object?>.from(lists.single as Map),
    );
    expect(saved.title, 'Моя лига');
    expect(saved.items.values.map((item) => item.text), ['Алиса', 'Боб 🏆']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('library imports a parsed file into saved lists', (tester) async {
    final imported = TierListOperations().create(
      title: 'Imported',
      template: TierListTemplate.fiveTiers,
    );
    final importer = _FakeTierListImportService(imported);
    await tester.pumpWidget(
      _app(const TierListsScreen(), importService: importer),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Импортировать .tiers'));
    await tester.pumpAndSettle();

    expect(importer.pickCount, 1);
    expect(find.text('Imported'), findsOneWidget);
    expect(find.text('Расставлено 0 из 0'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Imported'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editor fits a 320dp screen at 2x text scale', (tester) async {
    tester.view.physicalSize = const Size(640, 1280);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final document = TierListOperations().create(
      title: 'Очень длинное название списка тир-листа',
      template: TierListTemplate.fiveTiers,
    );
    await tester.pumpWidget(
      _app(
        TierListEditorScreen(document: document),
        textScaler: const TextScaler.linear(2),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('editor adds a named tier with a custom color', (tester) async {
    final document = TierListOperations().create(
      title: 'Custom tier',
      template: TierListTemplate.empty,
    );
    await tester.pumpWidget(_app(TierListEditorScreen(document: document)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Добавить тир'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.first, 'Чирлидерши');
    await tester.enterText(fields.last, '#123456');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(find.text('Чирлидерши'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits an item word in half-sp increments', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final operations = TierListOperations();
    final empty = operations.create(
      title: 'Word fit',
      template: TierListTemplate.empty,
    );
    final withTier = operations.addTier(empty, label: '1');
    final withItem = operations.addItems(withTier, 'WWWW', ids: ['word']);
    final document = operations.moveItem(
      withItem,
      'word',
      targetTierId: withItem.tiers.single.id,
    );
    await tester.pumpWidget(_app(TierListEditorScreen(document: document)));
    await tester.pumpAndSettle();

    final text = tester.widget<Text>(
      find.byKey(const ValueKey('tier_item_text_word')),
    );
    expect(text.style!.fontSize, lessThan(16));
    expect((text.style!.fontSize! * 2) % 1, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sample board items never split a word across lines', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final document = const TiersFileParser().parse(
      File('test/fixtures/sample.tiers').readAsBytesSync(),
    );
    final itemIds = document.tiers.expand((tier) => tier.itemIds).toList();
    expect(itemIds, hasLength(25));

    await tester.pumpWidget(_app(TierListEditorScreen(document: document)));
    await tester.pumpAndSettle();

    for (final id in itemIds) {
      final finder = find.byKey(ValueKey('tier_item_text_$id'));
      final textWidget = tester.widget<Text>(finder);
      final paragraph = tester.renderObject<RenderParagraph>(finder);
      final text = paragraph.text.toPlainText();
      final words = text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
      final textScaler = MediaQuery.textScalerOf(tester.element(finder));
      final textPainter = TextPainter(
        text: paragraph.text,
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 4,
      )..layout(maxWidth: tester.getSize(finder).width);
      expect(
        textPainter.computeLineMetrics().length,
        lessThanOrEqualTo(words.length),
        reason: text,
      );
      final style = textWidget.style!;
      for (final word in words) {
        final wordPainter = TextPainter(
          text: TextSpan(text: word, style: style),
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
          maxLines: 1,
        )..layout();
        expect(
          wordPainter.width,
          lessThanOrEqualTo(tester.getSize(finder).width),
          reason: text,
        );
        wordPainter.dispose();
      }
      textPainter.dispose();
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('drag moves pool items into tiers and back with undo', (
    tester,
  ) async {
    final operations = TierListOperations();
    final empty = operations.create(
      title: 'Drag test',
      template: TierListTemplate.empty,
    );
    final oneTier = operations.addTier(empty, label: '1');
    final document = operations.addItems(oneTier, 'Alice', ids: ['alice']);
    await tester.pumpWidget(_app(TierListEditorScreen(document: document)));
    await tester.pumpAndSettle();

    final poolItem = find.byKey(const ValueKey('pool_item_alice'));
    final tierTarget = find.byKey(
      ValueKey('tier_row_${document.tiers.first.id}'),
    );
    final targetRect = tester.getRect(tierTarget);
    final gesture = await tester.startGesture(tester.getCenter(poolItem));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await gesture.moveTo(Offset(targetRect.right - 20, targetRect.center.dy));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('Расставлено 1 из 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('tier_item_alice')), findsOneWidget);

    final tierItem = find.byKey(const ValueKey('tier_item_alice'));
    final poolHeader = find.byKey(const ValueKey('tier_list_pool_header'));
    final back = await tester.startGesture(tester.getCenter(tierItem));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await back.moveTo(tester.getCenter(poolHeader));
    await tester.pump();
    await back.up();
    await tester.pumpAndSettle();
    expect(find.text('Расставлено 0 из 1'), findsOneWidget);

    await tester.tap(find.byTooltip('Отменить'));
    await tester.pumpAndSettle();
    expect(find.text('Расставлено 1 из 1'), findsOneWidget);
    await tester.tap(find.byTooltip('Повторить действие'));
    await tester.pumpAndSettle();
    expect(find.text('Расставлено 0 из 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editor delegates share and file export to the export service', (
    tester,
  ) async {
    final document = TierListOperations().create(
      title: 'Export test',
      template: TierListTemplate.empty,
    );
    final fake = _FakeTierListExportService();
    await tester.pumpWidget(
      _app(TierListEditorScreen(document: document), exportService: fake),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Экспортировать'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Поделиться…'));
    await tester.pumpAndSettle();
    expect(fake.shared.single.id, document.id);

    await tester.tap(find.byTooltip('Экспортировать'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить в файл…'));
    await tester.pumpAndSettle();
    expect(fake.saved.single.id, document.id);
    expect(tester.takeException(), isNull);
  });
}

Widget _app(
  Widget home, {
  TextScaler textScaler = TextScaler.noScaling,
  TierListExportService? exportService,
  TierListImportService? importService,
}) => ProviderScope(
  overrides: exportService == null
      ? [
          if (importService != null)
            tierListImportServiceProvider.overrideWithValue(importService),
        ]
      : [
          tierListExportServiceProvider.overrideWithValue(exportService),
          if (importService != null)
            tierListImportServiceProvider.overrideWithValue(importService),
        ],
  child: MaterialApp(
    locale: const Locale('ru'),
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
    home: home,
  ),
);

class _FakeTierListExportService implements TierListExportService {
  final shared = <TierListDocument>[];
  final saved = <TierListDocument>[];

  @override
  Future<void> share(TierListDocument document) async {
    shared.add(document);
  }

  @override
  Future<void> saveToFile(TierListDocument document) async {
    saved.add(document);
  }
}

class _FakeTierListImportService implements TierListImportService {
  _FakeTierListImportService(this.document);

  final TierListDocument document;
  var pickCount = 0;

  @override
  Future<TierListDocument?> pickAndParse() async {
    pickCount++;
    return document;
  }
}
