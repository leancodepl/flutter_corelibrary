# Unreleased

- Add new custom lints:
  - [`prefer_future_pause`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#prefer_future_pause), which reports `Future.delayed` without a computation whose result isn't used and offers a quick fix that replaces it with `Future.pause`.
  - [`prefer_pump_event_queue`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#prefer_pump_event_queue), which reports a zero-duration `Future.delayed` or `Future.pause` directly inside a test callback and offers a quick fix that replaces it with `pumpEventQueue()`.
  - [`bloc_class_modifiers`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#bloc_class_modifiers), which reports a state, event or presentation event class of a Bloc/Cubit that isn't `sealed` when it has subtypes, or `final` when it doesn't.
  - [`bloc_const_constructors`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#bloc_const_constructors), which reports a state, event or presentation event class of a Bloc/Cubit without a const unnamed constructor, unless something in the class rules it out, and offers a quick fix.
  - [`bloc_related_classes_equatable`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#bloc_related_classes_equatable), which reports a state, event or presentation event of a Bloc/Cubit without value equality and offers a quick fix that mixes in `Equatable`.
- Add new opt-in accessibility lints. They are disabled by default.
  - [`localized_semantics_label`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#localized_semantics_label), which reports a string literal with hardcoded text passed as screen reader text (`semanticsLabel`, `semanticLabel`, `imageSemanticLabel`, and the text arguments of `Semantics`).
  - [`icon_only_button_requires_label`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#icon_only_button_requires_label), which reports an `Icon` without a `semanticLabel` that is the only content of an `IconButton` or `FloatingActionButton` without a `tooltip`, or of an `InkWell`, `InkResponse` or `GestureDetector`.
  - [`hint_overrides_require_hint`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#hint_overrides_require_hint), which reports `onTapHint` or `onLongPressHint` on `Semantics`, and `hintOverrides` on `SemanticsProperties`, without a `hint`. iOS ignores hint overrides, so VoiceOver users would get no hint.
  - [`avoid_empty_semantics_label`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#avoid_empty_semantics_label), which reports an empty string passed as a label for screen readers (`semanticsLabel`, `semanticLabel`, `imageSemanticLabel`, and the `label` of `Semantics`). On an `Image` it leaves an empty stop for screen readers, elsewhere it hides text unclearly or does nothing.
- Fix [`prefer_dot_shorthand`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#prefer_dot_shorthand):
  - not reporting the right operand of an operator other than `==`, `!=` and `??`, such as `Version.parse(s)` in `version < Version.parse(s)`.
  - missing many places where a dot shorthand can be used, such as `super(...)` arguments, patterns, `await`, collections, records and selector chains (`Duration.zero.abs()`).
  - reporting expressions nested in annotation arguments.
  - reporting expressions nested in the right operand of `==` and `!=`, such as `(Style.plain)`.
  - reporting the default value of an untyped primary constructor parameter.
  - treating `Key.new(1)` as a named constructor.
- Add a quick fix for [`catch_parameter_names`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#catch_parameter_names) that renames the parameter and its usages.
- Don't offer the "convert iterable map to collection-for" assist on a nullable iterable or after a `?.` earlier in the chain, where the result didn't compile.
- [`bloc_subclasses_naming`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#bloc_subclasses_naming) also reports classes that implement or mix in a state, event or presentation event, not only those that extend it, and no longer treats SDK types such as `Object` as one.
- Add `LeanCodeLintConfig.blocSubclassesNaming` with `allowSubjectPrefix`, which makes [`bloc_subclasses_naming`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#bloc_subclasses_naming) also allow the naming used in the `bloc` documentation, such as `MyInitial` for a state of `MyCubit`.
- Remove the `path`, `source_span` and `yaml` dependencies.

# 28.0.0

- Add new custom lints:
  - [`avoid_shadowed_extension_members`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#avoid_shadowed_extension_members), which reports an extension member that an instance member of the extension's `on` type shadows: the instance member always wins, so the extension member is only reachable through an explicit extension override.
  - [`prefer_dot_shorthand`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#prefer_dot_shorthand), which reports a static member, enum value or constructor written with its type name when the context type already determines it, and offers a quick fix. It is disabled by default. The kinds of members it reports can be configured via `LeanCodeLintConfig.preferDotShorthand`.
  - [`cognitive_complexity`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#cognitive_complexity), which reports functions whose cognitive complexity is over a configurable maximum (15 by default). It is disabled by default.
- The "convert record into nominal type" assist now shapes the generated class after the lints enabled for the file, so that the result doesn't trip [`use_primary_constructors`](https://dart.dev/tools/linter-rules/use_primary_constructors), [`use_declaring_parameters`](https://dart.dev/tools/linter-rules/use_declaring_parameters), [`empty_container_bodies`](https://dart.dev/tools/linter-rules/empty_container_bodies) or [`unnecessary_type_name_in_constructor`](https://dart.dev/tools/linter-rules/unnecessary_type_name_in_constructor).
- Require `analyzer: '>=13.1.0 <15.0.0'`
- Fix [`use_design_system_item`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#use_design_system_item) not reporting forbidden items used via dot shorthands (e.g. `.new()`, `.fromARGB()`, `.staticMember`).
- Fix [`use_design_system_item`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#use_design_system_item) reporting forbidden items twice when accessed through an import prefix (e.g. `m.Colors.red`).

# 27.0.0

- Support Dart 3.13
- Enable the following lints:
  - [`async_return_with_no_await`](https://dart.dev/tools/linter-rules/async_return_with_no_await)
  - [`empty_container_bodies`](https://dart.dev/tools/linter-rules/empty_container_bodies)
  - [`initialize_in_field_declaration`](https://dart.dev/tools/linter-rules/initialize_in_field_declaration)
  - [`unnecessary_const_in_enum_constructor`](https://dart.dev/tools/linter-rules/unnecessary_const_in_enum_constructor)
  - [`unnecessary_primary_constructor_body`](https://dart.dev/tools/linter-rules/unnecessary_primary_constructor_body)
  - [`unnecessary_type_name_in_constructor`](https://dart.dev/tools/linter-rules/unnecessary_type_name_in_constructor)
  - [`use_declaring_parameters`](https://dart.dev/tools/linter-rules/use_declaring_parameters)
  - [`use_primary_constructors`](https://dart.dev/tools/linter-rules/use_primary_constructors)
- Remove deprecated lints:
  - [`avoid_private_typedef_functions`](https://dart.dev/tools/linter-rules/avoid_private_typedef_functions)
  - [`one_member_abstracts`](https://dart.dev/tools/linter-rules/one_member_abstracts)
  - [`unnecessary_await_in_return`](https://dart.dev/tools/linter-rules/unnecessary_await_in_return)

# 26.3.0

- Update [`avoid_context_read_in_build`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#avoid_context_read_in_build) to exempt `BuildContext`-taking closures that don't return a `Widget` (e.g. a provider's `create`), since they run once rather than on every rebuild.
- Support Dart 3.13 primary constructors:
  - [`missing_equatable_props`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#missing_equatable_props) now requires fields declared by a primary constructor's declaring parameters to be listed in `props`, and recognizes `super.props` as needed when the superclass declares its fields in a primary constructor.
  - [`constructor_parameters_and_fields_should_have_the_same_order`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#constructor_parameters_and_fields_should_have_the_same_order) now treats fields declared by a primary constructor as coming before the fields declared in the class body.
  - [`avoid_build_context_in_blocs`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#avoid_build_context_in_blocs) now reports `BuildContext` parameters declared in a Bloc/Cubit's primary constructor.
  - [`prefer_abstract_final_class`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#prefer_abstract_final_class) now recognizes a private `._()` primary constructor as an instantiation guard, and its fix removes it from the class header.
  - The "convert to a named formal parameter" assist now preserves the parameter's own declaration (e.g. a primary constructor's declaring `final int x` or a `super.x` parameter) instead of always producing `this.`-prefixed parameters.

# 26.2.0

- Update [`prefer_equatable_mixin`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#prefer_equatable_mixin) to suggest mixing in `Equatable` directly when the linted package depends on `equatable` 2.1.0 or higher, where `EquatableMixin` is deprecated.
- Update [`missing_equatable_props`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#missing_equatable_props) to not report a missing `super.props` when the superclass chain declares no fields, and so its `props` is empty.

# 26.1.0

- Require `analyzer: '>=13.0.0 <15.0.0'`

# 26.0.0

- Add new custom lints:
  - [`avoid_direct_collection_equality_checks`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#avoid_direct_collection_equality_checks)
  - [`avoid_context_read_in_build`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#avoid_context_read_in_build)
  - [`avoid_build_context_in_blocs`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#avoid_build_context_in_blocs)

# 25.0.0

- Add new custom lint [`prefer_abstract_final_class`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#prefer_abstract_final_class)

# 24.0.0

- Add new custom lints:
  - [`avoid_catch_error`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#avoid_catch_error)
  - [`missing_equatable_props`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#missing_equatable_props)
  - [`never_discard_build_context`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#never_discard_build_context)
- Replace usages of members deprecated in the analyzer.

# 23.0.0

- **Breaking:** Require `analyzer` ^13.0.0.

# 22.0.1

- Fix false positive in `bloc_related_class_naming` when using generics.

# 22.0.0

- Add new custom lints:
  - [`prefer_equatable_mixin`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#prefer_equatable_mixin)
  - [`bloc_related_class_naming`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#bloc_related_class_naming)
  - [`bloc_subclasses_naming`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#bloc_subclasses_naming)
- Enable the following lints:
  - [`always_use_package_imports`](https://dart.dev/tools/linter-rules/always_use_package_imports)

# 21.0.0

- Support Flutter 3.41 and Dart 3.11
- Enable the following lints:
  - [`simplify_variable_pattern`](https://dart.dev/tools/linter-rules/simplify_variable_pattern)
  - [`no_literal_bool_comparisons`](https://dart.dev/tools/linter-rules/no_literal_bool_comparisons)
- Remove deprecated lints:
  - [`avoid_null_checks_in_equality_operators`](https://dart.dev/tools/linter-rules/avoid_null_checks_in_equality_operators)
  - [`prefer_final_parameters`](https://dart.dev/tools/linter-rules/prefer_final_parameters)
  - [`use_if_null_to_convert_nulls_to_bools`](https://dart.dev/tools/linter-rules/use_if_null_to_convert_nulls_to_bools)

# 20.0.2

- Fix: Support entries with spaces in `use_design_system_item`.

# 20.0.1

- Add the `example/` directory with default and custom configuration examples.

# 20.0.0

- **Breaking:** Migrate from custom_lint to the analysis server plugin.
  See the [README](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint) for instructions on how to use the plugin.
- **Breaking:** Require `analyzer` ^10.0.0.
- **Breaking:** Require Dart 3.10.
- Add configurable names for the `catch_parameter_names` rule. Defaults remain `err` and `st`.
- Move implementation files into the `src` directory.

# 19.0.1

- fix: Make `prefer_center_over_align` not crash in non-Flutter packages.

# 19.0.0

- Support `analyzer` 8.1.0
- Support `custom_lint_builder` 0.8.1
- Enable the following lints:
  - [`prefer_center_over_align`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#prefer_center_over_align)

# 18.0.0

- chore: Refactor lint codes to use built-in positional parameters.
- Support Flutter 3.35 and Dart 3.9
- Enable the following lints:
  - [`switch_on_type`](https://dart.dev/tools/linter-rules/switch_on_type)
  - [`unnecessary_unawaited`](https://dart.dev/tools/linter-rules/unnecessary_unawaited)
  - [`use_dedicated_media_query_methods`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#use_dedicated_media_query_methods)
  - [`use_align`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#use_align)
  - [`use_padding`](https://github.com/leancodepl/flutter_corelibrary/tree/master/packages/leancode_lint#use_padding)
- Disable the [`omit_obvious_property_types`](https://dart.dev/tools/linter-rules/omit_obvious_property_types) lint due to conflict with [`type_annotate_public_apis`](https://dart.dev/tools/linter-rules/type_annotate_public_apis) ([Dart SDK issue #60642](https://github.com/dart-lang/sdk/issues/60642))

# 17.0.0

- Support Flutter 3.32 and Dart 3.8
- Enable the following lints:
  - [`unnecessary_ignore`](https://dart.dev/tools/linter-rules/unnecessary_ignore)
  - [`use_null_aware_elements`](https://dart.dev/tools/linter-rules/use_null_aware_elements)

# 16.0.0

- Support Flutter 3.29 and Dart 3.7
- Enable the following lints:
  - [`strict_top_level_inference`](https://dart.dev/tools/linter-rules/strict_top_level_inference)
  - [`unnecessary_underscores`](https://dart.dev/tools/linter-rules/unnecessary_underscores)
  - [`omit_obvious_property_types`](https://dart.dev/tools/linter-rules/omit_obvious_property_types)
  - [`unnecessary_async`](https://dart.dev/tools/linter-rules/unnecessary_async)
  - [`unsafe_variance`](https://dart.dev/tools/linter-rules/unsafe_variance)
- Remove the following lints which have been removed from Dart:
  - [`package_api_docs`](https://dart.dev/tools/linter-rules/package_api_docs)
  - [`unsafe_html`](https://dart.dev/tools/linter-rules/unsafe_html)
- Disable the [`require_trailing_commas`](https://dart.dev/tools/linter-rules/require_trailing_commas) lint as it conflicts with Dart 3.7 formatter (<https://github.com/dart-lang/sdk/issues/60119>).

# 15.1.0

- Support `analyzer` 7.0.0

# 15.0.0

- Enable the following lints:
  - [`use_truncating_division`](https://dart.dev/tools/linter-rules/use_truncating_division)
  - [`avoid_futureor_void`](https://dart.dev/tools/linter-rules/avoid_futureor_void)
  - [`omit_obvious_local_variable_types`](https://dart.dev/tools/linter-rules/omit_obvious_local_variable_types)
- Disable the [`omit_local_variable_types`](https://dart.dev/tools/linter-rules/omit_local_variable_types)

# 14.4.0

- Support Flutter 3.27 and Dart 3.6

# 14.3.0

- Support `custom_lint` 0.7.0

# 14.2.0

- Remove deprecated `division_optimization` hint

# 14.1.0

- Allow usage of a forbidden item in a `hide` combinator in `use_design_system_item`

# 14.0.0

- Bump minimum Dart version to 3.5
- Enable the following lints:
  - [`unintended_html_in_doc_comment`](https://dart.dev/lints/unintended_html_in_doc_comment)
  - [`invalid_runtime_check_with_js_interop_types`](https://dart.dev/lints/invalid_runtime_check_with_js_interop_types)
  - [`document_ignores`](https://dart.dev/lints/document_ignores)
- Disable the [`avoid_positional_boolean_parameters`](https://dart.dev/tools/linter-rules/avoid_positional_boolean_parameters) lint

# 13.0.0

- Bump minimum Dart version to 3.4
- Enable the following lints:
  - [`unnecessary_library_name`](https://dart.dev/tools/linter-rules/unnecessary_library_name)
  - [`missing_code_block_language_in_doc_comment`](https://dart.dev/tools/linter-rules/missing_code_block_language_in_doc_comment)

# 12.1.0

- Treat `HookWidget` as a new hook context. This should remove some false positives in `avoid_conditional_hooks` and catch new cases in `hook_widget_does_not_use_hooks`.

# 12.0.0

- Remove deprecated `import_of_legacy_library_into_null_safe` error code

# 11.0.0

- Treat `HookConsumer` and `HookConsumerWidget` from `package:hooks_riverpod` as hook widgets

# 10.0.0

- Bump `custom_lint_builder` dependency to 0.6.2

# 9.0.0

- Disable lints deprecated in Dart 3.3.0
- Bump minimum Dart version to 3.3
- Enable custom lint `avoid_single_child_in_multi_child_widgets` for `Column`, `Row`, `Flex`, `Wrap`, `SliverList`, `MultiSliver`, `SliverChildListDelegate`, `SliverMainAxisGroup`, and `SliverCrossAxisGroup`
- Fix `avoid_conditional_hooks` false positive

# 8.0.0

- Enable the following lints:
  - [`annotate_redeclares`](https://dart.dev/tools/linter-rules/annotate_redeclares)
  - [`use_build_context_synchronously`](https://dart.dev/tools/linter-rules/use_build_context_synchronously)

# 7.0.0+1

- Change package description on pub.dev and in README

# 7.0.0

- Implement LeanCode custom lints

# 6.0.0

- Enable the following lints:
  - [`no_self_assignments`](https://dart.dev/tools/linter-rules/no_self_assignments)
  - [`no_wildcard_variable_uses`](https://dart.dev/tools/linter-rules/no_wildcard_variable_uses)
- Remove deprecated rules `iterable_contains_unrelated_type` and `list_remove_unrelated_type`
- Bump minimum Dart version to 3.1

# 5.0.0

- Elevate level of all infos to warning except for:
  - [`deprecated_member_use_from_same_package`](https://dart.dev/tools/linter-rules/deprecated_member_use_from_same_package)
  - [`deprecated_export_use`](https://dart.dev/tools/diagnostic-messages#deprecated_export_use)
  - [`deprecated_member_use`](https://dart.dev/tools/diagnostic-messages#deprecated_member_use)
  - `hack`
  - `todo`
  - `undone`

# 4.0.0+2

- Add `analysis` and `lints` topics to pubspec

# 4.0.0+1

- Remove lint [`library_private_types_in_public_api`](https://dart.dev/tools/linter-rules/library_private_types_in_public_api) which was accidentally enabled

# 4.0.0

- Enable the following lints:
  - [`implicit_reopen`](https://dart.dev/tools/linter-rules/implicit_reopen)
  - [`unnecessary_breaks`](https://dart.dev/tools/linter-rules/unnecessary_breaks)
  - [`type_literal_in_constant_pattern`](https://dart.dev/tools/linter-rules/type_literal_in_constant_pattern)
  - [`invalid_case_patterns`](https://dart.dev/tools/linter-rules/invalid_case_patterns)
  - [`deprecated_member_use_from_same_package`](https://dart.dev/tools/linter-rules/deprecated_member_use_from_same_package)
- Remove the deprecated lint [`enable_null_safety`](https://dart.dev/tools/linter-rules/enable_null_safety)
- Bump minimum Dart version to 3.0
- Remove dependence on `flutter_lints`

# 3.0.0

- Migrate from `analyzer.strong-mode.{implicit-casts,implicit-dynamic}` to `analyzer.language.{strict-casts,strict-inference,strict-raw-types}` which might report new warnings

# 2.1.0

- Enable the following lints:
  - [`collection_methods_unrelated_type`](https://dart.dev/tools/linter-rules/collection_methods_unrelated_type)
  - [`combinators_ordering`](https://dart.dev/tools/linter-rules/combinators_ordering)
  - [`dangling_library_doc_comments`](https://dart.dev/tools/linter-rules/dangling_library_doc_comments)
  - [`enable_null_safety`](https://dart.dev/tools/linter-rules/enable_null_safety)
  - [`library_annotations`](https://dart.dev/tools/linter-rules/library_annotations)
  - [`unnecessary_library_directive`](https://dart.dev/tools/linter-rules/unnecessary_library_directive)
  - [`use_string_in_part_of_directives`](https://dart.dev/tools/linter-rules/use_string_in_part_of_directives)

# 2.0.0+1

- Fix broken changelog (#90)

# 2.0.0

- **Breaking:** Remove the `unawaited()` function which is provided by Dart
  since 2.14 (#88)
- Disable the `discarded_futures` lint (#87)
- Disable the deprecated `invariant_booleans` lint (#86)

# 1.3.0

- Enable the following lints:
  - [`discarded_futures`](https://dart.dev/tools/linter-rules/discarded_futures)
  - [`unnecessary_to_list_in_spreads`](https://dart.dev/tools/linter-rules/unnecessary_to_list_in_spreads)
  - [`unnecessary_null_aware_operator_on_extension_on_nullable`](https://dart.dev/tools/linter-rules/unnecessary_null_aware_operator_on_extension_on_nullable)

# 1.2.1

- Disable the following lints:
  - [use_build_context_synchronously](https://dart.dev/tools/linter-rules/use_build_context_synchronously)
  - [library_private_types_in_public_api](https://dart.dev/tools/linter-rules/library_private_types_in_public_api)

# 1.2.0

- Enable the following lints:
  - [use_super_parameters](https://dart.dev/tools/linter-rules/use_super_parameters)
  - [use_enums](https://dart.dev/tools/linter-rules/use_enums)
  - [null_check_on_nullable_type_parameter](https://dart.dev/tools/linter-rules/null_check_on_nullable_type_parameter)
- Bump minimum Dart version to 2.17.

# 1.1.0

- Enable the following lints:
  - [avoid_final_parameters](https://dart.dev/tools/linter-rules/avoid_final_parameters)
  - [conditional_uri_does_not_exist](https://dart.dev/tools/linter-rules/conditional_uri_does_not_exist)
  - [literal_only_boolean_expressions](https://dart.dev/tools/linter-rules/literal_only_boolean_expressions)
  - [no_leading_underscores_for_library_prefixes](https://dart.dev/tools/linter-rules/no_leading_underscores_for_library_prefixes)
  - [no_leading_underscores_for_local_identifiers](https://dart.dev/tools/linter-rules/no_leading_underscores_for_local_identifiers)
  - [secure_pubspec_urls](https://dart.dev/tools/linter-rules/secure_pubspec_urls)
  - [sized_box_shrink_expand](https://dart.dev/tools/linter-rules/sized_box_shrink_expand)
  - [unnecessary_constructor_name](https://dart.dev/tools/linter-rules/unnecessary_constructor_name)
  - [unnecessary_late](https://dart.dev/tools/linter-rules/unnecessary_late)

# 1.0.2

- Remove dependency on `flutter`
- Update README to differentiate between app and package projects

# 1.0.1+1

- Improve explanation in README on why one might want to add `leancode_lint` as
  a normal dependency instead of dev dependency when using Dart version < 2.14

# 1.0.1

- Disable the following lints:
  - [prefer_final_parameters](https://dart.dev/tools/linter-rules/prefer_final_parameters)
  - [library_private_types_in_public_api](https://dart.dev/tools/linter-rules/library_private_types_in_public_api)
- Fix warning with `package:flutter_lints/flutter.yaml` not being found

# 1.0.0

- Initial release
