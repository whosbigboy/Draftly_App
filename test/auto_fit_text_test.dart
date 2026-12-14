import 'package:draftly_app/widgets/auto_fit_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _style = TextStyle(fontWeight: FontWeight.w600);

void main() {
  const scaler = TextScaler.noScaling;

  test('fits long words in a 56dp cell with half-point precision', () {
    for (final word in [
      'Кирилл',
      'Тарасов',
      'Егорчик',
      'Андрюха',
      'Мендеш',
      'Чирлидерши',
    ]) {
      final result = _fit(word);
      expect(result.fontSize, inInclusiveRange(6, 16), reason: word);
      expect((result.fontSize * 2) % 1, 0, reason: word);
      final wordWidth = _wordWidth(word, result.fontSize);
      if (result.requiresEllipsis) {
        expect(result.fontSize, 6, reason: word);
        expect(wordWidth, greaterThan(48), reason: word);
      } else {
        expect(wordWidth, lessThanOrEqualTo(48), reason: word);
      }
      if (!result.requiresEllipsis && result.fontSize < 16) {
        expect(
          _wordWidth(word, result.fontSize + 0.5),
          greaterThan(48),
          reason: word,
        );
      }
    }

    expect(_fit('Леха', availableWidth: 64).fontSize, 16);
  });

  test('wraps only at word boundaries and respects four lines and height', () {
    for (final text in ['Денис(тип в фиолетовой футболке)', 'Андрюха 14ка']) {
      final width = text.startsWith('Денис') ? 80.0 : 48.0;
      final result = _fit(text, availableWidth: width);
      expect(result.requiresEllipsis, isFalse, reason: text);
      final painter = _paragraph(text, result.fontSize, maxWidth: width);
      expect(painter.computeLineMetrics().length, lessThanOrEqualTo(4));
      expect(painter.height, lessThanOrEqualTo(52));
      _expectLineBoundariesAtWords(painter, text);
      painter.dispose();
    }
  });

  test('ellipsizes unbreakable text at the minimum font size', () {
    final text = 'А' * 30;
    final result = _fit(text);
    expect(result.fontSize, 6);
    expect(result.requiresEllipsis, isTrue);
  });

  test('empty, whitespace, emoji, and punctuation are safe', () {
    expect(_fit('').fontSize, 16);
    expect(_fit('   \n\t').fontSize, 16);
    expect(_fit('🏆').fontSize, 16);
    expect(_fit('Денис(тип', availableWidth: 80).requiresEllipsis, isFalse);
    expect(_fit('футболке)', availableWidth: 80).requiresEllipsis, isFalse);
  });

  test('cache reuses measurements and stays within its LRU capacity', () {
    var measurementCount = 0;
    final cache = AutoFitTextCache(
      capacity: 500,
      measureText:
          ({
            required text,
            required style,
            required textScaler,
            required textDirection,
            required maxWidth,
            required maxLines,
          }) {
            measurementCount++;
            return const TextFitMetrics(
              width: 1,
              height: 1,
              didExceedMaxLines: false,
            );
          },
    );

    AutoFitTextResult cachedFit(String text) => cache.fit(
      text: text,
      availableWidth: 48,
      availableHeight: 52,
      style: _style,
      baseFontSize: 16,
      minimumFontSize: 6,
      maxLines: 4,
      textScaler: scaler,
      textDirection: TextDirection.ltr,
    );

    cachedFit('reuse');
    final firstMeasurementCount = measurementCount;
    cachedFit('reuse');
    expect(measurementCount, firstMeasurementCount);

    for (var index = 0; index < 501; index++) {
      cachedFit('entry $index');
    }
    expect(cache.length, 500);
  });

  testWidgets('AutoFitText keeps a 56dp Tарасов cell on one line', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 56,
              height: 56,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: AutoFitText(
                  text: 'Тарасов',
                  style: _style,
                  baseFontSize: 16,
                  minimumFontSize: 6,
                  maxLines: 4,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final paragraph = tester.renderObject<RenderParagraph>(find.byType(Text));
    final paragraphText = paragraph.text.toPlainText();
    final lineTops = paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: paragraphText.length),
        )
        .map((box) => box.top)
        .toSet();
    expect(lineTops, hasLength(1));
    final textBox = paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: paragraphText.length),
        )
        .single;
    expect(textBox.bottom - textBox.top, lessThan(30));
    final cellRect = tester.getRect(find.byType(AutoFitText));
    final textCenter = paragraph.localToGlobal(
      Offset(paragraph.size.width / 2, (textBox.top + textBox.bottom) / 2),
    );
    expect(textCenter.dy, closeTo(cellRect.center.dy, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AutoFitText has no overflow at 2x scale in both themes', (
    tester,
  ) async {
    for (final theme in [ThemeData.light(), ThemeData.dark()]) {
      tester.view.physicalSize = const Size(640, 1280);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          builder: (context, child) => MediaQuery(
            data: MediaQueryData.fromView(
              tester.view,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: const Scaffold(
            body: Center(
              child: SizedBox(
                width: 56,
                height: 56,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: AutoFitText(
                    text: 'Чирлидерши',
                    style: _style,
                    baseFontSize: 16,
                    minimumFontSize: 6,
                    maxLines: 4,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });
}

AutoFitTextResult _fit(String text, {double availableWidth = 48}) =>
    fitTextToBox(
      text: text,
      availableWidth: availableWidth,
      availableHeight: 52,
      style: _style,
      baseFontSize: 16,
      minimumFontSize: 6,
      maxLines: 4,
      textScaler: TextScaler.noScaling,
      textDirection: TextDirection.ltr,
    );

double _wordWidth(String text, double fontSize) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: _style.copyWith(fontSize: fontSize),
    ),
    textDirection: TextDirection.ltr,
    textScaler: TextScaler.noScaling,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

TextPainter _paragraph(String text, double fontSize, {double maxWidth = 48}) =>
    TextPainter(
      text: TextSpan(
        text: text,
        style: _style.copyWith(fontSize: fontSize),
      ),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
      maxLines: 4,
    )..layout(maxWidth: maxWidth);

void _expectLineBoundariesAtWords(TextPainter painter, String text) {
  var offset = 0;
  while (offset < text.length) {
    final line = painter.getLineBoundary(TextPosition(offset: offset));
    expect(line.end, greaterThan(offset));
    expect(
      line.end == text.length ||
          RegExp(r'\s').hasMatch(text[line.end]) ||
          RegExp(r'\s').hasMatch(text[line.end - 1]),
      isTrue,
      reason: 'Line ended inside a word at offset ${line.end}: "$text"',
    );
    offset = line.end;
    while (offset < text.length && RegExp(r'\s').hasMatch(text[offset])) {
      offset++;
    }
  }
}
