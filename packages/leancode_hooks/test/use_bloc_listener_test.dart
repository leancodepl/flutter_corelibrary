import 'package:flutter_test/flutter_test.dart';
import 'package:leancode_hooks/leancode_hooks.dart';
import 'package:material_ui/material_ui.dart';

import 'use_bloc_state_test.dart';

class const UseBlocListenerTestWidget({
  super.key,
  required final SampleTestCubit cubit,
}) extends HookWidget {
  @override
  Widget build(BuildContext context) {
    final content = useState('');

    useBlocListener<SampleTestState>(
      bloc: cubit,
      listener: (state) => content.value = state.name,
    );

    return MaterialApp(home: Text(content.value));
  }
}

void main() {
  testWidgets('UseBlocListener runs on state change', (tester) async {
    const desiredState = SampleTestState.second;
    final desiredText = desiredState.name;

    final cubit = SampleTestCubit();

    await tester.pumpWidget(UseBlocListenerTestWidget(cubit: cubit));

    expect(find.text(desiredText), findsNothing);

    cubit.setState(desiredState);

    tester.binding.scheduleWarmUpFrame();

    expect(find.text(desiredText), findsOneWidget);

    await cubit.close();
  });
}
