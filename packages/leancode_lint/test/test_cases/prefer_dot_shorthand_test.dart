import 'package:analysis_server_plugin/src/correction/fix_generators.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:leancode_lint/config.dart';
import 'package:leancode_lint/src/lints/prefer_dot_shorthand.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../assert_fixes.dart';
import '../assert_ranges.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferDotShorthandTest);
    defineReflectiveTests(PreferDotShorthandWithoutUnnamedConstructorsTest);
    defineReflectiveTests(PreferDotShorthandWithoutNamedConstructorsTest);
    defineReflectiveTests(PreferDotShorthandWithoutStaticMembersTest);
    defineReflectiveTests(PreferDotShorthandWithoutEnumValuesTest);
  });
}

const _style = '''
enum Style { plain, bold }
''';

// Declarations with one member of each kind that the rule can report.
const _kinds = '''
enum Style { plain, bold }
class Key {
  const Key(this.a);
  const Key.named(this.a);
  final int a;
  static const zero = Key(0);
}
''';

// Declarations for the tests that need more than an enum.
const _types = '''
enum Style {
  plain,
  bold;

  static Style? maybe;
  static Future<Style> load() async => plain;
}
class Key {
  const Key(this.a);
  const Key.named(this.a);
  final int a;
  static const zero = Key(0);
  static const Key? none = null;
  Key operator +(Key other) => this;
  bool operator <(Key other) => a < other.a;
  Key abs() => this;
  Key? get maybe => this;
}
class Box<T> {
  Box(this.value);
  final T value;
  Box<T> self() => this;
}
T same<T>(T value) => value;
''';

abstract class _PreferDotShorthandTestBase(
  final PreferDotShorthandConfig config,
) extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = PreferDotShorthand(config: config);
    super.setUp();
    registeredFixGenerators.registerFixForLint(
      PreferDotShorthand.code,
      ReplaceWithDotShorthand.new,
    );
  }

  @override
  Future<void> tearDown() async {
    registeredFixGenerators.lintProducers.remove(PreferDotShorthand.code);
    await super.tearDown();
  }
}

@reflectiveTest
class PreferDotShorthandTest() extends _PreferDotShorthandTestBase {
  this : super(const .new());

  /// Asserts the `prefer_dot_shorthand` diagnostics marked in [content], and
  /// that applying all offered fixes results in [fixed].
  ///
  /// Also asserts that [fixed] has no diagnostics, so every shorthand is
  /// valid, that each shorthand resolves to the same member and type as the
  /// code it replaced, and that no unreported member could be written as a
  /// shorthand (see [_missedShorthands]).
  Future<void> assertShorthands(String content, {required String fixed}) async {
    await assertFixes(
      content,
      code: PreferDotShorthand.code,
      fixKind: ReplaceWithDotShorthand.kind,
      fixed: fixed,
    );
    final reported = {
      for (final diagnostic in result.diagnostics)
        if (diagnostic.diagnosticCode == PreferDotShorthand.code)
          (diagnostic.offset, diagnostic.length),
    };
    final resolutions = _resolutionsIn(result.unit, reported);
    final missed = await _missedShorthands(reported);
    _markTestFileChanged();
    await assertNoDiagnostics(fixed);
    expect(_resolutionsIn(result.unit, const {}), resolutions);
    expect(missed, isEmpty, reason: 'These could be dot shorthands.');
  }

  /// Asserts that nothing is reported in [content] and that no member in it
  /// could be written as a shorthand (see [_missedShorthands]).
  Future<void> assertNoShorthands(String content) async {
    await assertNoDiagnostics(content);
    expect(
      await _missedShorthands(const {}),
      isEmpty,
      reason: 'These could be dot shorthands.',
    );
  }

  /// Returns the members written with their type name in the last resolved
  /// code, except those in [reported] and in annotations, that would resolve
  /// to the same member and type if written as a shorthand. Each one is
  /// replaced with a shorthand and the code is resolved again.
  Future<List<String>> _missedShorthands(Set<(int, int)> reported) async {
    final code = result.content;
    final candidates = [
      for (final node in _expressionsIn(result.unit))
        if (qualifiedMemberOf(node) case final qualified?
            when !reported.contains((node.offset, node.length)) &&
                node.thisOrAncestorOfType<Annotation>() == null)
          (node: node, qualified: qualified, resolution: _resolutionOf(node)),
    ];
    final missed = <String>[];
    for (final (:node, :qualified, :resolution) in candidates) {
      testFile.writeAsStringSync(
        code.replaceRange(
          qualified.typeRange.offset,
          qualified.typeRange.end,
          qualified.replacement,
        ),
      );
      _markTestFileChanged();
      final shorthandResult = await resolveFile(testFile.path);
      if (shorthandResult.diagnostics.any(
        (diagnostic) => diagnostic.severity == Severity.error,
      )) {
        continue;
      }
      final shorthand = _expressionsIn(shorthandResult.unit)
          .where((expression) => expression.offset == node.offset)
          .where(_isShorthand)
          .firstOrNull;
      if (shorthand != null && _resolutionOf(shorthand) == resolution) {
        missed.add(node.toSource());
      }
    }
    return missed;
  }

  /// Makes the next resolution read the test file again: writing it does
  /// not tell the analysis driver.
  void _markTestFileChanged() =>
      contextFor2(testFile).changeFile(testFile.path);

  Future<void> test_argument() async {
    await assertShorthands(
      '''
${_style}void use(Style style) {}
void f() => use([!Style.plain!]);
''',
      fixed:
          '''
${_style}void use(Style style) {}
void f() => use(.plain);
''',
    );
  }

  Future<void> test_namedArgument() async {
    await assertShorthands(
      '''
${_style}void use({required Style style}) {}
void f() => use(style: [!Style.plain!]);
''',
      fixed:
          '''
${_style}void use({required Style style}) {}
void f() => use(style: .plain);
''',
    );
  }

  Future<void> test_constructorInitializerArguments() async {
    await assertShorthands(
      '''
${_style}class Base {
  Base(Style style, {Style? other});
  Base.redirect() : this(/*[0*/Style.plain/*0]*/);
}
class Sub extends Base {
  Sub() : super(/*[1*/Style.plain/*1]*/, other: /*[2*/Style.bold/*2]*/);
}
class Primary() extends Base {
  this : super(/*[3*/Style.bold/*3]*/);
}
class GenericBase<T> {
  GenericBase(T value);
  GenericBase.redirect(T value) : this(value);
}
class GenericSub extends GenericBase<Style> {
  GenericSub() : super(/*[4*/Style.plain/*4]*/);
}
''',
      fixed:
          '''
${_style}class Base {
  Base(Style style, {Style? other});
  Base.redirect() : this(.plain);
}
class Sub extends Base {
  Sub() : super(.plain, other: .bold);
}
class Primary() extends Base {
  this : super(.bold);
}
class GenericBase<T> {
  GenericBase(T value);
  GenericBase.redirect(T value) : this(value);
}
class GenericSub extends GenericBase<Style> {
  GenericSub() : super(.plain);
}
''',
    );
  }

  Future<void> test_enumValueArguments() async {
    await assertShorthands(
      '''
${_style}enum Option {
  a(/*[0*/Style.plain/*0]*/),
  b.named(style: /*[1*/Style.bold/*1]*/);

  const Option(this.style);
  const Option.named({required this.style});
  final Style style;
}
''',
      fixed:
          '''
${_style}enum Option {
  a(.plain),
  b.named(style: .bold);

  const Option(this.style);
  const Option.named({required this.style});
  final Style style;
}
''',
    );
  }

  Future<void> test_indexOperators() async {
    await assertShorthands(
      '''
${_style}class Styles {
  int operator [](Style style) => 0;
  void operator []=(Style style, Style value) {}
}
void f(Styles styles, Map<Style, int> map) {
  styles[/*[0*/Style.plain/*0]*/] = /*[1*/Style.bold/*1]*/;
  final a = styles[/*[2*/Style.bold/*2]*/];
  map[/*[3*/Style.plain/*3]*/] = 1;
  final b = map[Style.bold];
}
''',
      fixed:
          '''
${_style}class Styles {
  int operator [](Style style) => 0;
  void operator []=(Style style, Style value) {}
}
void f(Styles styles, Map<Style, int> map) {
  styles[.plain] = .bold;
  final a = styles[.bold];
  map[.plain] = 1;
  final b = map[Style.bold];
}
''',
    );
  }

  Future<void> test_callbackArguments() async {
    await assertShorthands(
      '''
${_style}class Holder {
  Holder(this.onChanged);
  final void Function(Style) onChanged;
}
class Callbacks<T> {
  Callbacks(this.callback);
  final void Function(T) callback;
}
void f(
  Holder holder,
  void Function(Style style) callback,
  Callbacks<Style> callbacks,
) {
  holder.onChanged(/*[0*/Style.plain/*0]*/);
  callback(/*[1*/Style.bold/*1]*/);
  callbacks.callback(/*[2*/Style.plain/*2]*/);
}
''',
      fixed:
          '''
${_style}class Holder {
  Holder(this.onChanged);
  final void Function(Style) onChanged;
}
class Callbacks<T> {
  Callbacks(this.callback);
  final void Function(T) callback;
}
void f(
  Holder holder,
  void Function(Style style) callback,
  Callbacks<Style> callbacks,
) {
  holder.onChanged(.plain);
  callback(.bold);
  callbacks.callback(.plain);
}
''',
    );
  }

  Future<void> test_typedVariable() async {
    await assertShorthands(
      '''
${_style}void f() {
  Style style = /*[0*/Style.plain/*0]*/;
  style = /*[1*/Style.bold/*1]*/;
}
''',
      fixed:
          '''
${_style}void f() {
  Style style = .plain;
  style = .bold;
}
''',
    );
  }

  Future<void> test_fieldsAndTopLevelVariables() async {
    await assertShorthands(
      '''
${_style}const Style a = /*[0*/Style.plain/*0]*/;
class Holder {
  static const Style b = /*[1*/Style.bold/*1]*/;
  Style c = /*[2*/Style.plain/*2]*/;
  late final Style d = /*[3*/Style.bold/*3]*/;
}
''',
      fixed:
          '''
${_style}const Style a = .plain;
class Holder {
  static const Style b = .bold;
  Style c = .plain;
  late final Style d = .bold;
}
''',
    );
  }

  Future<void> test_overridingFieldWithoutType() async {
    await assertShorthands(
      '''
${_style}abstract class Base {
  Style get style;
  Style? other;
}
class Impl extends Base {
  @override
  final style = /*[0*/Style.plain/*0]*/;
  @override
  var other = /*[1*/Style.bold/*1]*/;
  final untyped = Style.plain;
}
''',
      fixed:
          '''
${_style}abstract class Base {
  Style get style;
  Style? other;
}
class Impl extends Base {
  @override
  final style = .plain;
  @override
  var other = .bold;
  final untyped = Style.plain;
}
''',
    );
  }

  Future<void> test_constructorFieldInitializer() async {
    await assertShorthands(
      '''
${_style}class Holder {
  Holder() : style = /*[0*/Style.plain/*0]*/, other = /*[1*/Style.bold/*1]*/;
  final Style style;
  final Style? other;
}
''',
      fixed:
          '''
${_style}class Holder {
  Holder() : style = .plain, other = .bold;
  final Style style;
  final Style? other;
}
''',
    );
  }

  Future<void> test_defaultValues() async {
    await assertShorthands(
      '''
${_style}void f({Style style = /*[0*/Style.plain/*0]*/}) {}
void g([Style style = /*[1*/Style.bold/*1]*/]) {}
class Base {
  Base({this.style = /*[2*/Style.plain/*2]*/});
  final Style style;
  void method({Style style = /*[3*/Style.bold/*3]*/}) {}
}
class Sub extends Base {
  Sub({super.style = /*[4*/Style.bold/*4]*/});
  @override
  void method({style = /*[5*/Style.plain/*5]*/}) {}
}
''',
      fixed:
          '''
${_style}void f({Style style = .plain}) {}
void g([Style style = .bold]) {}
class Base {
  Base({this.style = .plain});
  final Style style;
  void method({Style style = .bold}) {}
}
class Sub extends Base {
  Sub({super.style = .bold});
  @override
  void method({style = .plain}) {}
}
''',
    );
  }

  Future<void> test_assignments() async {
    await assertShorthands(
      '''
${_types}class Holder {
  Style style = /*[0*/Style.plain/*0]*/;
  Key? key;
}
void f(Holder holder, Key key) {
  key += /*[1*/Key.zero/*1]*/;
  holder.style = /*[2*/Style.bold/*2]*/;
  holder.key ??= /*[3*/Key.named(1)/*3]*/;
  holder..style = /*[4*/Style.plain/*4]*/;
}
''',
      fixed:
          '''
${_types}class Holder {
  Style style = .plain;
  Key? key;
}
void f(Holder holder, Key key) {
  key += .zero;
  holder.style = .bold;
  holder.key ??= .named(1);
  holder..style = .plain;
}
''',
    );
  }

  Future<void> test_patternDeclarationsAndAssignments() async {
    await assertShorthands(
      '''
${_types}void f() {
  final (Style a, Key b) = (/*[0*/Style.plain/*0]*/, /*[1*/Key.zero/*1]*/);
  final (style: Style c, :d) = (style: /*[2*/Style.bold/*2]*/, d: 1);
  var ((Style e, _), f) = ((/*[3*/Style.plain/*3]*/, 1), 2);
  final (Style g) = /*[4*/Style.bold/*4]*/;
  final Key(a: h) = /*[5*/Key.named(1)/*5]*/;
  final <Style>[i] = [/*[6*/Style.plain/*6]*/];
  final (Style _, j) = (/*[7*/Style.bold/*7]*/, Style.plain);
  Style k;
  Key l;
  (k, l) = (/*[8*/Style.plain/*8]*/, /*[9*/Key(2)/*9]*/);
}
''',
      fixed:
          '''
${_types}void f() {
  final (Style a, Key b) = (.plain, .zero);
  final (style: Style c, :d) = (style: .bold, d: 1);
  var ((Style e, _), f) = ((.plain, 1), 2);
  final (Style g) = .bold;
  final Key(a: h) = .named(1);
  final <Style>[i] = [.plain];
  final (Style _, j) = (.bold, Style.plain);
  Style k;
  Key l;
  (k, l) = (.plain, .new(2));
}
''',
    );
  }

  Future<void> test_returns() async {
    await assertShorthands(
      '''
${_style}Style f() => /*[0*/Style.plain/*0]*/;
Style g() {
  return /*[1*/Style.bold/*1]*/;
}
Style? h() => /*[2*/Style.plain/*2]*/;
Future<Style> i() async => /*[3*/Style.bold/*3]*/;
''',
      fixed:
          '''
${_style}Style f() => .plain;
Style g() {
  return .bold;
}
Style? h() => .plain;
Future<Style> i() async => .bold;
''',
    );
  }

  Future<void> test_returnsOfMembersAndLocalFunctions() async {
    await assertShorthands(
      '''
import 'dart:async';

${_style}Style get topLevel => /*[0*/Style.plain/*0]*/;
FutureOr<Style> futureOr() => /*[1*/Style.bold/*1]*/;
Future<Style> asyncBlock() async {
  return /*[2*/Style.plain/*2]*/;
}
class Base {
  Style get style => /*[3*/Style.bold/*3]*/;
  Style method() {
    return /*[4*/Style.plain/*4]*/;
  }
  Style operator -() => /*[5*/Style.bold/*5]*/;
}
class Sub extends Base {
  @override
  get style => /*[6*/Style.plain/*6]*/;
  @override
  method() => /*[7*/Style.bold/*7]*/;
}
void f() {
  Style typed() => /*[8*/Style.plain/*8]*/;
  untyped() => Style.bold;
}
''',
      fixed:
          '''
import 'dart:async';

${_style}Style get topLevel => .plain;
FutureOr<Style> futureOr() => .bold;
Future<Style> asyncBlock() async {
  return .plain;
}
class Base {
  Style get style => .bold;
  Style method() {
    return .plain;
  }
  Style operator -() => .bold;
}
class Sub extends Base {
  @override
  get style => .plain;
  @override
  method() => .bold;
}
void f() {
  Style typed() => .plain;
  untyped() => Style.bold;
}
''',
    );
  }

  Future<void> test_functionLiterals() async {
    await assertShorthands(
      '''
${_style}void use(Style Function() f) {}
void useAsync(Future<Style> Function() f) {}
void f(List<int> list) {
  use(() => /*[0*/Style.plain/*0]*/);
  use(() {
    return /*[1*/Style.bold/*1]*/;
  });
  useAsync(() async => /*[2*/Style.plain/*2]*/);
  Style Function(int) g = (_) => /*[3*/Style.bold/*3]*/;
  final Iterable<Style> h = list.map((_) => /*[4*/Style.plain/*4]*/);
  final List<Style> i = /*[5*/List.generate(1, (_) => /*[6*/Style.bold/*6]*/)/*5]*/;
  final j = list.map((_) => Style.plain);
  final k = () => Style.bold;
}
''',
      fixed:
          '''
${_style}void use(Style Function() f) {}
void useAsync(Future<Style> Function() f) {}
void f(List<int> list) {
  use(() => .plain);
  use(() {
    return .bold;
  });
  useAsync(() async => .plain);
  Style Function(int) g = (_) => .bold;
  final Iterable<Style> h = list.map((_) => .plain);
  final List<Style> i = .generate(1, (_) => .bold);
  final j = list.map((_) => Style.plain);
  final k = () => Style.bold;
}
''',
    );
  }

  Future<void> test_generators() async {
    await assertShorthands(
      '''
${_style}Iterable<Style> f() sync* {
  yield /*[0*/Style.plain/*0]*/;
  yield* [/*[1*/Style.bold/*1]*/];
  yield* /*[2*/Iterable.empty()/*2]*/;
}
Stream<Style> g() async* {
  yield /*[3*/Style.plain/*3]*/;
}
void use(Iterable<Style> Function() f) {}
void h() => use(() sync* {
  yield /*[4*/Style.bold/*4]*/;
});
''',
      fixed:
          '''
${_style}Iterable<Style> f() sync* {
  yield .plain;
  yield* [.bold];
  yield* .empty();
}
Stream<Style> g() async* {
  yield .plain;
}
void use(Iterable<Style> Function() f) {}
void h() => use(() sync* {
  yield .bold;
});
''',
    );
  }

  Future<void> test_asyncReturns() async {
    await assertShorthands(
      '''
import 'dart:async';

${_types}Future<Style> r1() async => /*[0*/Style.plain/*0]*/;
FutureOr<Style> r2() async => /*[1*/Style.plain/*1]*/;
Future<Style>? r3() async => /*[2*/Style.plain/*2]*/;
FutureOr<Style>? r4() async => /*[3*/Style.plain/*3]*/;
Future<Style?> r5() async => /*[4*/Style.plain/*4]*/;
Future<FutureOr<Style>> r6() async => /*[5*/Style.plain/*5]*/;
Future<Object> r7() async => Style.plain;
Future<Style> r8() async { return /*[6*/Style.bold/*6]*/; }
Future<Style> r9(bool b) async { if (b) { return /*[7*/Style.plain/*7]*/; } return /*[8*/Style.bold/*8]*/; }
Future<Future<Style>> r10() async => Style.load();
Future<Style> f1() async => Future.value(/*[9*/Style.plain/*9]*/);
Future<Style> f2() async { return Future.value(/*[10*/Style.bold/*10]*/); }
Future<Style> nest() async { final Style Function() f = () => /*[11*/Style.plain/*11]*/; return f(); }
''',
      fixed:
          '''
import 'dart:async';

${_types}Future<Style> r1() async => .plain;
FutureOr<Style> r2() async => .plain;
Future<Style>? r3() async => .plain;
FutureOr<Style>? r4() async => .plain;
Future<Style?> r5() async => .plain;
Future<FutureOr<Style>> r6() async => .plain;
Future<Object> r7() async => Style.plain;
Future<Style> r8() async { return .bold; }
Future<Style> r9(bool b) async { if (b) { return .plain; } return .bold; }
Future<Future<Style>> r10() async => Style.load();
Future<Style> f1() async => Future.value(.plain);
Future<Style> f2() async { return Future.value(.bold); }
Future<Style> nest() async { final Style Function() f = () => .plain; return f(); }
''',
    );
  }

  Future<void> test_futuresAndFutureOrContexts() async {
    await assertShorthands(
      '''
import 'dart:async';

${_types}Future<Style> n1() => /*[0*/Future.value(/*[1*/Style.plain/*1]*/)/*0]*/;
Future<Style> n2() => /*[2*/Future(() => /*[3*/Style.bold/*3]*/)/*2]*/;
Future<Style> n3() => /*[4*/Future.microtask(() => /*[5*/Style.plain/*5]*/)/*4]*/;
FutureOr<Style> n4() => /*[6*/Style.bold/*6]*/;
FutureOr<Style> n5() => Future.value(/*[7*/Style.plain/*7]*/);
Future<Style> n6() => /*[8*/Future<Style>.value(/*[9*/Style.bold/*9]*/)/*8]*/;
Future<Style> n7() => /*[10*/Future.value(Style.plain)/*10]*/.then((_) => /*[11*/Style.bold/*11]*/);
void fo(FutureOr<Style> x) {}
void v1() {
  FutureOr<Style> a = /*[12*/Style.plain/*12]*/;
  FutureOr<Style>? b = /*[13*/Style.bold/*13]*/;
  FutureOr<Style> c = Future.value(/*[14*/Style.plain/*14]*/);
  FutureOr<Future<Style>> d = Style.load();
  fo(/*[15*/Style.plain/*15]*/);
  fo(Future.value(/*[16*/Style.bold/*16]*/));
  Future<Style> e = /*[17*/Future.value(/*[18*/Style.plain/*18]*/)/*17]*/;
  Future<Style>? f = /*[19*/Future.value(/*[20*/Style.bold/*20]*/)/*19]*/;
  FutureOr<List<Style>> g = [/*[21*/Style.plain/*21]*/];
  FutureOr<(Style, int)> h = (Style.plain, 1);
}
Future<T> run<T>(Future<T> Function() f) => f();
Future<void> gen() async {
  Style a = await run(() async => /*[22*/Style.plain/*22]*/);
  final Style b = await run(() => /*[23*/Future.value(/*[24*/Style.bold/*24]*/)/*23]*/);
  Future<Style> c = run(() async => /*[25*/Style.plain/*25]*/);
}
Future<List<Style>> wait() => /*[26*/Future.wait([/*[27*/Future.value(/*[28*/Style.plain/*28]*/)/*27]*/])/*26]*/;
''',
      fixed:
          '''
import 'dart:async';

${_types}Future<Style> n1() => .value(.plain);
Future<Style> n2() => .new(() => .bold);
Future<Style> n3() => .microtask(() => .plain);
FutureOr<Style> n4() => .bold;
FutureOr<Style> n5() => Future.value(.plain);
Future<Style> n6() => .value(.bold);
Future<Style> n7() => .value(Style.plain).then((_) => .bold);
void fo(FutureOr<Style> x) {}
void v1() {
  FutureOr<Style> a = .plain;
  FutureOr<Style>? b = .bold;
  FutureOr<Style> c = Future.value(.plain);
  FutureOr<Future<Style>> d = Style.load();
  fo(.plain);
  fo(Future.value(.bold));
  Future<Style> e = .value(.plain);
  Future<Style>? f = .value(.bold);
  FutureOr<List<Style>> g = [.plain];
  FutureOr<(Style, int)> h = (Style.plain, 1);
}
Future<T> run<T>(Future<T> Function() f) => f();
Future<void> gen() async {
  Style a = await run(() async => .plain);
  final Style b = await run(() => .value(.bold));
  Future<Style> c = run(() async => .plain);
}
Future<List<Style>> wait() => .wait([.value(.plain)]);
''',
    );
  }

  Future<void> test_literalsInAsyncContexts() async {
    // Collection literals get their context through `FutureOr`, record and
    // function literals only through `?`.
    await assertShorthands(
      '''
import 'dart:async';

$_types
Future<List<Style>> a() async => [/*[0*/Style.plain/*0]*/];
Future<Set<Style>> b() async { return {/*[1*/Style.bold/*1]*/}; }
Future<Map<Style, int>> c() async => {/*[2*/Style.plain/*2]*/: 1};
Future<Iterable<Style>> d() async => [/*[3*/Style.bold/*3]*/];
Future<(Style, int)> e() async => (Style.plain, 1);
Future<({Style s})> f() async { return (s: Style.bold); }
Future<Style Function()> g() async => () => Style.plain;
FutureOr<Style Function()> h() => () => Style.bold;
FutureOr<(Style, int)> i() => (Style.plain, 1);
(Style, int)? j() => (/*[4*/Style.plain/*4]*/, 1);
Style Function()? k() => () => /*[5*/Style.bold/*5]*/;
Future<void> l() async {
  List<Style> a = await [/*[6*/Style.plain/*6]*/];
  (Style, int) b = await (Style.plain, 1);
  Style Function() c = await () => Style.bold;
  FutureOr<({Style s})> d = (s: Style.plain);
  FutureOr<Map<Style, int>> e = {/*[7*/Style.bold/*7]*/: 1};
}
''',
      fixed:
          '''
import 'dart:async';

$_types
Future<List<Style>> a() async => [.plain];
Future<Set<Style>> b() async { return {.bold}; }
Future<Map<Style, int>> c() async => {.plain: 1};
Future<Iterable<Style>> d() async => [.bold];
Future<(Style, int)> e() async => (Style.plain, 1);
Future<({Style s})> f() async { return (s: Style.bold); }
Future<Style Function()> g() async => () => Style.plain;
FutureOr<Style Function()> h() => () => Style.bold;
FutureOr<(Style, int)> i() => (Style.plain, 1);
(Style, int)? j() => (.plain, 1);
Style Function()? k() => () => .bold;
Future<void> l() async {
  List<Style> a = await [.plain];
  (Style, int) b = await (Style.plain, 1);
  Style Function() c = await () => Style.bold;
  FutureOr<({Style s})> d = (s: Style.plain);
  FutureOr<Map<Style, int>> e = {.bold: 1};
}
''',
    );
  }

  Future<void> test_await() async {
    await assertShorthands(
      '''
import 'dart:async';

${_types}Future<void> a1() async {
  Style a = await /*[0*/Style.load()/*0]*/;
  Style b = await Future.value(/*[1*/Style.plain/*1]*/);
  Style c = await Future(() => /*[2*/Style.bold/*2]*/);
  final Style d = await Future.value(/*[3*/Style.plain/*3]*/);
  Key e = await Future.value(/*[4*/Key.zero/*4]*/);
  Style f = await same(Future.value(/*[5*/Style.plain/*5]*/));
  Style g = (await /*[6*/Style.load()/*6]*/);
  List<Style> h = await Future.value([/*[7*/Style.plain/*7]*/]);
  await Future.value(Style.plain);
  final i = await Future.value(Style.plain);
}
Future<Style> a2() async => await Future.value(/*[8*/Style.plain/*8]*/);
''',
      fixed:
          '''
import 'dart:async';

${_types}Future<void> a1() async {
  Style a = await .load();
  Style b = await Future.value(.plain);
  Style c = await Future(() => .bold);
  final Style d = await Future.value(.plain);
  Key e = await Future.value(.zero);
  Style f = await same(Future.value(.plain));
  Style g = (await .load());
  List<Style> h = await Future.value([.plain]);
  await Future.value(Style.plain);
  final i = await Future.value(Style.plain);
}
Future<Style> a2() async => await Future.value(.plain);
''',
    );
  }

  Future<void> test_asyncFunctionLiterals() async {
    await assertShorthands(
      '''
import 'dart:async';

${_types}void useF(Future<Style> Function() f) {}
void useFO(FutureOr<Style> Function() f) {}
void useFO2(FutureOr<Style> Function()? f) {}
void l1() {
  useF(() async => /*[0*/Style.plain/*0]*/);
  useF(() async { return /*[1*/Style.bold/*1]*/; });
  useFO(() async => /*[2*/Style.plain/*2]*/);
  useFO(() => /*[3*/Style.bold/*3]*/);
  useFO2(() => /*[4*/Style.plain/*4]*/);
  useF(() => /*[5*/Future.value(/*[6*/Style.plain/*6]*/)/*5]*/);
  useF(() async => Future.value(/*[7*/Style.bold/*7]*/));
}
''',
      fixed:
          '''
import 'dart:async';

${_types}void useF(Future<Style> Function() f) {}
void useFO(FutureOr<Style> Function() f) {}
void useFO2(FutureOr<Style> Function()? f) {}
void l1() {
  useF(() async => .plain);
  useF(() async { return .bold; });
  useFO(() async => .plain);
  useFO(() => .bold);
  useFO2(() => .plain);
  useF(() => .value(.plain));
  useF(() async => Future.value(.bold));
}
''',
    );
  }

  Future<void> test_generatorsAndStreams() async {
    await assertShorthands(
      '''
import 'dart:async';

${_types}Iterable<Style> g1() sync* { yield /*[0*/Style.plain/*0]*/; yield* [/*[1*/Style.bold/*1]*/]; yield* /*[2*/Iterable.empty()/*2]*/; yield* <Style>[/*[3*/Style.plain/*3]*/]; }
Iterable<Style>? g2() sync* { yield /*[4*/Style.plain/*4]*/; }
Stream<Style> g3() async* { yield /*[5*/Style.plain/*5]*/; yield* /*[6*/Stream.value(/*[7*/Style.bold/*7]*/)/*6]*/; yield* /*[8*/Stream.fromIterable([/*[9*/Style.plain/*9]*/])/*8]*/; yield await /*[10*/Style.load()/*10]*/; }
Iterable<Object> g4() sync* { yield Style.plain; }
void useG(Iterable<Style> Function() f) {}
void useS(Stream<Style> Function() f) {}
void l2() {
  useG(() sync* { yield /*[11*/Style.plain/*11]*/; });
  useS(() async* { yield /*[12*/Style.bold/*12]*/; yield* /*[13*/Stream.value(/*[14*/Style.plain/*14]*/)/*13]*/; });
}
''',
      fixed:
          '''
import 'dart:async';

${_types}Iterable<Style> g1() sync* { yield .plain; yield* [.bold]; yield* .empty(); yield* <Style>[.plain]; }
Iterable<Style>? g2() sync* { yield .plain; }
Stream<Style> g3() async* { yield .plain; yield* .value(.bold); yield* .fromIterable([.plain]); yield await .load(); }
Iterable<Object> g4() sync* { yield Style.plain; }
void useG(Iterable<Style> Function() f) {}
void useS(Stream<Style> Function() f) {}
void l2() {
  useG(() sync* { yield .plain; });
  useS(() async* { yield .bold; yield* .value(.plain); });
}
''',
    );
  }

  Future<void> test_conditions() async {
    await assertShorthands(
      '''
class Checked {
  Checked() : assert(/*[0*/const bool.fromEnvironment('a')/*0]*/);
}
void f(bool b) {
  if (/*[1*/const bool.fromEnvironment('a')/*1]*/) {}
  while (/*[2*/const bool.fromEnvironment('a')/*2]*/) {}
  do {} while (/*[3*/const bool.hasEnvironment('a')/*3]*/);
  for (; /*[4*/const bool.hasEnvironment('a')/*4]*/;) {}
  assert(/*[5*/const bool.fromEnvironment('a')/*5]*/);
  final x =
      !/*[6*/const bool.fromEnvironment('a')/*6]*/ && b ||
      /*[7*/const bool.hasEnvironment('a')/*7]*/;
  final y = /*[8*/const bool.fromEnvironment('a')/*8]*/ ? 1 : 2;
  final z = [if (/*[9*/const bool.hasEnvironment('a')/*9]*/) 1];
  switch (b) {
    case _ when /*[10*/const bool.fromEnvironment('a')/*10]*/:
    default:
  }
}
''',
      fixed: '''
class Checked {
  Checked() : assert(const .fromEnvironment('a'));
}
void f(bool b) {
  if (const .fromEnvironment('a')) {}
  while (const .fromEnvironment('a')) {}
  do {} while (const .hasEnvironment('a'));
  for (; const .hasEnvironment('a');) {}
  assert(const .fromEnvironment('a'));
  final x =
      !const .fromEnvironment('a') && b ||
      const .hasEnvironment('a');
  final y = const .fromEnvironment('a') ? 1 : 2;
  final z = [if (const .hasEnvironment('a')) 1];
  switch (b) {
    case _ when const .fromEnvironment('a'):
    default:
  }
}
''',
    );
  }

  Future<void> test_equality() async {
    await assertShorthands(
      '''
${_style}bool f(Style style) => style == /*[0*/Style.plain/*0]*/ || style != /*[1*/Style.bold/*1]*/;
bool g(Style? style) => style == /*[2*/Style.plain/*2]*/;
bool h(Object o) => o is Style && o == /*[3*/Style.bold/*3]*/;
bool i(Style style) => Style.plain == style;
''',
      fixed:
          '''
${_style}bool f(Style style) => style == .plain || style != .bold;
bool g(Style? style) => style == .plain;
bool h(Object o) => o is Style && o == .bold;
bool i(Style style) => Style.plain == style;
''',
    );
  }

  Future<void> test_userDefinedOperators() async {
    await assertShorthands(
      '''
class Key {
  const Key(this.a);
  const Key.named(this.a);
  final int a;
  static const zero = Key(0);
  bool operator <(Key other) => a < other.a;
  Key operator +(Key other) => .new(a + other.a);
}
bool f(Key k) => k < /*[0*/Key.zero/*0]*/ && (k + /*[1*/Key.named(1)/*1]*/) < /*[2*/Key(2)/*2]*/;
''',
      fixed: '''
class Key {
  const Key(this.a);
  const Key.named(this.a);
  final int a;
  static const zero = Key(0);
  bool operator <(Key other) => a < other.a;
  Key operator +(Key other) => .new(a + other.a);
}
bool f(Key k) => k < .zero && (k + .named(1)) < .new(2);
''',
    );
  }

  Future<void> test_operatorOfGenericClass() async {
    await assertShorthands(
      '''
${_style}class Styles<T> {
  Styles<T> operator +(T other) => this;
}
Styles<Style> f(Styles<Style> styles) => styles + [!Style.plain!];
''',
      fixed:
          '''
${_style}class Styles<T> {
  Styles<T> operator +(T other) => this;
}
Styles<Style> f(Styles<Style> styles) => styles + .plain;
''',
    );
  }

  Future<void> test_ifNull() async {
    await assertShorthands(
      '''
${_types}Style f(Style? style) => /*[0*/Style.maybe/*0]*/ ?? /*[1*/Style.plain/*1]*/;
void g(Style? style) {
  final a = style ?? /*[2*/Style.bold/*2]*/;
  final b = (style ?? /*[3*/Style.plain/*3]*/).index;
  final c = '\${style ?? /*[4*/Style.bold/*4]*/}';
  style ?? /*[5*/Style.plain/*5]*/;
  final d = style ?? /*[6*/Style.maybe/*6]*/ ?? /*[7*/Style.bold/*7]*/;
  final e = (style ?? /*[8*/Style.plain/*8]*/) as Object;
}
Never h(Style? style) => throw style ?? Style.plain;
''',
      fixed:
          '''
${_types}Style f(Style? style) => .maybe ?? .plain;
void g(Style? style) {
  final a = style ?? .bold;
  final b = (style ?? .plain).index;
  final c = '\${style ?? .bold}';
  style ?? .plain;
  final d = style ?? .maybe ?? .bold;
  final e = (style ?? .plain) as Object;
}
Never h(Style? style) => throw style ?? Style.plain;
''',
    );
  }

  Future<void> test_branches() async {
    await assertShorthands(
      '''
${_style}Style f(bool b, Style? s) => b ? /*[0*/Style.plain/*0]*/ : (s ?? /*[1*/Style.bold/*1]*/);
Style g(bool b) => switch (b) {
  true => /*[2*/Style.plain/*2]*/,
  false => /*[3*/Style.bold/*3]*/,
};
''',
      fixed:
          '''
${_style}Style f(bool b, Style? s) => b ? .plain : (s ?? .bold);
Style g(bool b) => switch (b) {
  true => .plain,
  false => .bold,
};
''',
    );
  }

  Future<void> test_awaitAndCascade() async {
    await assertShorthands(
      '''
${_types}Future<Style> f() async => await /*[0*/Style.load()/*0]*/;
Future<void> g() async {
  Style style = await /*[1*/Style.load()/*1]*/;
}
Key h() => /*[2*/Key(1)/*2]*/..abs();
Future<int> i() async => await Future.value(1);
''',
      fixed:
          '''
${_types}Future<Style> f() async => await .load();
Future<void> g() async {
  Style style = await .load();
}
Key h() => .new(1)..abs();
Future<int> i() async => await Future.value(1);
''',
    );
  }

  Future<void> test_constantPattern() async {
    await assertShorthands(
      '''
${_style}bool f(Style style) => switch (style) {
  /*[0*/Style.plain/*0]*/ => true,
  _ => false,
};
bool g(Style style) {
  if (style case /*[1*/Style.bold/*1]*/) {
    return true;
  }
  return false;
}
''',
      fixed:
          '''
${_style}bool f(Style style) => switch (style) {
  .plain => true,
  _ => false,
};
bool g(Style style) {
  if (style case .bold) {
    return true;
  }
  return false;
}
''',
    );
  }

  Future<void> test_patterns() async {
    await assertShorthands(
      '''
${_types}void f(Style style, Key key, (Style, Key) record, Object object) {
  switch (style) {
    case /*[0*/Style.plain/*0]*/:
      break;
    case /*[1*/Style.bold/*1]*/:
      break;
  }
  switch (key) {
    case < /*[2*/Key.zero/*2]*/:
      break;
    case == /*[3*/const Key.named(1)/*3]*/:
      break;
    case const /*[4*/Key(2)/*4]*/:
      break;
  }
  if (record case (/*[5*/Style.plain/*5]*/, /*[6*/Key.zero/*6]*/)) {}
  if (object case Key(a: 1) || Style.bold) {}
}
''',
      fixed:
          '''
${_types}void f(Style style, Key key, (Style, Key) record, Object object) {
  switch (style) {
    case .plain:
      break;
    case .bold:
      break;
  }
  switch (key) {
    case < .zero:
      break;
    case == const .named(1):
      break;
    case const .new(2):
      break;
  }
  if (record case (.plain, .zero)) {}
  if (object case Key(a: 1) || Style.bold) {}
}
''',
    );
  }

  Future<void> test_records() async {
    await assertShorthands(
      '''
${_types}void use((Style, int) record) {}
(Style, Key) f() => (/*[0*/Style.plain/*0]*/, /*[1*/Key.zero/*1]*/);
({Style style, Key key}) g() => (style: /*[2*/Style.bold/*2]*/, key: /*[3*/Key.named(1)/*3]*/);
(Style, {Key key})? h() => (/*[4*/Style.plain/*4]*/, key: /*[5*/Key(1)/*5]*/);
((Style, int), int) i() => ((/*[6*/Style.bold/*6]*/, 1), 2);
void j() => use((/*[7*/Style.plain/*7]*/, 1));
final k = (Style.plain, 1);
''',
      fixed:
          '''
${_types}void use((Style, int) record) {}
(Style, Key) f() => (.plain, .zero);
({Style style, Key key}) g() => (style: .bold, key: .named(1));
(Style, {Key key})? h() => (.plain, key: .new(1));
((Style, int), int) i() => ((.bold, 1), 2);
void j() => use((.plain, 1));
final k = (Style.plain, 1);
''',
    );
  }

  Future<void> test_collections() async {
    await assertShorthands(
      '''
${_style}List<Style> f() => [/*[0*/Style.plain/*0]*/, if (true) /*[1*/Style.bold/*1]*/];
Set<Style> g() => <Style>{/*[2*/Style.plain/*2]*/};
Map<Style, int> h() => {/*[3*/Style.bold/*3]*/: 1};
void i(List<Style> styles) => styles.add(/*[4*/Style.plain/*4]*/);
''',
      fixed:
          '''
${_style}List<Style> f() => [.plain, if (true) .bold];
Set<Style> g() => <Style>{.plain};
Map<Style, int> h() => {.bold: 1};
void i(List<Style> styles) => styles.add(.plain);
''',
    );
  }

  Future<void> test_collectionElements() async {
    await assertShorthands(
      '''
${_types}Map<Style, Key> a(bool b) => {
  if (b) /*[0*/Style.plain/*0]*/: /*[1*/Key.zero/*1]*/ else /*[2*/Style.bold/*2]*/: /*[3*/Key(1)/*3]*/,
  for (final _ in [1]) /*[4*/Style.plain/*4]*/: /*[5*/Key.named(2)/*5]*/,
};
List<Style> b(bool c) => [
  ?/*[6*/Style.maybe/*6]*/,
  ...[/*[7*/Style.plain/*7]*/],
  ...?(c ? [/*[8*/Style.bold/*8]*/] : null),
  if (c) ...{/*[9*/Style.plain/*9]*/},
  for (final _ in [1]) if (c) /*[10*/Style.bold/*10]*/,
];
Iterable<Style> c() => [/*[11*/Style.plain/*11]*/];
Iterable<Style> d() => {/*[12*/Style.bold/*12]*/};
Map<Style, int> e() => {...{/*[13*/Style.plain/*13]*/: 1}};
Map<Style?, Key?> f() => {?/*[14*/Style.maybe/*14]*/: ?/*[15*/Key.none/*15]*/};
List<Style> g() => [.../*[16*/Iterable.empty()/*16]*/];
''',
      fixed:
          '''
${_types}Map<Style, Key> a(bool b) => {
  if (b) .plain: .zero else .bold: .new(1),
  for (final _ in [1]) .plain: .named(2),
};
List<Style> b(bool c) => [
  ?.maybe,
  ...[.plain],
  ...?(c ? [.bold] : null),
  if (c) ...{.plain},
  for (final _ in [1]) if (c) .bold,
];
Iterable<Style> c() => [.plain];
Iterable<Style> d() => {.bold};
Map<Style, int> e() => {...{.plain: 1}};
Map<Style?, Key?> f() => {?.maybe: ?.none};
List<Style> g() => [....empty()];
''',
    );
  }

  Future<void> test_forInIterables() async {
    await assertShorthands(
      '''
${_style}Future<void> f() async {
  for (Style s in [/*[0*/Style.plain/*0]*/]) {}
  Style t;
  for (t in {/*[1*/Style.bold/*1]*/}) {}
  for (final (Style u, _) in [(/*[2*/Style.plain/*2]*/, 1)]) {}
  for (Style v in /*[3*/Iterable.empty()/*3]*/) {}
  await for (Style w in /*[4*/Stream.value(/*[5*/Style.bold/*5]*/)/*4]*/) {}
  final x = [for (Style y in [/*[6*/Style.plain/*6]*/]) y];
  for (final z in [Style.bold]) {}
}
''',
      fixed:
          '''
${_style}Future<void> f() async {
  for (Style s in [.plain]) {}
  Style t;
  for (t in {.bold}) {}
  for (final (Style u, _) in [(.plain, 1)]) {}
  for (Style v in .empty()) {}
  await for (Style w in .value(.bold)) {}
  final x = [for (Style y in [.plain]) y];
  for (final z in [Style.bold]) {}
}
''',
    );
  }

  Future<void> test_selectorChains() async {
    await assertShorthands(
      '''
${_types}Key a() => /*[0*/Key.zero/*0]*/.abs();
Style b() => /*[1*/Style.values/*1]*/.first;
Style c() => /*[2*/Style.values/*2]*/.last;
int d(String s) => /*[3*/int.parse(s)/*3]*/.abs();
Key e() => /*[4*/Key(1)/*4]*/.abs();
Key f() => /*[5*/Key.named(1)/*5]*/.abs();
Style g() => /*[6*/Style.values/*6]*/[0];
Key h() => /*[7*/Key.none/*7]*/!;
Key i() => /*[8*/Key.zero/*8]*/.maybe!;
Key? j() => /*[9*/Key.none/*9]*/?.abs();
Box<int> k() => /*[10*/Box(1)/*10]*/.self();
Key l() => /*[11*/const Key(1)/*11]*/.abs();
''',
      fixed:
          '''
${_types}Key a() => .zero.abs();
Style b() => .values.first;
Style c() => .values.last;
int d(String s) => .parse(s).abs();
Key e() => .new(1).abs();
Key f() => .named(1).abs();
Style g() => .values[0];
Key h() => .none!;
Key i() => .zero.maybe!;
Key? j() => .none?.abs();
Box<int> k() => .new(1).self();
Key l() => const .new(1).abs();
''',
    );
  }

  Future<void> test_selectorChainsThatCannotBeShorthands() async {
    await assertNoShorthands('''
${_types}Box<num> a() => Box<num>(1).self();
Key b() => (Key.zero).abs();
int c() => Style.plain.index;
''');
  }

  Future<void> test_explicitTypeArguments() async {
    await assertShorthands(
      '''
${_types}final a = same<Style>(/*[0*/Style.plain/*0]*/);
final b = Box<Style>(/*[1*/Style.bold/*1]*/);
final c = List<Style>.filled(1, /*[2*/Style.plain/*2]*/);
final d = [1].map<Style>((_) => /*[3*/Style.bold/*3]*/);
''',
      fixed:
          '''
${_types}final a = same<Style>(.plain);
final b = Box<Style>(.bold);
final c = List<Style>.filled(1, .plain);
final d = [1].map<Style>((_) => .bold);
''',
    );
  }

  Future<void> test_argumentsOfShorthands() async {
    await assertShorthands(
      '''
${_types}Box<Style> f() => .new(/*[0*/Style.plain/*0]*/);
Key g() => .named(/*[1*/int.parse('1')/*1]*/);
''',
      fixed:
          '''
${_types}Box<Style> f() => .new(.plain);
Key g() => .named(.parse('1'));
''',
    );
  }

  Future<void> test_constructors() async {
    await assertShorthands(
      '''
class Key {
  const Key(this.a);
  const Key.named(this.a);
  final int a;
}
Key f() => /*[0*/Key(1)/*0]*/;
Key g() => /*[1*/Key.named(2)/*1]*/;
Key h() => /*[2*/const Key(3)/*2]*/;
List<int> i() => /*[3*/List.filled(1, 0)/*3]*/;
Key j() => /*[4*/Key.new(4)/*4]*/;
''',
      fixed: '''
class Key {
  const Key(this.a);
  const Key.named(this.a);
  final int a;
}
Key f() => .new(1);
Key g() => .named(2);
Key h() => const .new(3);
List<int> i() => .filled(1, 0);
Key j() => .new(4);
''',
    );
  }

  Future<void> test_staticMembers() async {
    await assertShorthands(
      '''
class Parser {
  static final _instance = Parser();
  static Parser of(String source) => _instance;
  static Parser get shared => _instance;
}
int f() => /*[0*/int.parse('1')/*0]*/;
Parser g() => /*[1*/Parser.of('x')/*1]*/;
Parser h() => /*[2*/Parser.shared/*2]*/;
double i() => /*[3*/double.infinity/*3]*/;
''',
      fixed: '''
class Parser {
  static final _instance = Parser();
  static Parser of(String source) => _instance;
  static Parser get shared => _instance;
}
int f() => .parse('1');
Parser g() => .of('x');
Parser h() => .shared;
double i() => .infinity;
''',
    );
  }

  Future<void> test_importPrefix() async {
    await assertShorthands(
      '''
import 'dart:core' as core;

core.Duration f() => /*[0*/core.Duration.zero/*0]*/;
core.Duration g() => /*[1*/core.Duration(days: 1)/*1]*/;
''',
      fixed: '''
import 'dart:core' as core;

core.Duration f() => .zero;
core.Duration g() => .new(days: 1);
''',
    );
  }

  Future<void> test_typeAliases() async {
    await assertShorthands(
      '''
${_types}typedef S = Style;
typedef IntBox = Box<int>;
Style a() => /*[0*/S.plain/*0]*/;
S b() => /*[1*/Style.bold/*1]*/;
Box<int> c() => /*[2*/IntBox(1)/*2]*/;
Box<num> d() => IntBox(1);
''',
      fixed:
          '''
${_types}typedef S = Style;
typedef IntBox = Box<int>;
Style a() => .plain;
S b() => .bold;
Box<int> c() => .new(1);
Box<num> d() => IntBox(1);
''',
    );
  }

  Future<void> test_extensionTypes() async {
    await assertShorthands(
      '''
extension type const Id(int value) {
  Id.named(this.value);
  static const zero = Id(0);
}
Id a() => /*[0*/Id.zero/*0]*/;
Id b() => /*[1*/Id(1)/*1]*/;
Id c() => /*[2*/Id.named(2)/*2]*/;
''',
      fixed: '''
extension type const Id(int value) {
  Id.named(this.value);
  static const zero = Id(0);
}
Id a() => .zero;
Id b() => .new(1);
Id c() => .named(2);
''',
    );
  }

  Future<void> test_extensionOverride() async {
    await assertShorthands(
      '''
${_style}extension StyleX on Style {
  int get number => index;
}
extension ListX<T> on List<T> {
  T get head => first;
}
int a() => StyleX(/*[0*/Style.plain/*0]*/).number;
Style b() => ListX<Style>([/*[1*/Style.bold/*1]*/]).head;
Style c() => ListX([Style.plain]).head;
''',
      fixed:
          '''
${_style}extension StyleX on Style {
  int get number => index;
}
extension ListX<T> on List<T> {
  T get head => first;
}
int a() => StyleX(.plain).number;
Style b() => ListX<Style>([.bold]).head;
Style c() => ListX([Style.plain]).head;
''',
    );
  }

  Future<void> test_noContext() async {
    await assertNoShorthands('''
${_style}final a = Style.plain;
final b = () => Style.plain;
int c() => Style.plain.index;
String d() => '\${Style.plain}';
final e = [Style.plain];
final f = Style.values.contains(Style.plain);
final g = switch (Style.plain) { _ => 1 };
''');
  }

  Future<void> test_typeArguments() async {
    await assertShorthands(
      '''
List<int> f() => [!List<int>.filled(1, 0)!];
''',
      fixed: '''
List<int> f() => .filled(1, 0);
''',
    );
  }

  Future<void> test_otherContext() async {
    await assertNoShorthands('''
${_style}class Colors {
  static const red = 1;
}
Object a() => Style.plain;
int b() => Colors.red;
List<num> c() => List<int>.filled(1, 0);
Iterable<Style> d() => Style.values;
int Function(String) e = int.parse;
extension StyleX on Style {
  static Style get fallback => .plain;
}
Style f() => StyleX.fallback;
''');
  }

  Future<void> test_contextThatIsNotAnInterfaceType() async {
    await assertNoShorthands('''
${_style}T a<T extends Style>(T t) => t == Style.plain ? t : t;
dynamic b() => Style.plain;
void c(Style Function() f) {}
''');
  }

  Future<void> test_alreadyShorthand() async {
    await assertNoShorthands('''
${_style}Style f() => .plain;
''');
  }

  Future<void> test_annotation() async {
    await assertNoDiagnostics('''
${_style}class Timeout {
  const Timeout(Duration duration);
}
class Styles {
  const Styles(List<Style> styles, {Style? style});
}
@Timeout(Duration(minutes: 1))
@Styles([Style.plain], style: Style.bold)
void f() {}
''');
  }

  Future<void> test_typeParameterPinnedByContext() async {
    await assertShorthands(
      '''
${_style}T same<T>(T value) => value;
class Box<T> {
  Box(T value);
}
Style f() => same(/*[0*/Style.plain/*0]*/);
Box<Style> g() => /*[1*/Box(/*[2*/Style.plain/*2]*/)/*1]*/;
''',
      fixed:
          '''
${_style}T same<T>(T value) => value;
class Box<T> {
  Box(T value);
}
Style f() => same(.plain);
Box<Style> g() => .new(.plain);
''',
    );
  }

  Future<void> test_typeParameterInferredFromArgument() async {
    await assertNoShorthands('''
${_style}T same<T>(T value) => value;
class Box<T> {
  Box(T value);
}
final a = same(Style.plain);
Object b() => same(Style.plain);
final c = Box(Style.plain);
final d = [1].map((_) => Style.plain);
''');
  }
}

@reflectiveTest
class PreferDotShorthandWithoutUnnamedConstructorsTest()
    extends _PreferDotShorthandTestBase {
  this : super(const .new(unnamedConstructors: false));

  Future<void> test_reportsTheOtherKinds() async {
    await assertDiagnosticsInRanges('''
${_kinds}Style a() => /*[0*/Style.plain/*0]*/;
Key b() => Key(1);
Key c() => /*[1*/Key.named(2)/*1]*/;
Key d() => /*[2*/Key.zero/*2]*/;
int e() => /*[3*/int.parse('1')/*3]*/;
Key f() => Key.new(3);
''');
  }
}

@reflectiveTest
class PreferDotShorthandWithoutNamedConstructorsTest()
    extends _PreferDotShorthandTestBase {
  this : super(const .new(namedConstructors: false));

  Future<void> test_reportsTheOtherKinds() async {
    await assertDiagnosticsInRanges('''
${_kinds}Style a() => /*[0*/Style.plain/*0]*/;
Key b() => /*[1*/Key(1)/*1]*/;
Key c() => Key.named(2);
Key d() => /*[2*/Key.zero/*2]*/;
int e() => /*[3*/int.parse('1')/*3]*/;
Key f() => /*[4*/Key.new(3)/*4]*/;
''');
  }
}

@reflectiveTest
class PreferDotShorthandWithoutStaticMembersTest()
    extends _PreferDotShorthandTestBase {
  this : super(const .new(staticMembers: false));

  Future<void> test_reportsTheOtherKinds() async {
    await assertDiagnosticsInRanges('''
${_kinds}Style a() => /*[0*/Style.plain/*0]*/;
Key b() => /*[1*/Key(1)/*1]*/;
Key c() => /*[2*/Key.named(2)/*2]*/;
Key d() => Key.zero;
int e() => int.parse('1');
''');
  }
}

@reflectiveTest
class PreferDotShorthandWithoutEnumValuesTest()
    extends _PreferDotShorthandTestBase {
  this : super(const .new(enumValues: false));

  Future<void> test_reportsTheOtherKinds() async {
    await assertDiagnosticsInRanges('''
${_kinds}Style a() => Style.plain;
Key b() => /*[0*/Key(1)/*0]*/;
Key c() => /*[1*/Key.named(2)/*1]*/;
Key d() => /*[2*/Key.zero/*2]*/;
int e() => /*[3*/int.parse('1')/*3]*/;
''');
  }
}

/// Returns the expressions in [unit], outer ones before the ones in them.
List<Expression> _expressionsIn(CompilationUnit unit) {
  final expressions = <Expression>[];
  unit.accept(_ExpressionCollector(expressions));
  return expressions;
}

class _ExpressionCollector(final List<Expression> expressions)
    extends GeneralizingAstVisitor<void> {
  @override
  void visitExpression(Expression node) {
    expressions.add(node);
    super.visitExpression(node);
  }
}

bool _isShorthand(Expression node) =>
    node is DotShorthandPropertyAccess ||
    node is DotShorthandInvocation ||
    node is DotShorthandConstructorInvocation;

/// Returns the member that [node], a member written with its type name or a
/// shorthand, resolves to, and its static type.
(String, String) _resolutionOf(Expression node) {
  final element = switch (node) {
    PrefixedIdentifier(:final identifier) => identifier.element,
    PropertyAccess(:final propertyName) => propertyName.element,
    MethodInvocation(:final methodName) => methodName.element,
    InstanceCreationExpression(:final constructorName) =>
      constructorName.element,
    DotShorthandPropertyAccess(:final propertyName) => propertyName.element,
    DotShorthandInvocation(:final memberName) => memberName.element,
    DotShorthandConstructorInvocation(:final element) => element,
    _ => null,
  }?.baseElement;
  return (
    '${element?.enclosingElement?.displayName}.${element?.displayName}',
    '${node.staticType}',
  );
}

/// Returns the resolutions of the shorthands in [unit] and of the members
/// written with their type name at [ranges], in source order.
List<(String, String)> _resolutionsIn(
  CompilationUnit unit,
  Set<(int, int)> ranges,
) => [
  for (final node in _expressionsIn(unit))
    if (_isShorthand(node) ||
        ranges.contains((node.offset, node.length)) &&
            qualifiedMemberOf(node) != null)
      _resolutionOf(node),
];
