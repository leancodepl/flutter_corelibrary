import 'package:enhanced_gradients/enhanced_gradients.dart';
import 'package:material_ui/material_ui.dart';

/// A color transition worth comparing.
class const ColorPair(final String name, final Color begin, final Color end);

/// A button whose background changes along with its label.
class const ButtonExample(
  final String beginLabel,
  final String endLabel,
  final ColorPair colors,
);

const buttonExamples = [
  ButtonExample(
    'Start',
    'Pause',
    ColorPair('Blue to orange', Color(0xFF1E6BFF), Color(0xFFFF8A00)),
  ),
  ButtonExample(
    'Follow',
    'Following',
    ColorPair('Pink to teal', Color(0xFFE91E63), Color(0xFF00BFA5)),
  ),
  ButtonExample(
    'Start',
    'Stop',
    ColorPair('Green to red', Color(0xFF00C853), Color(0xFFFF1744)),
  ),
];

const goodPairs = [
  ColorPair('Blue to yellow', Color(0xFF0000FF), Color(0xFFFFFF00)),
  ColorPair('Blue to orange', Color(0xFF1E6BFF), Color(0xFFFF8A00)),
  ColorPair('Pink to teal', Color(0xFFE91E63), Color(0xFF00BFA5)),
  ColorPair('Green to red', Color(0xFF00C853), Color(0xFFFF1744)),
  ColorPair('Teal to coral', Color(0xFF00897B), Color(0xFFFF7043)),
  ColorPair('Indigo to lime', Color(0xFF3F51B5), Color(0xFFCDDC39)),
];

const badPairs = [
  ColorPair('Orange to gray', Color(0xFFFF6D00), Color(0xFF9E9E9E)),
  ColorPair('Blue to white', Color(0xFF0000FF), Color(0xFFFFFFFF)),
  ColorPair('Blue to light blue', Color(0xFF1565C0), Color(0xFF42A5F5)),
];

/// A button that animates its background in HCT whenever [color] changes.
class const HctButton({
  super.key,
  required final Color color,
  required final String label,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<Color?>(
      tween: HctColorTween(end: color),
      duration: const Duration(milliseconds: 600),
      builder: (context, color, child) => FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
        ),
        onPressed: onPressed,
        child: child,
      ),
      child: Text(label),
    );
  }
}

/// The regular gradient of [pair] directly above the enhanced one.
class const GradientStrips({super.key, required final ColorPair pair})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final regular = LinearGradient(colors: [pair.begin, pair.end]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(pair.name, style: const TextStyle(fontSize: 13)),
        const SizedBox(height: 4),
        for (final gradient in [regular, regular.enhanced()])
          SizedBox(
            height: 26,
            child: DecoratedBox(decoration: BoxDecoration(gradient: gradient)),
          ),
      ],
    );
  }
}

/// Radial and sweep gradients of [pair], regular ones on the left.
class const RoundGradients({super.key, required final ColorPair pair})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = [pair.begin, pair.end];
    final radial = RadialGradient(colors: colors);
    // Returns to the first color, so that there is no seam.
    final sweep = SweepGradient(colors: [...colors, pair.begin]);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (final (label, gradient) in <(String, Gradient)>[
          ('Radial', radial),
          ('Radial, enhanced', radial.enhanced()),
          ('Sweep', sweep),
          ('Sweep, enhanced', sweep.enhanced()),
        ])
          Column(
            spacing: 6,
            children: [
              SizedBox.square(
                dimension: 80,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: gradient,
                  ),
                ),
              ),
              Text(label, style: const TextStyle(fontSize: 12)),
            ],
          ),
      ],
    );
  }
}
