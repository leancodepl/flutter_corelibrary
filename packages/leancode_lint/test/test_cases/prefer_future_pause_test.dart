import 'package:analysis_server_plugin/src/correction/fix_generators.dart';
import 'package:analyzer/src/lint/registry.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/utilities/utilities.dart';
import 'package:leancode_lint/src/lints/prefer_future_pause.dart';
import 'package:leancode_lint/src/lints/prefer_pump_event_queue.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../assert_fixes.dart';
import '../mock_libraries.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferFuturePauseTest);
  });
}

@reflectiveTest
class PreferFuturePauseTest() extends AnalysisRuleTest with MockFuturePause {
  @override
  void setUp() {
    rule = PreferFuturePause();

    super.setUp();
    registeredFixGenerators.registerFixForLint(
      PreferFuturePause.code,
      ReplaceWithFuturePause.new,
    );
  }

  @override
  Future<void> tearDown() async {
    registeredFixGenerators.lintProducers.remove(PreferFuturePause.code);
    await super.tearDown();
  }

  void _enablePreferPumpEventQueue() {
    final other = PreferPumpEventQueue();
    Registry.ruleRegistry.registerLintRule(other);
    newAnalysisOptionsYamlFile(
      testPackageRootPath,
      analysisOptionsContent(rules: [rule.name, other.name]),
    );
  }

  Future<void> _assertFixes(String content, String fixed) => assertFixes(
    content,
    code: PreferFuturePause.code,
    fixKind: ReplaceWithFuturePause.kind,
    fixed: fixed,
  );

  Future<void> test_delay_without_computation() async {
    await _assertFixes(
      '''
Future<void> f(Duration duration) async {
  await /*[0*/Future<void>.delayed(const Duration(seconds: 1))/*0]*/;
  await /*[1*/Future.delayed(duration)/*1]*/;
  await /*[2*/Future<dynamic>.delayed(duration,)/*2]*/;
  await /*[3*/Future<Object?>.delayed(duration)/*3]*/;
  await /*[4*/new Future<void>.delayed(duration)/*4]*/;
}
''',
      '''
Future<void> f(Duration duration) async {
  await Future.pause(const Duration(seconds: 1));
  await Future.pause(duration);
  await Future.pause(duration,);
  await Future.pause(duration);
  await Future.pause(duration);
}
''',
    );
  }

  Future<void> test_null_computation() async {
    await _assertFixes(
      '''
Future<void> f(Duration duration) => [!Future.delayed(duration, null)!];
''',
      '''
Future<void> f(Duration duration) => Future.pause(duration);
''',
    );
  }

  Future<void> test_zero_duration() async {
    await _assertFixes(
      '''
Future<void> f() async {
  await /*[0*/Future<void>.delayed(Duration.zero)/*0]*/;
  await /*[1*/Future<void>.delayed(const Duration(), null)/*1]*/;
  await /*[2*/Future<void>.delayed(.zero)/*2]*/;
}
''',
      '''
Future<void> f() async {
  await Future.pause();
  await Future.pause();
  await Future.pause();
}
''',
    );
  }

  Future<void> test_dot_shorthand() async {
    await _assertFixes(
      '''
Future<void> f(Duration duration) => [!.delayed(duration)!];
''',
      '''
Future<void> f(Duration duration) => .pause(duration);
''',
    );
  }

  Future<void> test_import_prefix() async {
    await _assertFixes(
      '''
import 'dart:async' as async;

async.Future<void> f(Duration d) => [!async.Future<void>.delayed(d)!];
''',
      '''
import 'dart:async' as async;

async.Future<void> f(Duration d) => async.Future.pause(d);
''',
    );
  }

  Future<void> test_computation_ignored() async {
    await assertNoDiagnostics('''
Future<void> f(Duration duration, void Function()? callback) async {
  await Future<void>.delayed(duration, () {});
  await Future.delayed(duration, () => 1);
  await Future<void>.delayed(duration, callback);
}
''');
  }

  // `Future.pause` returns a `Future<void>`, which is not assignable to these.
  Future<void> test_future_of_other_types_ignored() async {
    await assertNoDiagnostics('''
Future<int?> f(Duration duration) => Future.delayed(duration);

final future = Future<Null>.delayed(const Duration(seconds: 1));
''');
  }

  // `Future.pause` completes with `void`, which can't be used.
  Future<void> test_result_that_may_be_used_ignored() async {
    await assertNoDiagnostics('''
Future<int> load() async => 1;

Future<Object?> f(Duration duration) async {
  final results = await Future.wait([load(), Future.delayed(duration)]);
  print(results[0]);
  print(await Future.delayed(duration));
  return await Future<Object?>.delayed(duration);
}
''');
  }

  Future<void> test_void_result_and_discarded_result() async {
    await _assertFixes(
      '''
Future<void> load() async {}

void f(Duration duration) async {
  /*[0*/Future.delayed(duration)/*0]*/;
  await Future.wait([load(), /*[1*/Future<void>.delayed(duration)/*1]*/]);
  final future = /*[2*/Future<void>.delayed(duration)/*2]*/;
  await future;
}
''',
      '''
Future<void> load() async {}

void f(Duration duration) async {
  Future.pause(duration);
  await Future.wait([load(), Future.pause(duration)]);
  final future = Future.pause(duration);
  await future;
}
''',
    );
  }

  Future<void> test_other_delayed_and_pause_ignored() async {
    await assertNoDiagnostics('''
class Job<T> {
  Job.delayed(Duration duration);
}

final job = Job<void>.delayed(const Duration(seconds: 1));

Future<void> f(Duration duration) => Future.pause(duration);
''');
  }

  Future<void> test_language_version_without_future_pause_ignored() async {
    await assertNoDiagnostics('''
// @dart = 3.12

Future<void> f(Duration duration) => Future.delayed(duration);
''');
  }

  Future<void> test_zero_duration_in_test_directory() async {
    final file = newFile('$testPackageTestPath/a_test.dart', '''
Future<void> f() => Future.delayed(Duration.zero);
''');

    await assertDiagnosticsInFile(file.path, [lint(20, 29)]);
  }

  Future<void>
  test_zero_duration_in_test_directory_with_prefer_pump_event_queue() async {
    _enablePreferPumpEventQueue();
    const content = '''
void test(Object? description, dynamic Function() body) {}

void main() {
  test('', () => Future<void>.delayed(Duration.zero));
}

Future<void> fakeLoad() => Future.delayed(Duration.zero);
''';
    final file = newFile('$testPackageTestPath/a_test.dart', content);

    await assertDiagnosticsInFile(file.path, [
      lint(
        content.indexOf('Future<void>.delayed'),
        35,
        name: PreferPumpEventQueue.code.lowerCaseName,
      ),
      lint(content.indexOf('Future.delayed'), 29),
    ]);
  }

  Future<void>
  test_zero_duration_outside_of_test_directory_with_prefer_pump_event_queue() async {
    _enablePreferPumpEventQueue();
    await assertDiagnostics(
      '''
Future<void> f() => Future.delayed(Duration.zero);
''',
      [lint(20, 29)],
    );
  }

  Future<void> test_other_duration_in_test_directory() async {
    final file = newFile('$testPackageTestPath/a_test.dart', '''
Future<void> f() => Future.delayed(const Duration(seconds: 1));
''');

    await assertDiagnosticsInFile(file.path, [lint(20, 42)]);
  }
}
