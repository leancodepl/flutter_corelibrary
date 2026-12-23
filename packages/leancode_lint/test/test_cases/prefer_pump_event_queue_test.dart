import 'package:analysis_server_plugin/src/correction/fix_generators.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:leancode_lint/src/lints/prefer_pump_event_queue.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../assert_fixes.dart';
import '../assert_ranges.dart';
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
    newPackage('flutter_test').addFile('lib/flutter_test.dart', '''
$content
class WidgetTester {
  Future<T?> runAsync<T>(Future<T> Function() callback) => throw 0;
}

void testWidgets(
  String description,
  Future<void> Function(WidgetTester tester) callback,
) {}
''');
    // These don't export `pumpEventQueue`.
    newPackage('patrol').addFile('lib/patrol.dart', '''
void patrolTest(String description, Future<void> Function() callback) {}
''');
    newPackage('bloc_test').addFile('lib/bloc_test.dart', '''
void blocTest(
  String description, {
  required Object Function() build,
  dynamic Function()? act,
}) {}
''');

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

void main() {
  test('', () async {
    await /*[0*/Future<void>.delayed(Duration.zero)/*0]*/;
    await /*[1*/Future.delayed(const Duration())/*1]*/;
    await /*[2*/Future.delayed(Duration(seconds: 0, minutes: 0))/*2]*/;
    await /*[3*/Future<void>.delayed(.zero, null)/*3]*/;
    await /*[4*/Future<void>.delayed(.new(seconds: 0))/*4]*/;
    final Future<void> future = /*[5*/.delayed(Duration.zero)/*5]*/;
    await future;
  });
}
''',
      '''
import 'package:test/test.dart';

void main() {
  test('', () async {
    await pumpEventQueue();
    await pumpEventQueue();
    await pumpEventQueue();
    await pumpEventQueue();
    await pumpEventQueue();
    final Future<void> future = pumpEventQueue();
    await future;
  });
}
''',
    );
  }

  Future<void> test_zero_duration_pause() async {
    await _assertFixes(
      '''
import 'package:test/test.dart';

void main() {
  test('', () async {
    await /*[0*/Future.pause()/*0]*/;
    await /*[1*/Future.pause(Duration.zero)/*1]*/;
    final Future<void> future = /*[2*/.pause()/*2]*/;
    await future;
  });
}
''',
      '''
import 'package:test/test.dart';

void main() {
  test('', () async {
    await pumpEventQueue();
    await pumpEventQueue();
    final Future<void> future = pumpEventQueue();
    await future;
  });
}
''',
    );
  }

  Future<void> test_other_test_callbacks() async {
    await assertDiagnosticsInRanges('''
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('', () => /*[0*/Future.pause()/*0]*/);
  testWidgets('', (tester) async {
    if (1 > 0) {
      await /*[1*/Future.pause()/*1]*/;
    }
    await tester.runAsync(() => /*[2*/Future.pause()/*2]*/);
  });
  blocTest('', build: () => 1, act: () => /*[3*/Future.pause()/*3]*/);
}
''');
  }

  Future<void> test_simulated_work_ignored() async {
    await assertNoDiagnostics('''
import 'package:test/test.dart';

class FakeRepository {
  Future<int> load() async {
    await Future<void>.delayed(Duration.zero);
    return 1;
  }
}

class Stub {
  void thenAnswer(Future<int> Function() answer) {}
}

Future<void> helper() => Future.pause();

void main() {
  test('', () async {
    Stub().thenAnswer(() async {
      await Future<void>.delayed(Duration.zero);
      return 1;
    });
    Future<void> load() => Future.pause();
    await load();
    await helper();
    await FakeRepository().load();
  });
}
''');
  }

  Future<void> test_fix_imports_test() async {
    _addDevDependency('test');
    await _assertFixes(
      '''
import 'package:bloc_test/bloc_test.dart';

void main() {
  blocTest('', build: () => 1, act: () => [!Future.pause()!]);
}
''',
      '''
import 'package:bloc_test/bloc_test.dart';
import 'package:test/test.dart';

void main() {
  blocTest('', build: () => 1, act: () => pumpEventQueue());
}
''',
    );
  }

  Future<void> test_fix_imports_flutter_test() async {
    _addDevDependency('flutter_test');
    await _assertFixes(
      '''
import 'package:patrol/patrol.dart';

void main() {
  patrolTest('', () => [!Future.pause()!]);
}
''',
      '''
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

void main() {
  patrolTest('', () => pumpEventQueue());
}
''',
    );
  }

  Future<void> test_fix_uses_import_prefix() async {
    _addDevDependency('test');
    await _assertFixes(
      '''
import 'package:test/test.dart' as t;

void main() {
  t.test('', () async {
    await [!Future.pause()!];
  });
}
''',
      '''
import 'package:test/test.dart' as t;

void main() {
  t.test('', () async {
    await t.pumpEventQueue();
  });
}
''',
    );
  }

  Future<void> test_fix_with_prefix_that_hides_pump_event_queue() async {
    _addDevDependency('test');
    await _assertFixes(
      '''
import 'package:test/test.dart' as t show test;

void main() {
  t.test('', () async {
    await [!Future.pause()!];
  });
}
''',
      '''
import 'package:test/test.dart' as t show test;
import 'package:test/test.dart';

void main() {
  t.test('', () async {
    await pumpEventQueue();
  });
}
''',
    );
  }

  Future<void> test_other_durations_ignored() async {
    await assertNoDiagnostics('''
import 'package:test/test.dart';

void main() {
  test('', () async {
    final duration = Duration.zero;
    await Future<void>.delayed(const Duration(milliseconds: 1));
    await Future<void>.delayed(duration);
    await Future.pause(const Duration(seconds: 0, milliseconds: 1));
    await Future.pause(duration);
  });
}
''');
  }

  Future<void> test_computation_ignored() async {
    await assertNoDiagnostics('''
import 'package:test/test.dart';

void main() {
  test('', () async {
    await Future<void>.delayed(Duration.zero, () {});
  });
}
''');
  }

  Future<void> test_other_pause_and_zero_ignored() async {
    await assertNoDiagnostics('''
import 'package:test/test.dart';

abstract final class Durations {
  static const zero = Duration(seconds: 1);
}

class Player {
  Future<void> pause() async {}
}

void main() {
  test('', () async {
    await Player().pause();
    await Future<void>.delayed(Durations.zero);
  });
}
''');
  }

  Future<void> test_patrol_test_directory() async {
    final file = newFile('$testPackageRootPath/patrol_test/a_test.dart', '''
import 'package:test/test.dart';

void main() {
  test('', () async {
    await Future<void>.delayed(Duration.zero);
  });
}
''');

    await assertDiagnosticsInFile(file.path, [lint(80, 35)]);
  }

  Future<void> test_directory_with_patrol_test_prefix_ignored() async {
    final file = newFile('$testPackageRootPath/patrol_test_utils/a.dart', '''
import 'package:test/test.dart';

void main() {
  test('', () async {
    await Future<void>.delayed(Duration.zero);
  });
}
''');

    await assertNoDiagnosticsInFile(file.path);
  }

  Future<void> test_outside_of_test_directory_ignored() async {
    final file = newFile('$testPackageLibPath/a.dart', '''
import 'package:test/test.dart';

void main() {
  test('', () async {
    await Future<void>.delayed(Duration.zero);
  });
}
''');

    await assertNoDiagnosticsInFile(file.path);
  }
}
