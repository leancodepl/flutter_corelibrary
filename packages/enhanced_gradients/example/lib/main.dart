import 'dart:math';

import 'package:example/comparisons.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const MainApp());
}

class const MainApp({super.key}) extends StatefulWidget {
  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState() extends State<MainApp> {
  final _random = Random();
  var _toggled = false;
  late var _randomPair = _createRandomPair();

  Color _createRandomColor() => Color(0xFF000000 | _random.nextInt(0x1000000));

  ColorPair _createRandomPair() =>
      ColorPair('Random', _createRandomColor(), _createRandomColor());

  void _toggle() => setState(() => _toggled = !_toggled);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('RGB vs HCT')),
        floatingActionButton: FloatingActionButton(
          tooltip: 'Shuffle the random colors',
          onPressed: () => setState(() => _randomPair = _createRandomPair()),
          child: const Icon(Icons.shuffle),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            const Text('Tap a button. Left: AnimatedContainer, right: HCT.'),
            for (final example in buttonExamples)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _ButtonComparison(
                  example: example,
                  toggled: _toggled,
                  onPressed: _toggle,
                ),
              ),
            const SizedBox(height: 24),
            const Text('Gradients. Top or left: regular, then enhanced.'),
            for (final pair in [_randomPair, ...goodPairs, ...badPairs])
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: GradientStrips(pair: pair),
              ),
            const SizedBox(height: 24),
            RoundGradients(pair: _randomPair),
          ],
        ),
      ),
    );
  }
}

class const _ButtonComparison({
  required final ButtonExample example,
  required final bool toggled,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = example.colors;
    final color = toggled ? colors.end : colors.begin;
    final label = toggled ? example.endLabel : example.beginLabel;

    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: GestureDetector(
            onTap: onPressed,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 600),
              height: 40,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                shape: const StadiumBorder(),
                color: color,
              ),
              child: Text(label, style: const TextStyle(color: Colors.white)),
            ),
          ),
        ),
        Expanded(
          child: HctButton(color: color, label: label, onPressed: onPressed),
        ),
      ],
    );
  }
}
