// Renders the README images into ../art with the actual package code.
// Run from the example directory, needs ImageMagick:
//
//   flutter test tool/generate_art.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:enhanced_gradients/enhanced_gradients.dart';
import 'package:example/comparisons.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _lerps = {'Color.lerp': Color.lerp, 'HCT': lerpHct};

void main() {
  setUpAll(() async {
    final fonts =
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium']) {
      final bytes = File('$fonts/Roboto-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });

  testWidgets('button frames', (tester) async {
    await _render(tester, const _ButtonFrames(), '../art/button-frames.png');
  });

  testWidgets('gradients', (tester) async {
    await _render(
      tester,
      Column(
        spacing: 16,
        children: [
          const _StripsGrid(pairs: goodPairs),
          RoundGradients(pair: goodPairs[1]),
        ],
      ),
      '../art/gradients.png',
    );
  });

  testWidgets('when not to use', (tester) async {
    await _render(
      tester,
      const _StripsGrid(pairs: badPairs),
      '../art/when-not-to-use.png',
    );
  });

  testWidgets('button transition', (tester) async {
    final frames = Directory.systemTemp.createTempSync('enhanced_gradients');
    addTearDown(() => frames.deleteSync(recursive: true));

    // Hold, go to the end color, hold, come back.
    final timeline = [
      ...List<double>.filled(10, 0),
      for (var i = 1; i < 24; i++) i / 24,
      ...List<double>.filled(10, 1),
      for (var i = 23; i > 0; i--) i / 24,
    ];
    for (final (index, t) in timeline.indexed) {
      final path = '${frames.path}/${'$index'.padLeft(3, '0')}.png';
      await _render(tester, _ButtonsAt(t: t), path, width: 420);
    }

    final result = Process.runSync('magick', [
      ...['-delay', '5', '-loop', '0', '${frames.path}/*.png'],
      ...['+dither', '-layers', 'optimize', '../art/button-transition.gif'],
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  });
}

Future<void> _render(
  WidgetTester tester,
  Widget child,
  String path, {
  double width = 720,
}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Roboto'),
      home: SingleChildScrollView(
        child: Align(
          alignment: Alignment.topLeft,
          child: RepaintBoundary(
            key: key,
            child: Material(
              color: Colors.white,
              child: Container(
                width: width,
                padding: const EdgeInsets.all(16),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

class const _Pill({required final Color color, required final String label})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      alignment: Alignment.center,
      decoration: ShapeDecoration(shape: const StadiumBorder(), color: color),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Every button example at a single moment of its transition.
class const _ButtonsAt({required final double t}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 16,
      children: [
        for (final MapEntry(key: name, value: lerp) in _lerps.entries)
          Expanded(
            child: Column(
              spacing: 10,
              children: [
                Text(name),
                for (final ButtonExample(:colors, :beginLabel, :endLabel)
                    in buttonExamples)
                  _Pill(
                    color: lerp(colors.begin, colors.end, t)!,
                    label: t < 0.5 ? beginLabel : endLabel,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Every button example, frame by frame.
class const _ButtonFrames() extends StatelessWidget {
  static const _steps = 6;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: 6,
      children: [
        Row(
          spacing: 6,
          children: [
            const SizedBox(width: 72),
            for (var i = 0; i <= _steps; i++)
              Expanded(
                child: Text(
                  '${(i / _steps * 100).round()}%',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
        for (final ButtonExample(:colors, :beginLabel, :endLabel)
            in buttonExamples) ...[
          for (final MapEntry(key: name, value: lerp) in _lerps.entries)
            Row(
              spacing: 6,
              children: [
                SizedBox(
                  width: 72,
                  child: Text(name, style: const TextStyle(fontSize: 13)),
                ),
                for (var i = 0; i <= _steps; i++)
                  Expanded(
                    child: _Pill(
                      color: lerp(colors.begin, colors.end, i / _steps)!,
                      label: i < _steps / 2 ? beginLabel : endLabel,
                    ),
                  ),
              ],
            ),
          if (colors != buttonExamples.last.colors) const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class const _StripsGrid({required final List<ColorPair> pairs})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 14,
      children: [
        for (final pair in pairs)
          SizedBox(width: 218, child: GradientStrips(pair: pair)),
      ],
    );
  }
}
