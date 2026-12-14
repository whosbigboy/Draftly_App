import 'dart:io';

import 'package:draftly_app/l10n/app_localizations.dart';
import 'package:draftly_app/models/tier_list_document.dart';
import 'package:draftly_app/screens/tier_mode_screen.dart';
import 'package:draftly_app/services/tiers_file_parser.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('attendance count updates when checking players', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() => tester.pumpWidget(_app(_sampleDocument())));
    await _pumpFrames(tester);

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Присутствуют: 25 из 25'), findsOneWidget);
    expect(find.byIcon(Icons.upload_file), findsNothing);
    await tester.tap(find.byType(CheckboxListTile).first);
    await _pumpFrames(tester);
    expect(find.text('Присутствуют: 24 из 25'), findsOneWidget);
  });

  testWidgets('player rename keeps attendance and can be undone', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() => tester.pumpWidget(_app(_sampleDocument())));
    await _pumpFrames(tester);

    final initialCount = find.text('Присутствуют: 25 из 25');
    expect(initialCount, findsOneWidget);
    await tester.tap(find.byTooltip('Изменить тир').first);
    await _pumpFrames(tester);
    await tester.tap(
      find.byKey(const ValueKey('rename_tier_player_i0')),
    );
    await _pumpFrames(tester);

    final controller = tester
        .widget<TextField>(find.byKey(const ValueKey('rename_player_field')))
        .controller!;
    final oldName = controller.text;
    await tester.enterText(
      find.byKey(const ValueKey('rename_player_field')),
      'Renamed Player',
    );
    await tester.tap(find.text('Сохранить'));
    await _pumpFrames(tester);

    expect(find.text('Renamed Player'), findsOneWidget);
    expect(find.text('Присутствуют: 25 из 25'), findsOneWidget);
    await tester.tap(find.text('Отменить'));
    await _pumpFrames(tester);
    expect(find.text(oldName), findsOneWidget);
  });

  testWidgets('attendance count is zero for an empty tier list', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final document = TierListDocument(
      id: 'empty-list',
      title: 'Empty list',
      createdAt: DateTime.utc(2026, 12, 10),
      updatedAt: DateTime.utc(2026, 12, 10),
      tiers: const [],
      items: const {},
    );
    await tester.pumpWidget(_app(document));
    await _pumpFrames(tester);
    expect(find.text('Присутствуют: 0 из 0'), findsOneWidget);
  });

  testWidgets('tier editor fits narrow screen at 2x text scale', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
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
        child: ProviderScope(
          child: MaterialApp(
            locale: const Locale('ru'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: TierModeScreen(initialDocument: _sampleDocument()),
          ),
        ),
      ),
    );
    await _pumpFrames(tester);

    expect(tester.takeException(), isNull);
  });
}

Widget _app(TierListDocument document) {
  return ProviderScope(
    child: MaterialApp(
      locale: const Locale('ru'),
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
}

TierListDocument _sampleDocument() {
  final bytes = File('test/fixtures/sample.tiers').readAsBytesSync();
  return const TiersFileParser().parse(bytes);
}

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  for (var index = 0; index < 12; index++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
