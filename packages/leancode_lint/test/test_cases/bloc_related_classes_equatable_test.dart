import 'package:analysis_server_plugin/src/correction/fix_generators.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:leancode_lint/src/lints/bloc_related_classes_equatable.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../assert_fixes.dart';
import '../assert_ranges.dart';
import '../mock_libraries.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BlocRelatedClassesEquatableTest);
    defineReflectiveTests(BlocRelatedClassesEquatableWithOldEquatableTest);
  });
}

abstract class _BlocRelatedClassesEquatableTest()
    extends AnalysisRuleTest
    with MockBloc, MockBlocPresentation {
  @override
  void setUp() {
    rule = BlocRelatedClassesEquatable();
    super.setUp();
    newPubspecYamlFile(testPackageRootPath, '''
name: test
dependencies:
  equatable: any
''');
    registeredFixGenerators.registerFixForLint(
      BlocRelatedClassesEquatable.code,
      AddEquatableMixin.new,
    );
  }

  @override
  Future<void> tearDown() async {
    registeredFixGenerators.lintProducers.remove(
      BlocRelatedClassesEquatable.code,
    );
    await super.tearDown();
  }

  Future<void> _assertFixes(String content, String fixed) => assertFixes(
    content,
    code: BlocRelatedClassesEquatable.code,
    fixKind: AddEquatableMixin.kind,
    fixed: fixed,
  );
}

@reflectiveTest
class BlocRelatedClassesEquatableTest()
    extends _BlocRelatedClassesEquatableTest
    with MockEquatable {
  Future<void> test_not_equatable() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';
import 'package:bloc_presentation/bloc_presentation.dart';

class /*[0*/MyEvent/*0]*/ {}
class /*[1*/MyState/*1]*/ {}
class MyStateInitial extends MyState {}
class /*[2*/MyPresentationEvent/*2]*/ {}

class MyBloc extends Bloc<MyEvent, MyState>
    with BlocPresentationMixin<MyState, MyPresentationEvent> {
  MyBloc() : super(MyStateInitial());
}
''');
  }

  Future<void> test_equatable() async {
    await assertNoDiagnostics('''
import 'package:bloc/bloc.dart';
import 'package:bloc_presentation/bloc_presentation.dart';
import 'package:equatable/equatable.dart';

class MyEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class MyState with Equatable {
  @override
  List<Object?> get props => [];
}

// ignore: deprecated_member_use
class MyPresentationEvent with EquatableMixin {
  @override
  List<Object?> get props => [];
}

class MyBloc extends Bloc<MyEvent, MyState>
    with BlocPresentationMixin<MyState, MyPresentationEvent> {
  MyBloc() : super(MyState());
}
''');
  }

  Future<void> test_other_value_equality() async {
    await assertNoDiagnostics(r'''
import 'package:bloc/bloc.dart';

class MyEvent {
  @override
  bool operator ==(Object other) => other is MyEvent;

  @override
  int get hashCode => 0;
}

class MyState with _$MyState {}

mixin _$MyState {
  @override
  bool operator ==(Object other) => other is MyState;

  @override
  int get hashCode => 0;
}

class MyBloc extends Bloc<MyEvent, MyState> {
  MyBloc() : super(MyState());
}
''');
  }

  Future<void> test_enums_and_records_ignored() async {
    await assertNoDiagnostics('''
import 'package:bloc/bloc.dart';

enum MyEvent { one }

class MyBloc extends Bloc<MyEvent, (int, String)> {
  MyBloc() : super((1, ''));
}
''');
  }

  Future<void> test_fix() async {
    await _assertFixes(
      '''
import 'package:bloc/bloc.dart';
// ignore: unused_import
import 'package:equatable/equatable.dart';

abstract interface class Marker {}
abstract class Base {}
mixin Mixin {}

sealed class /*[0*/PlainState/*0]*/ {}
sealed class /*[1*/GenericState/*1]*/<T> implements Marker {}
sealed class /*[2*/ExtendingState/*2]*/ extends Base implements Marker {}
sealed class /*[3*/MixingState/*3]*/ extends Base with Mixin {}
abstract class const /*[4*/PrimaryState/*4]*/(final int value);

class PlainCubit extends Cubit<PlainState?> {
  PlainCubit() : super(null);
}
class GenericCubit extends Cubit<GenericState<int>?> {
  GenericCubit() : super(null);
}
class ExtendingCubit extends Cubit<ExtendingState?> {
  ExtendingCubit() : super(null);
}
class MixingCubit extends Cubit<MixingState?> {
  MixingCubit() : super(null);
}
class PrimaryCubit extends Cubit<PrimaryState?> {
  PrimaryCubit() : super(null);
}
''',
      '''
import 'package:bloc/bloc.dart';
// ignore: unused_import
import 'package:equatable/equatable.dart';

abstract interface class Marker {}
abstract class Base {}
mixin Mixin {}

sealed class PlainState with Equatable {}
sealed class GenericState<T> with Equatable implements Marker {}
sealed class ExtendingState extends Base with Equatable implements Marker {}
sealed class MixingState extends Base with Equatable, Mixin {}
abstract class const PrimaryState(final int value) with Equatable;

class PlainCubit extends Cubit<PlainState?> {
  PlainCubit() : super(null);
}
class GenericCubit extends Cubit<GenericState<int>?> {
  GenericCubit() : super(null);
}
class ExtendingCubit extends Cubit<ExtendingState?> {
  ExtendingCubit() : super(null);
}
class MixingCubit extends Cubit<MixingState?> {
  MixingCubit() : super(null);
}
class PrimaryCubit extends Cubit<PrimaryState?> {
  PrimaryCubit() : super(null);
}
''',
    );
  }

  Future<void> test_fix_adds_import() async {
    await _assertFixes(_withoutImport, '''
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

sealed class MyState with Equatable {}

class MyCubit extends Cubit<MyState?> {
  MyCubit() : super(null);
}
''');
  }

  Future<void> test_no_fix_without_dependency_on_equatable() async {
    newPubspecYamlFile(testPackageRootPath, 'name: test');
    await assertDiagnosticsInRanges(_withoutImport);
    expect(await fixMessages(BlocRelatedClassesEquatable.code), [isEmpty]);
  }
}

/// Tests the behavior with `equatable` older than 2.1.0, where `Equatable`
/// cannot be used as a mixin and `EquatableMixin` should be used instead.
@reflectiveTest
class BlocRelatedClassesEquatableWithOldEquatableTest()
    extends _BlocRelatedClassesEquatableTest
    with MockOldEquatable {
  Future<void> test_fix() async {
    await _assertFixes(_withoutImport, '''
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

sealed class MyState with EquatableMixin {}

class MyCubit extends Cubit<MyState?> {
  MyCubit() : super(null);
}
''');
  }
}

const _withoutImport = '''
import 'package:bloc/bloc.dart';

sealed class [!MyState!] {}

class MyCubit extends Cubit<MyState?> {
  MyCubit() : super(null);
}
''';
