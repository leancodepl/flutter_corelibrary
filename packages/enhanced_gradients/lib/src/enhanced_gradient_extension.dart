import 'package:enhanced_gradients/src/gradient_approximation.dart';
import 'package:enhanced_gradients/src/hct_color_tween.dart';
import 'package:flutter/painting.dart';

/// Global singleton with default configuration for enhanced gradients.
sealed class EnhancedGradientsGlobalConfig._() {
  static int _approximationSubdivisions = 6;

  /// The default number of color stops added between each pair of colors in
  /// enhanced gradients. Cannot be less than 0.
  ///
  /// The higher this number, the closer the gradient is to an exact HCT
  /// transition. See [EnhancedLinearGradientExtension.enhanced] for suggested
  /// values.
  static int get approximationSubdivisions => _approximationSubdivisions;
  static set approximationSubdivisions(int value) {
    assert(value >= 0);
    _approximationSubdivisions = value;
  }
}

/// Provides the [enhanced] method on [LinearGradient].
extension EnhancedLinearGradientExtension on LinearGradient {
  /// Returns a copy of this gradient that approximates a transition in the HCT
  /// color system, by adding color stops between each pair of [colors].
  ///
  /// {@template enhanced_gradients.approximationSubdivisions}
  /// [approximationSubdivisions] is the number of stops added between each pair
  /// of colors. It defaults to
  /// [EnhancedGradientsGlobalConfig.approximationSubdivisions], which is 6
  /// unless changed. Suggested values:
  ///
  /// * 6 for most gradients. The difference from an exact HCT transition is
  ///   usually too small to notice.
  /// * 14 for large areas, such as full-screen backgrounds, or if you can see
  ///   where the added stops are.
  /// * 30 for saturated colors that differ a lot in both hue and lightness, such
  ///   as pure blue to pure yellow, where 6 stops are visibly off.
  ///
  /// Going above 30 rarely makes a visible difference. Every added stop makes
  /// the gradient slower to create, so avoid high values in gradients that are
  /// rebuilt on every frame.
  /// {@endtemplate}
  LinearGradient enhanced({int? approximationSubdivisions}) {
    final (hctColors, hctStops) = approximateGradientLists(
      colors: colors,
      stops: stops,
      lerp: lerpHct,
      subdivisions:
          approximationSubdivisions ??
          EnhancedGradientsGlobalConfig.approximationSubdivisions,
    );

    return LinearGradient(
      colors: hctColors,
      stops: hctStops,
      begin: begin,
      end: end,
      tileMode: tileMode,
      transform: transform,
    );
  }
}

/// Provides the [enhanced] method on [RadialGradient].
extension EnhancedRadialGradientExtension on RadialGradient {
  /// Returns a copy of this gradient that approximates a transition in the HCT
  /// color system, by adding color stops between each pair of [colors].
  ///
  /// {@macro enhanced_gradients.approximationSubdivisions}
  RadialGradient enhanced({int? approximationSubdivisions}) {
    final (hctColors, hctStops) = approximateGradientLists(
      colors: colors,
      stops: stops,
      lerp: lerpHct,
      subdivisions:
          approximationSubdivisions ??
          EnhancedGradientsGlobalConfig.approximationSubdivisions,
    );

    return RadialGradient(
      colors: hctColors,
      stops: hctStops,
      center: center,
      focal: focal,
      focalRadius: focalRadius,
      radius: radius,
      tileMode: tileMode,
      transform: transform,
    );
  }
}

/// Provides the [enhanced] method on [SweepGradient].
extension EnhancedSweepGradientExtension on SweepGradient {
  /// Returns a copy of this gradient that approximates a transition in the HCT
  /// color system, by adding color stops between each pair of [colors].
  ///
  /// {@macro enhanced_gradients.approximationSubdivisions}
  SweepGradient enhanced({int? approximationSubdivisions}) {
    final (hctColors, hctStops) = approximateGradientLists(
      colors: colors,
      stops: stops,
      lerp: lerpHct,
      subdivisions:
          approximationSubdivisions ??
          EnhancedGradientsGlobalConfig.approximationSubdivisions,
    );

    return SweepGradient(
      colors: hctColors,
      stops: hctStops,
      center: center,
      startAngle: startAngle,
      endAngle: endAngle,
      tileMode: tileMode,
      transform: transform,
    );
  }
}
