import 'package:analyzer/dart/ast/ast.dart';
import 'package:leancode_lint/src/type_checker.dart';
import 'package:leancode_lint/src/utils.dart';

/// Whether [node] declares a `StatelessWidget`, a `State` or a `HookWidget`.
bool isWidgetClass(ClassDeclaration node) =>
    switch (node.declaredFragment?.element) {
      final element? => const TypeChecker.any([
        .fromName('StatelessWidget', packageName: 'flutter'),
        .fromName('State', packageName: 'flutter'),
        .fromName('HookWidget', packageName: 'flutter_hooks'),
      ]).isSuperOf(element),
      _ => false,
    };

/// Returns the `build` method declared in [node], if any.
MethodDeclaration? getBuildMethod(ClassDeclaration node) => switch (node.body) {
  BlockClassBody(:final members) =>
    members.whereType<MethodDeclaration>().firstWhereOrNull(
      (member) => member.name.lexeme == 'build',
    ),
  _ => null,
};
