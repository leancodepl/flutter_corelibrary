/*
 * AI-Provenance:
 *   model: unknown
 *   harness: Claude Code
 */

import 'package:analysis_server_plugin/src/correction/fix_generators.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:leancode_lint/src/lints/prefer_pump_event_queue.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../assert_fixes.dart';
import '../mock_libraries.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferPumpEventQueueTest);
  });
}

@reflectiveTest
class PreferPumpEventQueueTest() extends AnalysisRuleTest with MockFuturePause {
  @override
  String get testFilePath => '$testPackageTestPath/a_test.dart';

  @override
  void setUp() {
    rule = PreferPumpEventQueue();

    const content = '''
void test(Object? description, dynamic Function() body) {}

Future pumpEventQueue({int times = 20}) => throw 0;
''';
    newPackage('test').addFile('lib/test.dart', content);
    newPackage('flutter_test').addFile('lib/flutter_test.dart', content);

    super.setUp();
    registeredFixGenerators.registerFixForLint(
      PreferPumpEventQueue.code,
      ReplaceWithPumpEventQueue.new,
    );
  }

  @override
  Future<void> tearDown() async {
    registeredFixGenerators.lintProducers.remove(PreferPumpEventQueue.code);
    await super.tearDown();
  }

  void _addDevDependency(String name) {
    newPubspecYamlFile(testPackageRootPath, '''
name: test
dev_dependencies:
  $name: any
''');
  }

  Future<void> _assertFixes(String content, String fixed) => assertFixes(
    content,
    code: PreferPumpEventQueue.code,
    fixKind: ReplaceWithPumpEventQueue.kind,
    fixed: fixed,
  );

  Future<void> test_zero_duration_delay() async {
    await _assertFixes(
      '''
import 'package:test/test.dart';

void main() => test('', f);

Future<void> f() async {
  await /*[0*/Future<void>.delayed(Duration.zero)/*0]*/;
  await /*[1*/Future.delayed(const Duration())/*1]*/;
  await /*[2*/Future.delayed(Duration(seconds: 0, minutes: 0))/*2]*/;
  await /*[3*/Future<void>.delayed(.zero, null)/*3]*/;
  await /*[4*/Future<void>.delayed(.new(seconds: 0))/*4]*/;
}

Future<void> g() => /*[5*/.delayed(Duration.zero)/*5]*/;
''',
      '''
import 'package:test/test.dart';

void main() => test('', f);

Future<void> f() async {
  await pumpEventQueue();
  await pumpEventQueue();
  await pumpEventQueue();
  await pumpEventQueue();
  await pumpEventQueue();
}

Future<void> g() => pumpEventQueue();
''',
    );
  }

  Future<void> test_zero_duration_pause() async {
    await _assertFixes(
      '''
import 'package:test/test.dart';

void main() => test('', f);

Future<void> f() async {
  await /*[0*/Future.pause()/*0]*/;
  await /*[1*/Future.pause(Duration.zero)/*1]*/;
}

Future<void> g() => /*[2*/.pause()/*2]*/;
''',
      '''
import 'package:test/test.dart';

void main() => test('', f);

Future<void> f() async {
  await pumpEventQueue();
  await pumpEventQueue();
}

Future<void> g() => pumpEventQueue();
''',
    );
  }

  Future<void> test_fix_imports_test() async {
    _addDevDependency('test');
    await _assertFixes(
      '''
Future<void> f() => [!Future.pause()!];
''',
      '''
import 'package:test/test.dart';

Future<void> f() => pumpEventQueue();
''',
    );
  }

  Future<void> test_fix_imports_flutter_test() async {
    _addDevDependency('flutter_test');
    await _assertFixes(
      '''
Future<void> f() => [!Future.pause()!];
''',
      '''
import 'package:flutter_test/flutter_test.dart';

Future<void> f() => pumpEventQueue();
''',
    );
  }

  Future<void> test_other_durations_ignored() async {
    await assertNoDiagnostics('''
Future<void> f(Duration duration) async {
  await Future<void>.delayed(const Duration(milliseconds: 1));
  await Future<void>.delayed(duration);
  await Future.pause(const Duration(seconds: 0, milliseconds: 1));
  await Future.pause(duration);
}
''');
  }

  Future<void> test_computation_ignored() async {
    await assertNoDiagnostics('''
Future<void> f() => Future.delayed(Duration.zero, () {});
''');
  }

  Future<void> test_other_pause_and_zero_ignored() async {
    await assertNoDiagnostics('''
abstract final class Durations {
  static const zero = Duration(seconds: 1);
}

class Player {
  Future<void> pause() async {}
}

Future<void> f(Player player) async {
  await player.pause();
  await Future<void>.delayed(Durations.zero);
}
''');
  }

  Future<void> test_patrol_test_directory() async {
    final file = newFile('$testPackageRootPath/patrol_test/a_test.dart', '''
Future<void> f() => Future.delayed(Duration.zero);
''');

    await assertDiagnosticsInFile(file.path, [lint(20, 29)]);
  }

  Future<void> test_directory_with_patrol_test_prefix_ignored() async {
    final file = newFile('$testPackageRootPath/patrol_test_utils/a.dart', '''
Future<void> f() => Future.delayed(Duration.zero);
''');

    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_outside_of_test_directory_ignored() async {
    final file = newFile('$testPackageLibPath/a.dart', '''
Future<void> f() async {
  await Future<void>.delayed(Duration.zero);
  await Future.pause();
}
''');

    await assertNoDiagnosticsInFile(file.path);
  }
}
