import 'package:flutter/material.dart';

typedef TextFitMeasure =
    TextFitMetrics Function({
      required String text,
      required TextStyle style,
      required TextScaler textScaler,
      required TextDirection textDirection,
      required double maxWidth,
      required int maxLines,
    });

class TextFitMetrics {
  const TextFitMetrics({
    required this.width,
    required this.height,
    required this.didExceedMaxLines,
  });

  final double width;
  final double height;
  final bool didExceedMaxLines;
}

class AutoFitTextResult {
  const AutoFitTextResult({
    required this.fontSize,
    required this.requiresEllipsis,
  });

  final double fontSize;
  final bool requiresEllipsis;
}

TextFitMetrics _measureText({
  required String text,
  required TextStyle style,
  required TextScaler textScaler,
  required TextDirection textDirection,
  required double maxWidth,
  required int maxLines,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: textDirection,
    textScaler: textScaler,
    maxLines: maxLines,
  )..layout(maxWidth: maxWidth);
  final metrics = TextFitMetrics(
    width: painter.width,
    height: painter.height,
    didExceedMaxLines: painter.didExceedMaxLines,
  );
  painter.dispose();
  return metrics;
}

AutoFitTextResult fitTextToBox({
  required String text,
  required double availableWidth,
  required double availableHeight,
  required TextStyle style,
  required double baseFontSize,
  required double minimumFontSize,
  required int maxLines,
  required TextScaler textScaler,
  required TextDirection textDirection,
  TextFitMeasure measureText = _measureText,
}) {
  final words = text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
  final stepCount = ((baseFontSize - minimumFontSize) / 0.5).floor();
  final sizes = <double>[
    for (var step = 0; step <= stepCount; step++) baseFontSize - step * 0.5,
  ];
  if (sizes.last > minimumFontSize) sizes.add(minimumFontSize);

  for (final fontSize in sizes) {
    final sizedStyle = style.copyWith(fontSize: fontSize);
    final wordsFit = words.every((word) {
      final metrics = measureText(
        text: word,
        style: sizedStyle,
        textScaler: textScaler,
        textDirection: textDirection,
        maxWidth: double.infinity,
        maxLines: 1,
      );
      return metrics.width <= availableWidth;
    });
    if (!wordsFit) continue;

    final blockMetrics = measureText(
      text: text,
      style: sizedStyle,
      textScaler: textScaler,
      textDirection: textDirection,
      maxWidth: availableWidth,
      maxLines: maxLines,
    );
    if (!blockMetrics.didExceedMaxLines &&
        blockMetrics.height <= availableHeight) {
      return AutoFitTextResult(fontSize: fontSize, requiresEllipsis: false);
    }
  }

  return AutoFitTextResult(fontSize: minimumFontSize, requiresEllipsis: true);
}

class AutoFitTextCache {
  AutoFitTextCache({this.measureText = _measureText, this.capacity = 500})
    : assert(capacity > 0);

  static final shared = AutoFitTextCache();

  final TextFitMeasure measureText;
  final int capacity;
  final _entries = <_FitCacheKey, AutoFitTextResult>{};

  int get length => _entries.length;

  void clear() => _entries.clear();

  AutoFitTextResult fit({
    required String text,
    required double availableWidth,
    required double availableHeight,
    required TextStyle style,
    required double baseFontSize,
    required double minimumFontSize,
    required int maxLines,
    required TextScaler textScaler,
    required TextDirection textDirection,
  }) {
    final key = _FitCacheKey(
      text: text,
      availableWidth: availableWidth,
      availableHeight: availableHeight,
      style: style,
      baseFontSize: baseFontSize,
      minimumFontSize: minimumFontSize,
      maxLines: maxLines,
      textScaleSignature: _textScaleSignature(
        textScaler,
        baseFontSize,
        minimumFontSize,
      ),
      textDirection: textDirection,
    );
    final cached = _entries.remove(key);
    if (cached != null) {
      _entries[key] = cached;
      return cached;
    }

    final result = fitTextToBox(
      text: text,
      availableWidth: availableWidth,
      availableHeight: availableHeight,
      style: style,
      baseFontSize: baseFontSize,
      minimumFontSize: minimumFontSize,
      maxLines: maxLines,
      textScaler: textScaler,
      textDirection: textDirection,
      measureText: measureText,
    );
    _entries[key] = result;
    if (_entries.length > capacity) _entries.remove(_entries.keys.first);
    return result;
  }

  String _textScaleSignature(
    TextScaler textScaler,
    double baseFontSize,
    double minimumFontSize,
  ) {
    final count = ((baseFontSize - minimumFontSize) / 0.5).ceil();
    return List.generate(
      count + 1,
      (index) => textScaler
          .scale(
            (baseFontSize - index * 0.5).clamp(minimumFontSize, baseFontSize),
          )
          .toStringAsPrecision(8),
    ).join(',');
  }
}

class _FitCacheKey {
  const _FitCacheKey({
    required this.text,
    required this.availableWidth,
    required this.availableHeight,
    required this.style,
    required this.baseFontSize,
    required this.minimumFontSize,
    required this.maxLines,
    required this.textScaleSignature,
    required this.textDirection,
  });

  final String text;
  final double availableWidth;
  final double availableHeight;
  final TextStyle style;
  final double baseFontSize;
  final double minimumFontSize;
  final int maxLines;
  final String textScaleSignature;
  final TextDirection textDirection;

  @override
  bool operator ==(Object other) =>
      other is _FitCacheKey &&
      text == other.text &&
      availableWidth == other.availableWidth &&
      availableHeight == other.availableHeight &&
      style == other.style &&
      baseFontSize == other.baseFontSize &&
      minimumFontSize == other.minimumFontSize &&
      maxLines == other.maxLines &&
      textScaleSignature == other.textScaleSignature &&
      textDirection == other.textDirection;

  @override
  int get hashCode => Object.hash(
    text,
    availableWidth,
    availableHeight,
    style,
    baseFontSize,
    minimumFontSize,
    maxLines,
    textScaleSignature,
    textDirection,
  );
}

class AutoFitText extends StatelessWidget {
  const AutoFitText({
    super.key,
    required this.text,
    required this.style,
    required this.baseFontSize,
    required this.minimumFontSize,
    required this.maxLines,
    this.textKey,
    this.textAlign = TextAlign.center,
    this.overflow = TextOverflow.ellipsis,
    this.cache,
  });

  final String text;
  final TextStyle style;
  final double baseFontSize;
  final double minimumFontSize;
  final int maxLines;
  final Key? textKey;
  final TextAlign textAlign;
  final TextOverflow overflow;
  final AutoFitTextCache? cache;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final textScaler = MediaQuery.textScalerOf(context);
      final textDirection = Directionality.of(context);
      final effectiveStyle = DefaultTextStyle.of(context).style.merge(style);
      final result = (cache ?? AutoFitTextCache.shared).fit(
        text: text,
        availableWidth: constraints.maxWidth,
        availableHeight: constraints.maxHeight,
        style: effectiveStyle,
        baseFontSize: baseFontSize,
        minimumFontSize: minimumFontSize,
        maxLines: maxLines,
        textScaler: textScaler,
        textDirection: textDirection,
      );
      return Center(
        child: Text(
          text,
          key: textKey,
          style: effectiveStyle.copyWith(fontSize: result.fontSize),
          textAlign: textAlign,
          softWrap: !result.requiresEllipsis,
          maxLines: maxLines,
          overflow: result.requiresEllipsis ? TextOverflow.ellipsis : overflow,
        ),
      );
    },
  );
}
