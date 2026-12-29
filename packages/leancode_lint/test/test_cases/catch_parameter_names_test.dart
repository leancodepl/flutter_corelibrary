import 'package:analysis_server_plugin/src/correction/fix_generators.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:leancode_lint/config.dart';
import 'package:leancode_lint/src/lints/catch_parameter_names.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../assert_fixes.dart';
import '../assert_ranges.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(CatchParameterNamesTest);
    defineReflectiveTests(CatchParameterNamesCustomConfigTest);
  });
}

abstract class _CatchParameterNamesTestBase() extends AnalysisRuleTest {
  CatchParameterNamesConfig get config;

  @override
  void setUp() {
    rule = CatchParameterNames(config: config);
    super.setUp();
    registeredFixGenerators.registerFixForLint(
      CatchParameterNames.code,
      ({required context}) =>
          RenameCatchParameter(context: context, config: config),
    );
  }

  @override
  Future<void> tearDown() async {
    registeredFixGenerators.lintProducers.remove(CatchParameterNames.code);
    await super.tearDown();
  }

  Future<void> assertRenames(String content, String fixed) => assertFixes(
    content,
    code: CatchParameterNames.code,
    fixKind: RenameCatchParameter.kind,
    fixed: fixed,
  );

  /// Asserts that no diagnostic in [content] has a fix.
  Future<void> assertNotRenamed(String content) async {
    await assertDiagnosticsInRanges(content);
    expect(await fixMessages(CatchParameterNames.code), everyElement(isEmpty));
  }
}

@reflectiveTest
class CatchParameterNamesTest() extends _CatchParameterNamesTestBase {
  @override
  CatchParameterNamesConfig get config => const .new();

  Future<void> test_main() async {
    await assertDiagnosticsInRanges('''
Object? someFunction() {
  try {} catch (/*[0*/exception/*0]*/) {
    return exception;
  }

  try {} catch (err, /*[1*/stackTrace/*1]*/) {
    return stackTrace;
  }

  try {} on Exception catch (err, /*[2*/stackTrace/*2]*/) {
    return stackTrace;
  }

  try {} on Exception catch (exception, st) {
    return st;
  }

  try {} catch (err, st) {
    return st;
  }

  return null;
}
''');
  }

  Future<void> test_fix_renames_both_parameters_and_usages() async {
    await assertRenames(
      r'''
void f() {
  try {} catch (/*[0*/e/*0]*/, /*[1*/s/*1]*/) {
    print('$e ${e.hashCode}');
    print([e, s]);
    void nested() => print(s);
    nested();
  }
}
''',
      r'''
void f() {
  try {} catch (err, st) {
    print('$err ${err.hashCode}');
    print([err, st]);
    void nested() => print(st);
    nested();
  }
}
''',
    );
  }

  Future<void> test_fix_renames_only_stack_trace_of_typed_catch() async {
    await assertRenames(
      '''
void f() {
  try {} on Exception catch (e, [!s!]) {
    print([e, s]);
  }
}
''',
      '''
void f() {
  try {} on Exception catch (e, st) {
    print([e, st]);
  }
}
''',
    );
  }

  Future<void> test_fix_leaves_shadowing_declarations() async {
    await assertRenames(
      '''
void f() {
  try {} catch ([!e!]) {
    print(e);
    void nested(int e) => print(e);
    nested(1);
    try {} on Exception catch (e) {
      print(e);
    }
  }
}
''',
      '''
void f() {
  try {} catch (err) {
    print(err);
    void nested(int e) => print(e);
    nested(1);
    try {} on Exception catch (e) {
      print(e);
    }
  }
}
''',
    );
  }

  Future<void> test_fix_allows_members_and_arguments_with_the_new_name() async {
    await assertRenames(
      '''
class Failure({final Object? err});

void f() {
  try {} catch ([!e!]) {
    print(Failure(err: e).err);
  }
}
''',
      '''
class Failure({final Object? err});

void f() {
  try {} catch (err) {
    print(Failure(err: err).err);
  }
}
''',
    );
  }

  Future<void> test_no_fix_when_an_outer_variable_would_be_captured() async {
    await assertNotRenamed('''
void f(Object err) {
  try {} catch ([!e!]) {
    print([e, err]);
  }
}
''');
  }

  Future<void> test_no_fix_when_a_local_has_the_new_name() async {
    await assertNotRenamed('''
void f() {
  try {} catch ([!e!]) {
    final err = e.toString();
    print(err);
  }
}
''');
  }

  Future<void> test_no_fix_when_the_other_parameter_has_the_new_name() async {
    await assertNotRenamed('''
void f() {
  try {} catch (/*[0*/st/*0]*/, /*[1*/err/*1]*/) {
    print([st, err]);
  }
}
''');
  }

  Future<void> test_no_fix_when_used_in_a_catch_that_is_also_renamed() async {
    await assertDiagnosticsInRanges('''
void f() {
  try {} catch (/*[0*/e/*0]*/) {
    try {} catch (/*[1*/e2/*1]*/) {
      print([e, e2]);
    }
  }
}
''');
    expect(await fixMessages(CatchParameterNames.code), [
      isEmpty,
      ["Rename to 'err'"],
    ]);
  }
}

@reflectiveTest
class CatchParameterNamesCustomConfigTest()
    extends _CatchParameterNamesTestBase {
  @override
  CatchParameterNamesConfig get config =>
      const .new(exception: 'error', stackTrace: 'stackTrace');

  Future<void> test_fix_uses_the_configured_names() async {
    await assertRenames(
      '''
void log({Object? error, StackTrace? stackTrace}) {}

void f() {
  try {} catch (/*[0*/e/*0]*/, /*[1*/st/*1]*/) {
    log(error: e, stackTrace: st);
  }
}
''',
      '''
void log({Object? error, StackTrace? stackTrace}) {}

void f() {
  try {} catch (error, stackTrace) {
    log(error: error, stackTrace: stackTrace);
  }
}
''',
    );
  }
}
