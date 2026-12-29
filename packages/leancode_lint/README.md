<div align="center">

[![Banner][banner-img]][leancode-landing]

</div>

# leancode_lint

[![leancode_lint pub.dev badge][pub-badge]][pub-badge-link]

An opinionated set of high-quality, robust, and up-to-date lint rules used at LeanCode.

## Usage

There are two supported ways to use this package:

1. **As-is (default configuration)** – enable the built-in `leancode_lint`
   analyzer plugin. This uses `const LeanCodeLintConfig()` defaults.
2. **With custom configuration** – create your own analyzer plugin package that
   instantiates `LeanCodeLintPlugin` with your `LeanCodeLintConfig`, then enable
   your plugin instead (see [“Configuration (custom plugin package)”](#configuration-custom-plugin-package) below).

If you only want to toggle individual rules on/off, you can do that in
`analysis_options.yaml` (see [“Custom lint rules”](#custom-lint-rules)).

## Installation

1. Add `leancode_lint` as a dev dependency in your project's `pubspec.yaml`.

   ```sh
   dart pub add leancode_lint --dev
   ```

2. In your `analysis_options.yaml` add `include: package:leancode_lint/analysis_options.yaml`.
   You might want to exclude some files (e.g generated json serializable) from analysis.

3. Enable the analyzer plugin in `analysis_options.yaml`.

   - For default behavior, enable `leancode_lint`.
   - For custom configuration, enable your own plugin package instead
     (see [“Configuration (custom plugin package)”](#configuration-custom-plugin-package) below).

4. Run `flutter pub get` in your project main directory and restart the analysis server in your IDE.
   You're ready to go!

Example `analysis_options.yaml`:

```yaml
include: package:leancode_lint/analysis_options.yaml

plugins:
  leancode_lint: ^20.0.0

analyzer:
  exclude:
    - '**/*.g.dart'
```

> [!TIP]
> See the [example/](./example) directory for complete, runnable examples
> with both default and custom configuration.

## Configuration (custom plugin package)

This section is optional. You only need it if you want to customize the
behavior of configurable rules beyond the built-in defaults.

To configure `leancode_lint` rules programmatically, create your own analyzer
plugin package (e.g. `my_lints`) that depends on `leancode_lint` and exposes a
top-level `plugin` variable.

`my_lints/lib/main.dart`:

```dart
import 'package:leancode_lint/plugin.dart';

final plugin = LeanCodeLintPlugin(
  name: 'my_lints',
  config: LeanCodeLintConfig(
    applicationPrefix: 'Lncd',
    catchParameterNames: CatchParameterNamesConfig(
      exception: 'error',
      stackTrace: 'stackTrace',
    ),
    designSystemItemReplacements: {
      'AppText': [
        DesignSystemForbiddenItem(name: 'Text', packageName: 'flutter'),
        DesignSystemForbiddenItem(name: 'RichText', packageName: 'flutter'),
      ],
      'AppScaffold': [
        DesignSystemForbiddenItem(name: 'Scaffold', packageName: 'flutter'),
      ],
    },
  ),
);
```

Then enable your plugin in the consuming project’s `analysis_options.yaml`:

```yaml
include: package:leancode_lint/analysis_options.yaml

plugins:
  my_lints:
    path: ./path/to/my_lints
```

## Usage in libraries

If your package is a library rather than a binary application, you will expose some public API for users of your library. Therefore, you should use lint rules optimized for this case by just changing your `include` entry in `analysis_options.yaml`:

```yaml
include: package:leancode_lint/analysis_options_package.yaml
```

## Custom lint rules

<details>
<summary><code>add_cubit_suffix_for_your_cubits</code></summary>

### `add_cubit_suffix_for_your_cubits`

**DO** add a 'Cubit' suffix to your cubit names.

**BAD:**

```dart
class MyClass extends Cubit<int> {}
```

**GOOD:**

```dart
class MyClassCubit extends Cubit<int> {}
```

#### Configuration

None.

</details>

<details>
<summary><code>avoid_build_context_in_blocs</code></summary>

### `avoid_build_context_in_blocs`

**AVOID** letting a `BuildContext` cross into a Bloc/Cubit.

A `BuildContext` couples business logic to the widget tree, which risks stale
contexts and wrong `InheritedWidget` reads and makes the logic hard to test. The
rule flags both passing a `BuildContext` into a Bloc/Cubit (via a method such as
`add`, or a constructor) and declaring one inside a Bloc/Cubit (as a parameter or
field). A value merely derived from a context (e.g. `MediaQuery.sizeOf(context)`)
is allowed.

**BAD:**

```dart
bloc.add(CounterEvent(context));

final event = CounterEvent(context);
bloc.add(event);

class CounterCubit extends Cubit<int> {
  CounterCubit() : super(0);

  final BuildContext context;

  void another(BuildContext context) {}
}
```

**GOOD:**

```dart
bloc.add(CounterEvent());
bloc.add(CounterEvent(MediaQuery.sizeOf(context)));

class CounterCubit extends Cubit<int> {
  CounterCubit() : super(0);

  void another() {}
}
```

#### Configuration

None.

</details>

<details>
<summary><code>avoid_catch_error</code></summary>

### `avoid_catch_error`

**AVOID** using `Future.catchError`.

Prefer `async`/`await` with `try`/`catch`, which keeps error handling in normal
control flow and preserves stack traces more predictably.

**BAD:**

```dart
Future<void> load() {
  return repository.load().catchError((err, st) {
    logger.error(err, st);
  });
}
```

**GOOD:**

```dart
Future<void> load() async {
  try {
    await repository.load();
  } catch (err, st) {
    logger.error(err, st);
  }
}
```

#### Configuration

None.

</details>

<details>
<summary><code>avoid_conditional_hooks</code></summary>

### `avoid_conditional_hooks`

**AVOID** using hooks conditionally

**BAD:**

```dart
Widget build(BuildContext context) {
  if (condition) {
    useEffect(() {
      // ...
    }, []);
  }
}
```

**BAD:**

```dart
Widget build(BuildContext context) {
  final controller = this.controller ?? useTextEditingController();
}
```

**BAD:**

```dart
Widget build(BuildContext context) {
  if (condition) {
    return Text('Early return');
  }

  final state = useState(0);
}
```

**GOOD:**

```dart
Widget build(BuildContext context) {
  useEffect(() {
    if (condition) {
        // ...
    }
  }, []);
}
```

**GOOD:**

```dart
Widget build(BuildContext context) {
  final backingController = useTextEditingController();
  final controller = this.controller ?? backingController;
}
```

**GOOD:**

```dart
Widget build(BuildContext context) {
  final state = useState(0);

  if (condition) {
    return Text('Early return');
  }
}
```

#### Configuration

None.

</details>

<details>
<summary><code>avoid_context_read_in_build</code></summary>

### `avoid_context_read_in_build`

**AVOID** using `context.read` inside a `build` method.

`read` grabs a value once and never re-subscribes, so using its result to render
leaves the UI stale when the value changes — `watch` (or a `BlocBuilder` /
`BlocSelector`) is what you want. `select` (or `BlocSelector`) works too, and is
preferable when only part of the state is needed.

Every `read` that executes during `build` is flagged, whatever it is used for:
reading a value, calling a method, or grabbing a bloc/service reference. All
three run on every rebuild, so none of them belong in `build`. Either consume
the value with `watch` / `select` / `BlocBuilder` / `BlocSelector`, or move the
read into a callback. Reads inside deferred interaction callbacks (`onTap`,
`onPressed`) are exempt — that's where `read` is meant to be used; reads inside
builder closures that run during `build` are checked. A `BuildContext`-taking
closure that doesn't return a `Widget` (e.g. a provider's `create`) is exempt
too, since it runs once rather than on every rebuild.

**BAD:**

```dart
Widget build(BuildContext context) {
  final count = context.read<CounterCubit>().state;
  return Text('$count');
}
```

```dart
Widget build(BuildContext context) {
  // Fires on every rebuild.
  context.read<CounterCubit>().increment();
  return const SizedBox();
}
```

**GOOD:**

```dart
Widget build(BuildContext context) {
  final count = context.watch<CounterCubit>().state;
  return Text('$count');
}
```

```dart
Widget build(BuildContext context) {
  return ElevatedButton(
    onPressed: () => context.read<CounterCubit>().increment(),
    child: const Text('+'),
  );
}
```

```dart
Widget build(BuildContext context) {
  return BlocProvider(
    create: (context) => CounterCubit(repository: context.read()),
    child: const CounterPage(),
  );
}
```

#### Configuration

None.

</details>

<details>
<summary><code>avoid_direct_collection_equality_checks</code></summary>

### `avoid_direct_collection_equality_checks`

**AVOID** comparing collections directly with `==` or `!=`.

For `List`, `Set`, and `Map`, `==` compares identity (reference equality), not
contents, so `[1, 2] == [1, 2]` is `false`. Use a content-equality helper
instead.

The rule offers three quick fixes: one rewriting the comparison to Flutter's
`listEquals`/`setEquals`/`mapEquals` (from `package:flutter/foundation.dart`),
one to `package:collection`'s `ListEquality`/`SetEquality`/`MapEquality`, and one
to `identical` for the cases where an identity comparison is actually intended.
The content-equality fixes add the required import, so each is only offered when
the package owning the analyzed file declares a direct dependency on the package
it imports (`flutter` and `collection` respectively). All fixes negate the result for
`!=`.

**BAD:**

```dart
bool sameItems(List<int> a, List<int> b) {
  return a == b;
}
```

**GOOD:**

```dart
import 'package:flutter/foundation.dart';

bool sameItems(List<int> a, List<int> b) {
  return listEquals(a, b);
}
```

**GOOD:**

```dart
import 'package:collection/collection.dart';

bool sameItems(List<int> a, List<int> b) {
  return const ListEquality<int>().equals(a, b);
}
```

**GOOD:**

```dart
bool isSameList(List<int> a, List<int> b) {
  return identical(a, b);
}
```

#### Configuration

None.

</details>

<details>
<summary><code>avoid_shadowed_extension_members</code></summary>

### `avoid_shadowed_extension_members`

**AVOID** declaring an extension member with the same name as an instance
member of the extension's `on` type.

When the receiver's static type has an instance member with the same base name
as an extension member, the instance member always wins: the extension member
is only reachable through an explicit extension override, so every call that
looks like a call of it calls the instance member instead. Such a member is
almost always a mistake, e.g. one written before the `on` type gained the member
itself, and tests of it silently test the instance member.

The `on` type's whole interface counts, inherited and abstract members
included, and a getter, setter or method shadows an extension member of any of
these kinds. Static members never shadow. For a type parameter, its bound's
interface counts; a nullable `on` type has only `Object`'s members, and naming an
extension member like one of those is already a compile-time error.

**BAD:**

```dart
import 'package:intl/intl.dart';

extension DateFormatParsing on DateFormat {
  // `DateFormat.tryParse` wins: this is never called.
  DateTime? tryParse(String? input) => input == null ? null : parse(input);
}
```

**GOOD:**

```dart
import 'package:intl/intl.dart';

extension DateFormatParsing on DateFormat {
  DateTime? parseOrNull(String? input) => input == null ? null : parse(input);
}
```

#### Configuration

None.

</details>

<details>
<summary><code>bloc_class_modifiers</code></summary>

### `bloc_class_modifiers`

**DO** mark bloc state, event, and presentation event classes as `sealed` when they have subtypes, and as `final` otherwise.

`sealed` lets the compiler check that a `switch` over a state or an event handles
every case, and `final` keeps other libraries from adding cases of their own.

**BAD:**

```dart
class MyState {}
class MyStateInitial extends MyState {}

class MyEvent {}

class MyBloc extends Bloc<MyEvent, MyState> {}
```

**GOOD:**

```dart
sealed class MyState {}
final class MyStateInitial extends MyState {}

final class MyEvent {}

class MyBloc extends Bloc<MyEvent, MyState> {}
```

> [!NOTE]
> This lint only checks classes defined in the same library (including parts) as the Bloc/Cubit.

#### Configuration

None.

</details>

<details>
<summary><code>bloc_const_constructors</code></summary>

### `bloc_const_constructors`

**DO** define const unnamed constructors for bloc state, event, and presentation event classes.

**BAD:**

```dart
class MyState {}

class MyEvent {
  MyEvent(this.value);

  final int value;
}

class MyBloc extends Bloc<MyEvent, MyState> {}
```

**GOOD:**

```dart
class MyState {
  const MyState();
}

class MyEvent {
  const MyEvent(this.value);

  final int value;
}

class MyBloc extends Bloc<MyEvent, MyState> {}
```

> [!NOTE]
> This lint only checks classes defined in the same library (including parts) as the Bloc/Cubit.
> It doesn't report classes that can't have a const constructor as they are, for example because of a mutable field
> or a field initialized with `DateTime.now()`.

#### Configuration

None.

</details>

<details>
<summary><code>bloc_related_class_naming</code></summary>

### `bloc_related_class_naming`

**DO** follow the naming convention for Bloc/Cubit related classes.

For `ExampleBloc`:
- Event class: `ExampleEvent`
- State class: `ExampleState`
- Presentation Event class: `ExamplePresentationEvent`

For `ExampleCubit`:
- State class: `ExampleState`
- Presentation Event class: `ExamplePresentationEvent`

> [!NOTE]
> This lint only checks classes defined in the same library (including parts) as the Bloc/Cubit.
> Presentation events are only checked if the `bloc_presentation` package is used.

**BAD:**

```dart
class MyBloc extends Bloc<WrongEvent, WrongState> {}
```

**GOOD:**

```dart
class MyBloc extends Bloc<MyEvent, MyState> {}
```

#### Configuration

Configured via `LeanCodeLintConfig.blocRelatedClassNaming`:

```dart
import 'package:leancode_lint/plugin.dart';

final plugin = LeanCodeLintPlugin(
  name: 'my_lints',
  config: LeanCodeLintConfig(
    blocRelatedClassNaming: BlocRelatedClassNamingConfig(
      stateSuffix: 'State',
      eventSuffix: 'Event',
      presentationEventSuffix: 'PresentationEvent',
    ),
  ),
);
```

</details>

<details>
<summary><code>bloc_related_classes_equatable</code></summary>

### `bloc_related_classes_equatable`

**DO** give bloc state, event, and presentation event classes value equality, for example by mixing in `Equatable`.

A Bloc/Cubit doesn't emit a state equal to the current one. Without value equality, two states with the same content
are different, which causes needless rebuilds and makes tests harder to write.

**BAD:**

```dart
class MyState {
  const MyState(this.value);

  final int value;
}

class MyCubit extends Cubit<MyState> {}
```

**GOOD:**

```dart
import 'package:equatable/equatable.dart';

class MyState with Equatable {
  const MyState(this.value);

  final int value;

  @override
  List<Object?> get props => [value];
}

class MyCubit extends Cubit<MyState> {}
```

> [!NOTE]
> This lint only checks classes defined in the same library (including parts) as the Bloc/Cubit.
> Any `==` other than the one from `Object` counts, including one generated by `freezed`.
> With `equatable` older than 2.1.0, mix in `EquatableMixin` instead.

#### Configuration

None.

</details>

<details>
<summary><code>bloc_subclasses_naming</code></summary>

### `bloc_subclasses_naming`

**DO** prefix subclasses of bloc state, event, and presentation event classes with the name of the base class.

**BAD:**

```dart
class MyState {}
class Initial extends MyState {}
class Loaded extends MyState {}

class MyEvent {}
class Load extends MyEvent {}

class MyCubit extends Cubit<MyState> {}
```

**GOOD:**

```dart
class MyState {}
class MyStateInitial extends MyState {}
class MyStateLoaded extends MyState {}

class MyEvent {}
class MyEventLoad extends MyEvent {}

class MyCubit extends Cubit<MyState> {}
```

> [!NOTE]
> This lint only triggers when a corresponding Bloc/Cubit exists in the same library.
> The prefix is the exact name of the base class, regardless of how it is named.

#### Configuration

Configured via `LeanCodeLintConfig.blocSubclassesNaming`. Set `allowSubjectPrefix` to also allow the naming used in
the `bloc` documentation, where subclasses are prefixed with only the
part of the Bloc/Cubit name before `Bloc` or `Cubit`, such as `MyInitial` for a state of `MyCubit`:

```dart
import 'package:leancode_lint/plugin.dart';

final plugin = LeanCodeLintPlugin(
  name: 'my_lints',
  config: LeanCodeLintConfig(
    blocSubclassesNaming: BlocSubclassesNamingConfig(
      allowSubjectPrefix: true,
    ),
  ),
);
```

</details>

<details>
<summary><code>catch_parameter_names</code></summary>

### `catch_parameter_names`

**DO** name catch clause parameters consistently

- if it's a catch-all, the exception should be named `err` and the stacktrace `st`
- if it's a typed catch, the stacktrace has to be named `st`

**BAD:**

```dart
void f() {
  try {} catch (e, s) {}
  try {} on SocketException catch (e, s) {}
}
```

**GOOD:**

```dart
void f() {
  try {} catch (err, st) {}
  try {} on SocketException catch (e, st) {}
}
```

**GOOD:**

With custom config: exception: error, stack_trace: stackTrace

```dart
void f() {
  try {} catch (error, stackTrace) {}
  try {} on SocketException catch (error, stackTrace) {}
}
```

The `Rename to '<name>'` quick fix renames the parameter and its usages. It isn't
offered when the preferred name is already used for something else in the `catch`
clause, or when a usage would end up shadowed by a nested `catch`.

#### Configuration

Configured via `LeanCodeLintConfig.catchParameterNames`:

```dart
import 'package:leancode_lint/plugin.dart';

final plugin = LeanCodeLintPlugin(
  name: 'my_lints',
  config: LeanCodeLintConfig(
    catchParameterNames: CatchParameterNamesConfig(
      exception: 'error',
      stackTrace: 'stackTrace',
    ),
  ),
);
```

</details>

<details>
<summary><code>cognitive_complexity</code></summary>

### `cognitive_complexity`

**AVOID** functions that are hard to follow.

Reports functions, methods, constructors and closures whose
[Cognitive Complexity](https://www.sonarsource.com/docs/CognitiveComplexity.pdf)
is over the maximum (15 by default). Each `if`, `switch`, `?:`, loop and `catch`
costs 1, plus 1 for each level it is nested at; each `else` and each run of `&&`
or `||` costs 1. Unlike the original metric:

- a closure is scored on its own, and only the first level of nested functions
  adds a nesting level, so a `test` isn't penalized for sitting in a `group`
- a collection `if` and null-aware operators (`?.`, `??`, `!`, ...) cost nothing

The full scoring table and the reasons for each deviation are in the
[rule's documentation](./lib/src/lints/cognitive_complexity.dart).

#### Configuration

Disabled by default. Enable it in `analysis_options.yaml`:

```yaml
plugins:
  leancode_lint:
    version: ^27.1.0
    diagnostics:
      cognitive_complexity: true
```

The maximum is configured via `LeanCodeLintConfig.cognitiveComplexity`:

```dart
import 'package:leancode_lint/plugin.dart';

final plugin = LeanCodeLintPlugin(
  name: 'my_lints',
  config: LeanCodeLintConfig(
    cognitiveComplexity: CognitiveComplexityConfig(maximum: 30),
  ),
);
```

</details>

<details>
<summary><code>hook_widget_does_not_use_hooks</code></summary>

### `hook_widget_does_not_use_hooks`

**AVOID** extending `HookWidget` if no hooks are used.

**BAD:**

```dart
class MyWidget extends HookWidget {
  @override
  Widget build(BuildContext context) {
    return Placeholder();
  }
}
```

**BAD:**

```dart
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return HookBuilder(
      builder: (context) {
        return Placeholder();
      },
    );
  }
}
```

**GOOD:**

```dart
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Placeholder();
  }
}
```

**GOOD:**

```dart
Widget build(BuildContext context) {
  return Builder(
    builder: (context) {
      return Placeholder();
    },
  );
}
```

#### Configuration

None.

</details>

<details>
<summary><code>never_discard_build_context</code></summary>

### `never_discard_build_context`

**AVOID** discarding `BuildContext` parameters by naming them `_`.

Discarding a `BuildContext` causes the body to use an ancestor context instead,
risking incorrect theme lookups, navigation, or inherited widget reads.

**BAD:**

```dart
Widget myBuilder(BuildContext _) {
  return const SizedBox();
}
```

**BAD:**

```dart
Widget build(BuildContext context) {
  return Builder(
    builder: (_) => const SizedBox(),
  );
}
```

**GOOD:**

```dart
Widget myBuilder(BuildContext context) {
  return const SizedBox();
}
```

**GOOD:**

```dart
Widget build(BuildContext context) {
  return Builder(
    builder: (context) => const SizedBox(),
  );
}
```

#### Configuration

None.

</details>

<details>
<summary><code>prefix_widgets_returning_slivers</code></summary>

### `prefix_widgets_returning_slivers`

**DO** prefix widget names with 'Sliver' if the widget returns slivers.

**BAD:**

```dart
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter();
  }
}
```

**GOOD:**

```dart
class SliverMyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter();
  }
}
```

#### Configuration

- `application_prefix`: A string. Specifies the application prefix to accept sliver prefixes.
  For example if set to "Lncd" then "LncdSliverMyWidget" is a valid sliver name.

Configured via `LeanCodeLintConfig.applicationPrefix`:

```dart
import 'package:leancode_lint/plugin.dart';

final plugin = LeanCodeLintPlugin(
  name: 'my_lints',
  config: LeanCodeLintConfig(applicationPrefix: 'Lncd'),
);
```

</details>

<details>
<summary><code>start_comments_with_space</code></summary>

### `start_comments_with_space`

**DO** start comments/docs with an empty space.

**BAD:**

```dart
//some comment
///some doc
```

**GOOD:**

```dart
// some comment
/// some doc
```

#### Configuration

None.

</details>

<details>
<summary><code>use_design_system_item</code></summary>

### `use_design_system_item`

**AVOID** using items disallowed by the design system.

This rule has to be configured to do anything. The rule will highlight forbidden usages and suggest alternatives preferred by the design system.

#### Configuration

Configured via `LeanCodeLintConfig.designSystemItemReplacements`:

```dart
import 'package:leancode_lint/plugin.dart';

final plugin = LeanCodeLintPlugin(
  name: 'my_lints',
  config: LeanCodeLintConfig(
    designSystemItemReplacements: {
      'LncdText': [
        DesignSystemForbiddenItem(name: 'Text', packageName: 'flutter'),
        DesignSystemForbiddenItem(name: 'RichText', packageName: 'flutter'),
      ],
      'LncdScaffold': [
        DesignSystemForbiddenItem(name: 'Scaffold', packageName: 'flutter'),
      ],
    },
  ),
);

```

</details>

<details>
<summary><code>avoid_single_child_in_multi_child_widgets</code></summary>

### `avoid_single_child_in_multi_child_widgets`

**AVOID** using `Column`, `Row`, `Flex`, `Wrap`, `SliverList`, `MultiSliver`, `SliverChildListDelegate`, `SliverMainAxisGroup`, and `SliverCrossAxisGroup` with a single child.

**BAD:**

```dart
Widget build(BuildContext context) {
  return Column(
    children: [
      Container(),
    ],
  );
}
```

**GOOD:**

```dart
Widget build(BuildContext context) {
  return Container();
}
```

#### Configuration

None.

</details>

<details>
<summary><code>use_dedicated_media_query_methods</code></summary>

### `use_dedicated_media_query_methods`

**AVOID** using `MediaQuery.of` or `MediaQuery.maybeOf` to access only one property. Instead, prefer dedicated methods, for example `MediaQuery.paddingOf(context)`.

Dedicated methods offer better performance by minimizing unnecessary widget rebuilds.

**BAD:**

```dart
Widget build(BuildContext context) {
  final size = MediaQuery.of(context).size;
  return const SizedBox();
}
```

**GOOD:**

```dart
Widget build(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return const SizedBox();
}
```

#### Configuration

None.

</details>

<details>
<summary><code>use_align</code></summary>

### `use_align`

**DO** Use the Align widget instead of the Container widget with only the alignment parameter.

**BAD:**

```dart
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.bottomCenter,
      child: const SizedBox(),
    );
  }
}
```

**GOOD:**

```dart
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.bottomCenter,
      child: SizedBox(),
    );
  }
}
```

#### Configuration

None

</details>

<details>
<summary><code>use_padding</code></summary>

### `use_padding`

**DO** Use Padding widget instead of the Container widget with only the margin parameter

**BAD:**

```dart
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.all(10),
      child: const SizedBox(),
    );
  }
}
```

**GOOD:**

```dart
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(10),
      child: SizedBox(),
    );
  }
}
```

#### Configuration

None

</details>

<details>
<summary><code>prefer_center_over_align</code></summary>

### `prefer_center_over_align`

**DO** Use the Center widget instead of the Align widget with the alignment parameter set to Alignment.center

**BAD:**

```dart
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Align(
      child: SizedBox(),
    );
  }
}
```

**GOOD:**

```dart
class MyWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(),
    );
  }
}
```

#### Configuration

None

</details>

<details>
<summary><code>prefer_equatable_mixin</code></summary>

### `prefer_equatable_mixin`

**DO** mix in `Equatable` instead of extending it.

A class can extend only one other class, so extending `Equatable` rules out extending anything else, now or later.
Mixing it in gives the same `==`, `hashCode` and `toString` without that limit.
See [felangel/equatable#160](https://github.com/felangel/equatable/issues/160).

Since `equatable` 2.1.0, `Equatable` can be used as a mixin and `EquatableMixin`
is deprecated. This lint suggests mixing in `Equatable` directly when the package
depends on `equatable` 2.1.0 or higher, and falls back to suggesting `EquatableMixin`
for older versions.

**BAD:**

```dart
import 'package:equatable/equatable.dart';

class Foobar extends Equatable {
  const Foobar(this.value);

  final int value;

  @override
  List<Object?> get props => [value];
}
```

**GOOD:**

```dart
import 'package:equatable/equatable.dart';

// `equatable` >= 2.1.0
class Foobar with Equatable {
  const Foobar(this.value);

  final int value;

  @override
  List<Object?> get props => [value];
}

// `equatable` < 2.1.0
class Foobar with EquatableMixin {
  const Foobar(this.value);

  final int value;

  @override
  List<Object?> get props => [value];
}
```

#### Configuration

None.

</details>

<details>
<summary><code>missing_equatable_props</code></summary>

### `missing_equatable_props`

**DO** include every non-static field of an `Equatable`/`EquatableMixin` class in its `props` getter. When the class extends another Equatable-shaped class whose `props` getter is concrete, `super.props` must also be referenced so inherited fields participate in equality. `super.props` is not required when the superclass chain declares no fields, since it can only be empty.

The lint only fires when `props` is defined as a list literal (e.g. `=> [a, b]` or `{ return [a, b]; }`) so it can safely reason about the contents. If the list contains expressions the rule cannot enumerate (other spreads, `if`/`for` elements, method calls, …) it silently skips the class to avoid false positives.

The `Add all missing entries to props` quick fix inserts the missing entries — `super.props` at the start of the list, missing fields at the end, preserving declaration order.

**BAD:**

```dart
import 'package:equatable/equatable.dart';

class Foobar with EquatableMixin {
  const Foobar(this.a, this.b);

  final int a;
  final int b;

  @override
  List<Object?> get props => [a];
}

class FoobarChild extends Foobar {
  const FoobarChild(super.a, super.b, this.c);

  final int c;

  @override
  List<Object?> get props => [c];
}
```

**GOOD:**

```dart
import 'package:equatable/equatable.dart';

class Foobar with EquatableMixin {
  const Foobar(this.a, this.b);

  final int a;
  final int b;

  @override
  List<Object?> get props => [a, b];
}

class FoobarChild extends Foobar {
  const FoobarChild(super.a, super.b, this.c);

  final int c;

  @override
  List<Object?> get props => [super.props, c];
}
```

#### Configuration

None.

</details>

<details>
<summary><code>prefer_abstract_final_class</code></summary>

### `prefer_abstract_final_class`

**PREFER** declaring a static-members-only holder as an `abstract final class` instead of using a private constructor to prevent instantiation.

The lint fires only on a plain `class` with at least one static member whose sole constructor is a private, empty `_()` guarding against instantiation. To stay conservative it skips classes with any other constructor or factory, any instance member, a non-trivial `_()` (parameters, initializers, redirection or body), an existing class modifier, or an `extends`/`with`/`implements` clause.

The `Convert to an abstract final class` quick fix marks the class `abstract final` and removes the redundant private constructor.

**BAD:**

```dart
class MyConstants {
  MyConstants._();

  static const foo = 1;
}
```

**GOOD:**

```dart
abstract final class MyConstants {
  static const foo = 1;
}
```

#### Configuration

None.

</details>

<details>
<summary><code>prefer_future_pause</code></summary>

### `prefer_future_pause`

**PREFER** `Future.pause` over `Future.delayed` without a computation.

`Future.delayed` is meant to run a computation after a delay. When there is
nothing to run, `Future.pause` says that the code only waits, and it doesn't
need a type argument.

The rule skips:

- delays whose result may be used, because the result of `Future.pause` is
  `void`. A `Future<void>` is always reported, but a `Future<dynamic>` or
  `Future<Object?>` only when its result is discarded, as in
  `await Future.delayed(duration);`. Other types, such as
  `Future<int?>.delayed(duration)`, are never reported.
- libraries with a language version lower than 3.13, where `Future.pause` is not
  available
- zero-duration delays that
  [`prefer_pump_event_queue`](#prefer_pump_event_queue) reports, when that rule
  is enabled

The `Replace with 'Future.pause'` quick fix replaces the call.

**BAD:**

```dart
await Future<void>.delayed(const Duration(seconds: 1));
```

**GOOD:**

```dart
await Future.pause(const Duration(seconds: 1));
await Future.delayed(const Duration(seconds: 1), fetchData);
```

#### Configuration

None.

</details>

<details>
<summary><code>prefer_pump_event_queue</code></summary>

### `prefer_pump_event_queue`

**PREFER** `pumpEventQueue()` over a zero-duration wait in tests.

A zero-duration `Future.delayed` or `Future.pause` lets the event loop turn only
once. A test that uses it to wait for a longer chain of asynchronous work passes
or fails depending on how many turns that work happens to take.
`pumpEventQueue()`, available in both `package:test` and `package:flutter_test`,
turns the event loop 20 times by default.

Only waits directly inside the callbacks of `test`, `testWidgets`, `setUp`,
`tearDown`, `patrolTest`, `blocTest` and similar functions, or of
`tester.runAsync`, are reported. Elsewhere in a test file, for example in a fake
or a stubbed answer, the wait may simulate asynchronous work. Waiting longer
there can break the tests that use it, so prefer `Future.pause()` in such code.

Only files in a package's test directories (`test`, `integration_test`,
`test_driver`, `testing`, `patrol_test`) are checked.

The `Replace with 'pumpEventQueue()'` quick fix replaces the call and adds the
import when it is missing. Because it waits longer, it can break a test that
checks an intermediate state.

**BAD:**

```dart
test('emits the loaded state', () async {
  cubit.load();
  await Future<void>.delayed(Duration.zero);

  expect(cubit.state, isA<Loaded>());
});
```

**GOOD:**

```dart
test('emits the loaded state', () async {
  cubit.load();
  await pumpEventQueue();

  expect(cubit.state, isA<Loaded>());
});
```

#### Configuration

None.

</details>

<details>
<summary><code>prefer_dot_shorthand</code></summary>

### `prefer_dot_shorthand`

**PREFER** dot shorthands over type names when the context type already
determines the type.

When an expression has a context type, for example the type of the parameter
it is passed to or the declared return type of the function it is returned
from, a dot shorthand resolves against that type. This rule reports a static
member, an enum value, or a constructor that is written with its type name
even though the context type is the same type, so the type name is redundant.

The rule determines the context type from where the expression appears:

- an argument of an invocation, `super(...)`, `this(...)`, an enum value, or
  an extension override, and an index (`map[Key.a]`); when the parameter's
  type comes from a type argument that is inferred, only if the context type
  determines it (`Style s = await Future.value(Style.plain)`)
- a variable initializer (including an overriding field without a type), a
  field initializer in a constructor, a default value, and the right-hand side
  of an assignment, a compound assignment (`+=`), or a pattern declaration
- a `return` statement, `=>` body, `yield` or `yield*`, using the declared
  return type, or for a function literal, the return type of its context type;
  in an `async` function, `T` of a `Future<T>` or `FutureOr<T>` return type,
  and in a generator, `T` of an `Iterable<T>` or `Stream<T>` return type
- the right operand of an operator, both operands of `??`, and the operands of
  `!`, `&&` and `||`
- a condition (`if`, `while`, `do`, `for`, `assert`, `?:`, `when`, and
  collection `if`)
- a constant pattern and a relational pattern
- a branch of `?:` or a switch expression, a parenthesized expression, an
  `await` operand, and the target of a cascade
- a field of a record literal with a record context type (but not
  `FutureOr` of a record type, such as an `async` function returning
  `Future<(Style, int)>`)
- an element of a list, set, or map literal with explicit type arguments or a
  context type, including inside `if`, `for`, `?` and spreads, and the
  iterable of a `for`-`in` or `await for` loop with a typed loop variable
- the start of a selector chain, using the context type of the whole chain
  (`Duration.zero.abs()`)

Explicit type arguments are only removed when they are the same as the context
type's, and never at the start of a selector chain, which is inferred without
the context type. Nothing inside annotations is reported, because some tools
(for example `package:test`) parse annotations themselves and do not support
dot shorthands.

The `Replace with a dot shorthand` quick fix removes the type name, or replaces
it with `.new` for an unnamed constructor.

**BAD:**

```dart
Widget build(BuildContext context) => Align(
  alignment: Alignment.center,
  child: Padding(padding: EdgeInsets.all(8)),
);
```

**GOOD:**

```dart
Widget build(BuildContext context) => Align(
  alignment: .center,
  child: Padding(padding: .all(8)),
);
```

#### Configuration

Disabled by default. Enable it in `analysis_options.yaml`:

```yaml
plugins:
  leancode_lint:
    version: ^27.1.0
    diagnostics:
      prefer_dot_shorthand: true
```

The kinds of members that are reported can be configured via
`LeanCodeLintConfig.preferDotShorthand`. All of them are enabled by default:

```dart
import 'package:leancode_lint/plugin.dart';

final plugin = LeanCodeLintPlugin(
  name: 'my_lints',
  config: LeanCodeLintConfig(
    preferDotShorthand: PreferDotShorthandConfig(
      unnamedConstructors: true, // Key(1)
      namedConstructors: true, // Key.named(1)
      staticMembers: false, // int.parse(s), double.infinity
      enumValues: true, // Alignment.center
    ),
  ),
);
```

</details>

<details>
<summary><code>localized_semantics_label</code></summary>

### `localized_semantics_label`

**DO** use localized strings for text read by screen readers.

A screen reader reads a hardcoded label exactly as it is written, in a single
language. This rule reports a string literal with text in it that is passed as:

- a `semanticsLabel`, `semanticLabel` or `imageSemanticLabel` argument of any
  widget or function, which covers `Text`, `Icon`, `Image`, `FadeInImage` and
  design system widgets
- `label`, `value`, `increasedValue`, `decreasedValue`, `hint`, `tooltip`,
  `onTapHint` or `onLongPressHint` of `Semantics`, `SemanticsProperties`,
  `SemanticsHintOverrides` or `CustomSemanticsAction`

A literal is reported when its own text contains anything other than
whitespace, so `'${l10n.price}: $amount'` and `'42'` are reported, while
`'$count'`, `'$title\n$value'` and `''` are fine. Every branch of `?:`, `??`
and `switch` expressions is checked. Files in a package's test directories (`test`, `integration_test`,
`test_driver`, `testing`, `patrol_test`) are not checked, since tests often pass
hardcoded labels to find widgets by them.

**BAD:**

```dart
Text('/', semanticsLabel: 'BreadCrumbSeparator');
Semantics(label: 'Cart', child: cart);
```

**GOOD:**

```dart
Text('/', semanticsLabel: l10n.breadcrumbSeparator);
Semantics(label: l10n.cart, child: cart);
```

#### Configuration

Disabled by default. Enable it in `analysis_options.yaml`:

```yaml
plugins:
  leancode_lint:
    version: ^28.1.0
    diagnostics:
      localized_semantics_label: true
```

</details>

<details>
<summary><code>icon_only_button_requires_label</code></summary>

### `icon_only_button_requires_label`

**DO** give icon-only buttons a label for screen readers.

An `Icon` has no semantics of its own unless it has a `semanticLabel`, so a
button that only contains an icon is announced just as "button", or not at
all. This rule reports an `Icon` without a `semanticLabel` that is:

- the `icon` or `selectedIcon` of an `IconButton` without a `tooltip`
- the `child` of a `FloatingActionButton` without a `tooltip`
- the `child` of an `InkWell`, `InkResponse` or `GestureDetector` that doesn't
  set `excludeFromSemantics: true`

This includes an icon picked in that slot by a `?:` or `switch` expression. An
empty string literal passed directly, such as `tooltip: ''`, counts as no
label.

It isn't reported when the tappable widget is wrapped, in the same widget
expression, in a `Tooltip` or a `Semantics` with a `label`. Only a wrapper
reached through `child` arguments counts: one around a `Row` of buttons, or a
`ListTile` with a button in `leading`, doesn't, since one label can't name
several buttons.

**BAD:**

```dart
IconButton(onPressed: close, icon: Icon(Icons.close));
GestureDetector(onTap: close, child: Icon(Icons.close));
```

**GOOD:**

```dart
IconButton(onPressed: close, tooltip: l10n.close, icon: Icon(Icons.close));
GestureDetector(
  onTap: close,
  child: Icon(Icons.close, semanticLabel: l10n.close),
);
```

#### Configuration

Disabled by default. Enable it in `analysis_options.yaml`:

```yaml
plugins:
  leancode_lint:
    version: ^28.1.0
    diagnostics:
      icon_only_button_requires_label: true
```

</details>

<details>
<summary><code>hint_overrides_require_hint</code></summary>

### `hint_overrides_require_hint`

**DO** set `hint` together with `onTapHint` or `onLongPressHint`.

`onTapHint` and `onLongPressHint` (and `SemanticsProperties.hintOverrides`)
only change the hint Android reads for an action ("double tap to ..."). iOS
always ignores them, so without a `hint` VoiceOver users get no hint at all.
This rule reports them on a `Semantics` or `SemanticsProperties` without a
`hint`.

**BAD:**

```dart
Semantics(onTapHint: l10n.openCart, onTap: openCart, child: cart);
```

**GOOD:**

```dart
Semantics(
  hint: l10n.opensTheCart,
  onTapHint: l10n.openCart,
  onTap: openCart,
  child: cart,
);
```

#### Configuration

Disabled by default. Enable it in `analysis_options.yaml`:

```yaml
plugins:
  leancode_lint:
    version: ^28.1.0
    diagnostics:
      hint_overrides_require_hint: true
```

</details>

<details>
<summary><code>avoid_empty_semantics_label</code></summary>

### `avoid_empty_semantics_label`

**AVOID** passing an empty string as a label for screen readers.

An empty label is never a clear way to hide something from screen readers:

- on an `Image` or a `FadeInImage`, screen readers still stop on the image,
  with nothing to announce
- on a `Text`, it hides the text, which `ExcludeSemantics` says clearly
- on a `Semantics`, it does nothing: the child is still read
- on an `Icon`, it does nothing: an icon without a label is already hidden

A `TextSpan` without a `recognizer` isn't checked: there `semanticsLabel: ''`
hides one piece of rich text, such as a decorative bullet, and a span has no
other way to do it. A span with a `recognizer` is checked, since screen readers
stop on it as a link.

This rule reports an empty or whitespace-only string literal passed as a
`semanticsLabel`, `semanticLabel` or `imageSemanticLabel` argument of any widget
or function, or as the `label` of `Semantics` or `SemanticsProperties`. Every
branch of `?:`, `??` and `switch` expressions is checked. Test files are checked
too.

A `tooltip` isn't checked: `tooltip: ''` leaves a button without a label only
when nothing else in it has one, and when a custom widget or a variable is
passed as its `child` or `icon`, the rule can't tell.
[`icon_only_button_requires_label`](#icon_only_button_requires_label) reports
`IconButton(icon: Icon(Icons.close), tooltip: '')`.

**BAD:**

```dart
Image.asset('assets/divider.png', semanticLabel: '');
Text('•', semanticsLabel: '');
Icon(Icons.star, semanticLabel: isDecorative ? '' : l10n.favorite);
```

**GOOD:**

```dart
Image.asset('assets/divider.png', excludeFromSemantics: true);
ExcludeSemantics(child: Text('•'));
Icon(Icons.star, semanticLabel: isDecorative ? null : l10n.favorite);
```

#### Configuration

Disabled by default. Enable it in `analysis_options.yaml`:

```yaml
plugins:
  leancode_lint:
    version: ^28.1.0
    diagnostics:
      avoid_empty_semantics_label: true
```

</details>

## Disabling custom lint rules

To disable a particular custom lint rule, set the rule to false in `analysis_options.yaml`. For example, to disable `prefix_widgets_returning_slivers`:

```yaml
plugins:
  leancode_lint:
    version: ^20.0.0
    diagnostics:
      prefix_widgets_returning_slivers: false
```

## Assists

Assists are IDE refactorings not related to a particular issue. They can be triggered by placing your cursor over a relevant piece of code and opening the code actions dialog. For instance, in VSCode this is done with <kbd>ctrl</kbd>+<kbd>.</kbd> or <kbd>⌘</kbd>+<kbd>.</kbd>.

See linked source code containing explanation in dart doc.

- [Convert positional to named formal](./lib/src/assists/convert_positional_to_named_formal.dart)
- [Convert record into nominal type](./lib/src/assists/convert_record_into_nominal_type.dart)
- [Convert iterable map to collection-for](./lib/src/assists/convert_iterable_map_to_collection_for.dart)

---

## 🛠️ Maintained by LeanCode

<div align="center">

  [<img src="https://leancodepublic.blob.core.windows.net/public/wide.png" alt="LeanCode Logo" height="100" />][leancode-landing]

</div>

This package is built with 💙 by **[LeanCode][leancode-landing]**.
We are **top-tier experts** focused on Flutter Enterprise solutions.

### Why LeanCode?

- **Creators of [Patrol][patrol-landing]** – the next-gen testing framework for Flutter.

- **Production-Ready** – We use this package in apps with millions of users.
- **Full-Cycle Product Development** – We take your product from scratch to long-term maintenance.

<div align="center">
  <br />

  **Need help with your Flutter project?**

  [**👉 Hire our team**][leancode-estimate]
  &nbsp;&nbsp;•&nbsp;&nbsp;
  [Check our other packages][leancode-packages]

</div>

[pub-badge]: https://img.shields.io/pub/v/leancode_lint
[pub-badge-link]: https://pub.dev/packages/leancode_lint
[banner-img]: https://raw.githubusercontent.com/leancodepl/flutter_corelibrary/refs/heads/master/packages/leancode_lint/doc/imgs/banner.png
[leancode-landing]: https://leancode.co/?utm_source=github.com&utm_medium=referral&utm_campaign=leancode-lint
[leancode-estimate]: https://leancode.co/get-estimate?utm_source=github.com&utm_medium=referral&utm_campaign=leancode-lint
[leancode-packages]: https://pub.dev/packages?q=publisher%3Aleancode.co&sort=downloads
[patrol-landing]: https://patrol.leancode.co/?utm_source=github.com&utm_medium=referral&utm_campaign=leancode-lint
