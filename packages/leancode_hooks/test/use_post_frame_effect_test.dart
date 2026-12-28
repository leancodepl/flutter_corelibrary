import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leancode_hooks/leancode_hooks.dart';

class UsePostFrameEffectTestWidget extends HookWidget {
  const UsePostFrameEffectTestWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final called = useState(false);

    usePostFrameEffect(
      () => called.value = true,
    );

    return MaterialApp(
      home: Text(called.value.toString()),
    );
  }
}

class CountingTestWidget extends HookWidget {
  const CountingTestWidget({super.key, required this.effect, this.keys});

  final VoidCallback effect;
  final List<Object?>? keys;

  @override
  Widget build(BuildContext context) {
    usePostFrameEffect(effect, keys: keys);

    return const SizedBox();
  }
}

void main() {
  testWidgets('effect gets called post frame', (tester) async {
    await tester.pumpWidget(const UsePostFrameEffectTestWidget());

    expect(find.text('true'), findsNothing);

    tester.binding.scheduleWarmUpFrame();

    expect(find.text('true'), findsOneWidget);
  });

  testWidgets('effect gets called after every build when keys are null',
      (tester) async {
    var calls = 0;

    for (var build = 1; build <= 3; build++) {
      // A new widget instance, so that each pump rebuilds it.
      await tester.pumpWidget(CountingTestWidget(effect: () => calls++));
      expect(calls, build);
    }
  });

  testWidgets('effect gets called once when keys do not change',
      (tester) async {
    var calls = 0;

    for (var build = 1; build <= 3; build++) {
      await tester.pumpWidget(
        CountingTestWidget(effect: () => calls++, keys: const []),
      );
    }

    expect(calls, 1);
  });
}
