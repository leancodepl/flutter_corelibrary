import 'package:bloc/bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leancode_hooks/leancode_hooks.dart';
import 'package:material_ui/material_ui.dart';

class SampleTestCubit() extends Cubit<SampleTestState> {
  this : super(SampleTestState.first);

  void setState(SampleTestState state) => emit(state);
}

enum SampleTestState() {
  first,
  second,
}

class const UseBlocStateTestWidget({
  super.key,
  required final SampleTestCubit cubit,
}) extends HookWidget {
  @override
  Widget build(BuildContext context) {
    final state = useBlocState(cubit);

    return MaterialApp(home: Text(state.name));
  }
}

void main() {
  testWidgets('UseBlocState refreshes widget on state change', (tester) async {
    const desiredState = SampleTestState.second;
    final desiredText = desiredState.name;

    final cubit = SampleTestCubit();

    await tester.pumpWidget(UseBlocStateTestWidget(cubit: cubit));

    expect(find.text(desiredText), findsNothing);

    cubit.setState(desiredState);

    tester.binding.scheduleWarmUpFrame();

    expect(find.text(desiredText), findsOneWidget);

    await cubit.close();
  });
}
