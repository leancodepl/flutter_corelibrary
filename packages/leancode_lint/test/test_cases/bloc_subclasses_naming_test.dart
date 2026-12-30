import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:leancode_lint/config.dart';
import 'package:leancode_lint/src/lints/bloc_subclasses_naming.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../assert_ranges.dart';
import '../mock_libraries.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(BlocSubclassesNamingTest);
    defineReflectiveTests(BlocSubclassesNamingWithSubjectPrefixTest);
  });
}

@reflectiveTest
class BlocSubclassesNamingTest()
    extends AnalysisRuleTest
    with MockBloc, MockBlocPresentation, MockFlutterBloc {
  @override
  void setUp() {
    rule = BlocSubclassesNaming(config: const .new());
    super.setUp();
  }

  Future<void> test_bloc_state_subclasses() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';

class MyState {}
class MyStateInitial extends MyState {}
class MyStateLoaded extends MyState {}
class /*[0*/WrongName/*0]*/ extends MyState {}
class /*[1*/AlsoWrong/*1]*/ extends MyState {}

class MyBloc extends Bloc<MyEvent, MyState> {
  MyBloc() : super(MyStateInitial());
}

class MyEvent {}
''');
  }

  Future<void> test_bloc_event_subclasses() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';

class MyEvent {}
class MyEventLoad extends MyEvent {}
class MyEventReset extends MyEvent {}
class [!WrongEvent!] extends MyEvent {}

class MyState {}

class MyBloc extends Bloc<MyEvent, MyState> {
  MyBloc() : super(MyState());
}
''');
  }

  Future<void> test_cubit_state_subclasses() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';

class MyState {}
class MyStateInitial extends MyState {}
class [!WrongState!] extends MyState {}

class MyCubit extends Cubit<MyState> {
  MyCubit() : super(MyStateInitial());
}
''');
  }

  Future<void> test_presentation_event_subclasses() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';
import 'package:bloc_presentation/bloc_presentation.dart';

class MyState {}
class MyPresentationEvent {}
class MyPresentationEventSuccess extends MyPresentationEvent {}
class [!WrongOutput!] extends MyPresentationEvent {}

class MyCubit extends Cubit<MyState>
    with BlocPresentationMixin<MyState, MyPresentationEvent> {
  MyCubit() : super(MyState());
}
''');
  }

  Future<void> test_no_diagnostics_when_correctly_named() async {
    await assertNoDiagnostics('''
import 'package:bloc/bloc.dart';
import 'package:bloc_presentation/bloc_presentation.dart';

class MyState {}
class MyStateInitial extends MyState {}
class MyStateLoaded extends MyState {}

class MyEvent {}
class MyEventLoad extends MyEvent {}
class MyEventReset extends MyEvent {}

class MyPresentationEvent {}
class MyPresentationEventSuccess extends MyPresentationEvent {}

class MyBloc extends Bloc<MyEvent, MyState>
    with BlocPresentationMixin<MyState, MyPresentationEvent> {
  MyBloc() : super(MyStateInitial());
}
''');
  }

  Future<void> test_unrelated_classes_ignored() async {
    await assertNoDiagnostics('''
import 'package:bloc/bloc.dart';

class MyState {}
class MyBloc extends Bloc<MyEvent, MyState> {
  MyBloc() : super(MyState());
}
class MyEvent {}

class UnrelatedBase {}
class WrongChild extends UnrelatedBase {}
''');
  }

  Future<void> test_classes_without_bloc_in_library_ignored() async {
    await assertNoDiagnostics('''
class SomeState {}
class WhateverSubclass extends SomeState {}
''');
  }

  Future<void> test_nested_hierarchy_correctly_named() async {
    await assertNoDiagnostics('''
import 'package:bloc/bloc.dart';

class MyState {}
class MyStateLoaded extends MyState {}
class MyStateEmpty extends MyStateLoaded {}
class MyStateSingle extends MyStateLoaded {}
class MyStateEmptier extends MyStateEmpty {}

class MyEvent {}

class MyBloc extends Bloc<MyEvent, MyState> {
  MyBloc() : super(MyState());
}
''');
  }

  Future<void> test_nested_hierarchy_wrong_name() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';

class MyState {}
class MyStateLoaded extends MyState {}
class [!WrongName!] extends MyStateLoaded {}

class MyEvent {}

class MyBloc extends Bloc<MyEvent, MyState> {
  MyBloc() : super(MyState());
}
''');
  }

  Future<void> test_nested_hierarchy_wrong_at_multiple_levels() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';

class MyState {}
class /*[0*/WrongName/*0]*/ extends MyState {}
class /*[1*/AnotherWrongName/*1]*/ extends WrongName {}

class MyEvent {}

class MyBloc extends Bloc<MyEvent, MyState> {
  MyBloc() : super(MyState());
}
''');
  }

  Future<void> test_implementing_classes() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';

abstract interface class MyState {}
class MyStateLoaded implements MyState {}
class /*[0*/WrongName/*0]*/ implements MyState {}
class /*[1*/AlsoWrong/*1]*/ extends MyStateLoaded {}

class MyEvent {}

class MyBloc extends Bloc<MyEvent, MyState> {
  MyBloc() : super(MyStateLoaded());
}
''');
  }

  Future<void> test_class_descending_from_two_bases() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';

class FooState {}
class BarState {}
class BarStateLoaded extends BarState implements FooState {}
class FooStateLoaded extends FooState implements BarState {}
class [!WrongName!] extends BarState implements FooState {}

class FooCubit extends Cubit<FooState> {
  FooCubit() : super(FooState());
}

class BarCubit extends Cubit<BarState> {
  BarCubit() : super(BarState());
}
''');
  }

  Future<void> test_sdk_types_are_not_bases() async {
    await assertNoDiagnostics('''
import 'package:bloc/bloc.dart';

class NetworkException implements Exception {}
class Unrelated {}

class ErrorCubit extends Cubit<Exception?> {
  ErrorCubit() : super(null);
}

class AnyCubit extends Cubit<Object> {
  AnyCubit() : super(Unrelated());
}
''');
  }

  Future<void> test_custom_named_base_classes() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';

class WeirdBase {}
class WeirdBaseLoaded extends WeirdBase {}
class [!WrongName!] extends WeirdBase {}

class WeirdEvent {}

class AnotherBloc extends Bloc<WeirdEvent, WeirdBase> {
  AnotherBloc() : super(WeirdBaseLoaded());
}
''');
  }
}

@reflectiveTest
class BlocSubclassesNamingWithSubjectPrefixTest()
    extends AnalysisRuleTest
    with MockBloc, MockBlocPresentation {
  @override
  void setUp() {
    rule = BlocSubclassesNaming(
      config: const BlocSubclassesNamingConfig(allowSubjectPrefix: true),
    );
    super.setUp();
  }

  Future<void> test_bloc() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';
import 'package:bloc_presentation/bloc_presentation.dart';

sealed class MyState {}
final class MyInitial extends MyState {}
final class MyLoading extends MyState {}
final class MyStateLoaded extends MyState {}
final class /*[0*/WrongState/*0]*/ extends MyState {}

sealed class MyEvent {}
final class MyStarted extends MyEvent {}
final class /*[1*/Stopped/*1]*/ extends MyEvent {}

sealed class MyPresentationEvent {}
final class MySucceeded extends MyPresentationEvent {}
final class /*[2*/Failed/*2]*/ extends MyPresentationEvent {}

class MyBloc extends Bloc<MyEvent, MyState>
    with BlocPresentationMixin<MyState, MyPresentationEvent> {
  MyBloc() : super(MyInitial());
}
''');
  }

  Future<void> test_bloc_without_suffix() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc/bloc.dart';

sealed class MyState {}
final class MyStateInitial extends MyState {}
final class [!MyLoading!] extends MyState {}

class My extends Cubit<MyState> {
  My() : super(MyStateInitial());
}
''');
  }
}
