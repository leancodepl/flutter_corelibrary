<div align="center">

[![Banner][banner-img]][leancode-landing]

</div>

# enhanced_gradients

[![enhanced_gradients pub.dev badge][pub-badge]][pub-badge-link]
[![][build-badge]][build-badge-link]

Gradients and color animations that don't turn gray halfway through.

Flutter blends colors channel by channel in RGB. Between two distant hues, such as blue and orange,
the channels meet near the middle and the color goes muddy. This package interpolates hue, chroma and tone
in the HCT color system from [material_color_utilities][mcu] instead, so the colors in between stay vivid.

![Buttons changing their background color: Color.lerp on the left, HCT on the right](art/button-transition.gif)

The same transitions, frame by frame:

![Seven frames of each button transition. The Color.lerp ones are grayish at 50%](art/button-frames.png)

Halfway from blue to orange, `Color.lerp` gives `#8F7A80` with a chroma of 10, which is almost gray. HCT gives `#E15DBA`
with a chroma of 70, close to the 74 and 66 of the two original colors.

## Usage

### Color transitions

Use `HctColorTween` in place of `ColorTween`. For a button that changes color with its state:

```dart
TweenAnimationBuilder<Color?>(
  tween: HctColorTween(end: isRunning ? Colors.orange : Colors.blue),
  duration: const Duration(milliseconds: 300),
  builder: (context, color, child) => FilledButton(
    style: FilledButton.styleFrom(backgroundColor: color),
    onPressed: toggle,
    child: child,
  ),
  child: Text(isRunning ? 'Pause' : 'Start'),
)
```

Widgets such as `AnimatedContainer` always use `Color.lerp`, so they need to be replaced with a builder like the one above.

```dart
// With an AnimationController
final color = HctColorTween(begin: Colors.blue, end: Colors.orange).animate(controller);

// A single color, e.g. for a progress bar or in ThemeExtension.lerp
final halfway = lerpHct(Colors.blue, Colors.orange, 0.5);
```

### Gradients

Call `.enhanced()` on a `LinearGradient`, `RadialGradient` or `SweepGradient`, or use the matching `Enhanced*Gradient` class:

```dart
const LinearGradient(colors: [Colors.blue, Colors.orange]).enhanced()

EnhancedLinearGradient(colors: const [Colors.blue, Colors.orange])
```

Flutter can only draw RGB gradients, so the package adds HCT color stops in between, 6 per pair of colors by default.
If you see banding, raise `approximationSubdivisions` for one gradient, or
`EnhancedGradientsGlobalConfig.approximationSubdivisions` for all of them.

## Examples

Regular gradient on top, enhanced below. The circles show blue to orange as radial and sweep gradients.

![Six color pairs as regular and enhanced linear gradients, and one pair as radial and sweep gradients](art/gradients.png)

To try your own colors, run the [example app](example).

## When to use it

| Transition | Use | Why |
| --- | --- | --- |
| Distant, saturated hues (blue to orange, green to red) | **HCT** | RGB passes through [the "gray dead zone"][comeau] |
| Status scales and heatmaps (green to red) | **HCT** | The middle is a readable amber instead of brown |
| Similar hues (blue to light blue) | Either | The results are nearly identical |
| To or from gray, white or black | **RGB** | Grays have no meaningful hue, so HCT adds unrelated ones |
| Only the two original hues may appear | **RGB** | HCT travels around the color wheel, e.g. blue to orange goes through pink |

![Orange to gray turns green in HCT, blue to white turns cyan, blue to light blue looks the same](art/when-not-to-use.png)

To fade a color in or out, pass `null` as the other color (`lerpHct(color, null, t)`) or use the same color with zero alpha. Both keep the hue.

HCT always takes the shorter way around the color wheel. If you don't like the hues it goes through, add a color in between.

Further reading: [Make Beautiful Gradients][comeau] by Josh W. Comeau, [interpolation in CSS Color 4][css-color] and
the [`Color.lerp` docs][color-lerp], which warn that its result "may be ugly".

---

## 🛠️ Maintained by LeanCode
<div align="center">

  [<img src="https://leancodepublic.blob.core.windows.net/public/wide.png" alt="LeanCode Logo" height="100" />][leancode-landing]

</div>

This package is built with 💙 by **[LeanCode][leancode-landing]**.
We are **top-tier experts** focused on Flutter Enterprise solutions.

### Why LeanCode?

- **Creators of [Patrol][patrol-landing]** – the next-gen testing framework for Flutter.

- **Production-Ready** – We use this package in apps with millions of users.
- **Full-Cycle Product Development** – We take your product from scratch to long-term maintenance.

<div align="center">
  <br />

  **Need help with your Flutter project?**

  [**👉 Hire our team**][leancode-estimate]
  &nbsp;&nbsp;•&nbsp;&nbsp;
  [Check our other packages][leancode-packages]

</div>

[pub-badge]: https://img.shields.io/pub/v/enhanced_gradients
[pub-badge-link]: https://pub.dev/packages/enhanced_gradients
[build-badge]: https://img.shields.io/github/actions/workflow/status/leancodepl/flutter_corelibrary/enhanced_gradients-test.yml?branch=master
[build-badge-link]: https://github.com/leancodepl/flutter_corelibrary/actions/workflows/enhanced_gradients-test.yml
[banner-img]: https://raw.githubusercontent.com/leancodepl/flutter_corelibrary/refs/heads/master/packages/enhanced_gradients/art/banner.png
[leancode-landing]: https://leancode.co/?utm_source=github.com&utm_medium=referral&utm_campaign=enhanced-gradients
[leancode-estimate]: https://leancode.co/get-estimate?utm_source=github.com&utm_medium=referral&utm_campaign=enhanced-gradients
[leancode-packages]: https://pub.dev/packages?q=publisher%3Aleancode.co&sort=downloads
[patrol-landing]: https://patrol.leancode.co/?utm_source=github.com&utm_medium=referral&utm_campaign=enhanced-gradients
[mcu]: https://pub.dev/packages/material_color_utilities
[comeau]: https://www.joshwcomeau.com/css/make-beautiful-gradients/
[css-color]: https://www.w3.org/TR/css-color-4/#interpolation-space
[color-lerp]: https://api.flutter.dev/flutter/dart-ui/Color/lerp.html
