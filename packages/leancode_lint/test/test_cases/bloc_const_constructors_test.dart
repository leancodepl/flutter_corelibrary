import 'package:analysis_server_plugin/src/correction/fix_generators.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/utilities/utilities.dart';
import 'package:leancode_lint/src/lints/bloc_const_constructors.dart';
import 'package:leancode_lint/src/sdk_lint_stand_ins.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../assert_fixes.dart';
import '../assert_ranges.dart';
import '../mock_libraries.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BlocConstConstructorsTest);
  });
}

@reflectiveTest
class BlocConstConstructorsTest()
    extends AnalysisRuleTest
    with MockBloc, MockBlocPresentation {
  @override
  void setUp() {
    rule = BlocConstConstructors();

    newPackage('external_lib').addFile('lib/external_lib.dart', '''
class ExternalState {}
class NonConst {}
class ConstValue {
  const ConstValue();
}
''');

    super.setUp();
    registeredFixGenerators.registerFixForLint(
      BlocConstConstructors.code,
      MakeUnnamedConstructorConst.new,
    );
  }

  @override
  Future<void> tearDown() async {
    registeredFixGenerators.lintProducers.remove(BlocConstConstructors.code);
    await super.tearDown();
  }

  Future<void> _assertStateFixes(String state, String fixed) => assertFixes(
    _withCubit(state),
    code: BlocConstConstructors.code,
    fixKind: MakeUnnamedConstructorConst.kind,
    fixed: _withCubit(fixed),
  );

  Future<void> _assertStateDiagnostics(String state) =>
      assertDiagnosticsInRanges(_withCubit(state));

  Future<void> _assertNoStateDiagnostics(String state) =>
      assertNoDiagnostics(_withCubit(state));

  String _withCubit(String state) =>
      '''
import 'package:bloc/bloc.dart';
import 'package:external_lib/external_lib.dart';

$state

class MyCubit extends Cubit<MyState?> {
  MyCubit() : super(null);
}

final external = [ExternalState(), NonConst(), const ConstValue()];
''';

  Future<void> test_implicit_constructors() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';
import 'package:bloc_presentation/bloc_presentation.dart';

class /*[0*/MyEvent/*0]*/ {}
class /*[1*/MyState/*1]*/ {}
class /*[2*/MyPresentationEvent/*2]*/ {}

class MyBloc extends Bloc<MyEvent, MyState>
    with BlocPresentationMixin<MyState, MyPresentationEvent> {
  MyBloc() : super(MyState());
}
''');
  }

  Future<void> test_declared_constructors() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';

class MyEvent {
  /*[0*/MyEvent/*0]*/(this.value);

  final int value;
}

class /*[1*/MyState/*1]*/(final int value);

class MyBloc extends Bloc<MyEvent, MyState> {
  MyBloc() : super(MyState(1));
}
''');
  }

  Future<void> test_const_constructors() async {
    await _assertNoStateDiagnostics('''
sealed class MyState {
  const MyState();
}
class MyStateLoaded extends MyState {
  const MyStateLoaded(this.value);

  final int value;
}
class const MyStateFailed(final Object error) extends MyState;
''');
  }

  Future<void> test_class_hierarchy() async {
    await _assertStateDiagnostics('''
sealed class /*[0*/MyState/*0]*/ {}
class /*[1*/MyStateInitial/*1]*/ extends MyState {}
class MyStateLoaded extends MyState {
  /*[2*/MyStateLoaded/*2]*/(this.value);

  final int value;
}
''');
  }

  Future<void> test_only_named_constructors() async {
    await _assertNoStateDiagnostics('''
class MyState {
  MyState.initial();
}
''');
  }

  Future<void> test_constant_field_initializer() async {
    await _assertStateDiagnostics('''
class [!MyState!] {
  final value = 1;
  final constValue = const ConstValue();
  static var count = 0;
}
''');
  }

  Future<void> test_non_constant_field_initializer() async {
    await _assertNoStateDiagnostics('''
class MyState {
  final value = NonConst();
}
''');
  }

  Future<void>
  test_non_constant_field_initializer_with_declared_constructor() async {
    await _assertNoStateDiagnostics('''
class MyState {
  MyState();

  final createdAt = DateTime.now();
}
''');
  }

  Future<void> test_constructor_initializers() async {
    await _assertStateDiagnostics('''
class MyState {
  [!MyState!](int value) : doubled = value * 2;

  final int doubled;
}
''');
  }

  Future<void> test_non_constant_constructor_initializers() async {
    await _assertNoStateDiagnostics('''
class MyState {
  MyState(int value) : text = value.toString();

  final String text;
}
''');
  }

  Future<void> test_mutable_field() async {
    await _assertNoStateDiagnostics('''
class MyState {
  int value = 0;
}
class MyStateLoaded extends MyState {}
''');
  }

  Future<void> test_late_final_field() async {
    await _assertNoStateDiagnostics('''
class MyState {
  late final value = 1;
}
''');
  }

  Future<void> test_mixins() async {
    await _assertStateDiagnostics('''
mixin WithGetter {
  int get value => 1;
}
mixin WithField {
  final value = 1;
}

class /*[0*/MyState/*0]*/ {}
class /*[1*/MyStateInitial/*1]*/ extends MyState with WithGetter {}
class MyStateLoaded extends MyState with WithField {}
''');
  }

  Future<void> test_constructor_with_body() async {
    await _assertNoStateDiagnostics('''
class MyState {
  MyState() {
    print('created');
  }
}
''');
  }

  Future<void> test_primary_constructor_with_body() async {
    await _assertNoStateDiagnostics('''
class MyState(final int value) {
  this {
    print('created');
  }
}
''');
  }

  Future<void> test_factory_constructor() async {
    await _assertNoStateDiagnostics('''
class MyState {
  factory() => MyState._();
  MyState._();
}
''');
  }

  Future<void> test_redirecting_constructors() async {
    await _assertStateDiagnostics('''
sealed class MyState {
  [!MyState!]() : this._(1);
  const MyState._(this.value);

  final int value;
}
class MyStateLoaded extends MyState {
  MyStateLoaded() : this._(NonConst());
  MyStateLoaded._(this.object) : super._(1) {
    print(object);
  }

  final Object object;
}
''');
  }

  Future<void> test_non_const_super_constructor_from_other_library() async {
    await _assertNoStateDiagnostics('''
class MyState extends ExternalState {}
''');
  }

  Future<void> test_unrelated_classes_ignored() async {
    await _assertNoStateDiagnostics('''
class const MyState();
class Unrelated {}
enum MyStatus { one }
''');
  }

  Future<void> test_fix_implicit_constructor() async {
    await _assertStateFixes('class [!MyState!] {}', '''
class MyState {
  const MyState();
}''');
  }

  Future<void> test_fix_implicit_constructor_with_members() async {
    await _assertStateFixes(
      '''
class [!MyState!]<T> {
  final value = 1;
}''',
      '''
class MyState<T> {
  const MyState();

  final value = 1;
}''',
    );
  }

  Future<void>
  test_fix_implicit_constructor_with_use_primary_constructors() async {
    registerSdkLintStandIns();
    newAnalysisOptionsYamlFile(
      testPackageRootPath,
      analysisOptionsContent(rules: [rule.name, 'use_primary_constructors']),
    );
    await _assertStateFixes(
      '''
class [!MyState!]<T> {
  final value = 1;
}''',
      '''
class const MyState<T>() {
  final value = 1;
}''',
    );
  }

  Future<void> test_fix_declared_constructor() async {
    await _assertStateFixes(
      '''
class MyState {
  /// Creates a state.
  @deprecated
  [!MyState!](this.value);

  final int value;
}''',
      '''
class MyState {
  /// Creates a state.
  @deprecated
  const MyState(this.value);

  final int value;
}''',
    );
  }

  Future<void> test_fix_new_constructor() async {
    await _assertStateFixes(
      '''
class MyState {
  [!new!](this.value);

  final int value;
}''',
      '''
class MyState {
  const new(this.value);

  final int value;
}''',
    );
  }

  Future<void> test_fix_primary_constructor() async {
    await _assertStateFixes(
      'class [!MyState!](final int value);',
      'class const MyState(final int value);',
    );
  }

  Future<void> test_no_fix_when_super_constructor_is_not_const() async {
    await _assertStateDiagnostics('''
sealed class /*[0*/MyState/*0]*/ {}
class /*[1*/MyStateInitial/*1]*/ extends MyState {}
''');
    expect(await fixMessages(BlocConstConstructors.code), [
      [MakeUnnamedConstructorConst.kind.message],
      isEmpty,
    ]);
  }
}
