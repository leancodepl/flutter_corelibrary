import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/src/test_utilities/test_code_format.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/src/analysis_rule/pub_package_resolution.dart';
import 'package:leancode_lint/src/assists/convert_iterable_map_to_collection_for.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ConvertIterableMapToCollectionForTest);
  });
}

@reflectiveTest
class ConvertIterableMapToCollectionForTest() extends PubPackageResolutionTest {
  Future<void> test_toList() async {
    await assertAssist(
      'List<int> f(List<int> xs) => xs.^map((e) => e * 2).toList();',
      'List<int> f(List<int> xs) => [for (final e in xs) e * 2];',
    );
  }

  Future<void> test_toSet() async {
    await assertAssist(
      'Set<int> f(List<int> xs) => xs.^map((e) => e * 2).toSet();',
      'Set<int> f(List<int> xs) => {for (final e in xs) e * 2};',
    );
  }

  Future<void> test_blockBodyWithSingleReturn() async {
    await assertAssist(
      'List<int> f(List<int> xs) => xs.^map((e) { return e * 2; }).toList();',
      'List<int> f(List<int> xs) => [for (final e in xs) e * 2];',
    );
  }

  Future<void> test_typeParameterBoundedByIterable() async {
    await assertAssist(
      'List<int> f<T extends Iterable<int>>(T xs) => xs.^map((e) => e).toList();',
      'List<int> f<T extends Iterable<int>>(T xs) => [for (final e in xs) e];',
    );
  }

  Future<void> test_nullableIterable() async {
    await assertNoAssist(
      'List<int>? f(List<int>? xs) => xs?.^map((e) => e * 2).toList();',
    );
  }

  Future<void> test_nullShortedIterable() async {
    await assertNoAssist('''
class A {
  final List<int> xs = [];
}

List<int>? f(A? a) => a?.xs.^map((e) => e * 2).toList();
''');
  }

  Future<void> test_nullShortedThroughNullCheck() async {
    await assertNoAssist('''
class A {
  final List<int>? xs = [];
}

List<int>? f(A? a) => a?.xs!.^map((e) => e * 2).toList();
''');
  }

  Future<void> test_nonIterable() async {
    await assertNoAssist('''
class Box {
  Box map(Box Function(Box) f) => f(this);
}

Box f(Box box) => box.^map((b) => b);
''');
  }

  Future<void> test_multipleStatements() async {
    await assertNoAssist('''
List<int> f(List<int> xs) => xs.^map((e) {
  final doubled = e * 2;
  return doubled;
}).toList();
''');
  }

  /// Applies the assist at the `^` in [content] and expects [expected].
  // TODO: replace with a first-party solution
  // See https://github.com/dart-lang/sdk/issues/61785
  Future<void> assertAssist(String content, String expected) async {
    final (code, edits) = await _computeEdits(content);
    expect(edits, isNotEmpty, reason: 'The assist was not offered.');
    expect(SourceEdit.applySequence(code.code, edits), expected);
  }

  /// Expects the assist not to be offered at the `^` in [content].
  Future<void> assertNoAssist(String content) async {
    final (_, edits) = await _computeEdits(content);
    expect(edits, isEmpty);
  }

  Future<(TestCode, List<SourceEdit>)> _computeEdits(String content) async {
    final code = TestCode.parse(content);
    final file = newFile(testFilePath, code.code);
    final unit = await resolveFile(file.path);
    final library = await unit.session.getResolvedLibrary(
      file.path,
    ) as ResolvedLibraryResult;
    final producer = ConvertIterableMapToCollectionFor(
      context: .createResolved(
        libraryResult: library,
        unitResult: unit,
        selectionOffset: code.position.offset,
      ),
    );

    final builder = ChangeBuilder(session: unit.session);
    await producer.compute(builder);
    return (
      code,
      [for (final fileEdit in builder.sourceChange.edits) ...fileEdit.edits],
    );
  }
}
