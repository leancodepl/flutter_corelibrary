// Copyright (c) 2017, the Dart project authors.  Please see the AUTHORS file
// for details. All rights reserved. Use of this source code is governed by a
// BSD-style license that can be found in the LICENSE file.

// Adapted from source_gen's TypeChecker.

import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

/// Checks whether elements and types are, or derive from, a class known by its
/// name and package, such as Flutter's `StatelessWidget`, without having to
/// resolve that class.
abstract class const TypeChecker._() {
  /// Matches what any of [checkers] matches.
  const factory any(Iterable<TypeChecker> checkers) = _AnyChecker;

  /// Matches an element named [name], declared in the package [packageName] or
  /// in the `dart:` library it names, such as `dart:ui`, if given.
  ///
  /// Unlike matching the declaring library's URI, this does not depend on the
  /// file of the package that declares the element. The downside is that two
  /// elements of the same name in one package both match.
  const factory fromName(String name, {String? packageName}) = _NamedChecker;

  /// Whether [element] is the class this checker represents.
  bool isExactly(Element element);

  /// Whether [type] is the class this checker represents, with any type
  /// arguments. Always `false` for types without an element, such as function
  /// types.
  bool isExactlyType(DartType type) => switch (type.element) {
    final element? => isExactly(element),
    null => false,
  };

  /// Whether [element] is the class this checker represents, or extends,
  /// implements or mixes it in.
  bool isAssignableFrom(Element element) =>
      isExactly(element) ||
      (element is InterfaceElement && element.allSupertypes.any(isExactlyType));

  /// Whether [type] is the class this checker represents, or extends,
  /// implements or mixes it in.
  bool isAssignableFromType(DartType type) => switch (type.element) {
    final element? => isAssignableFrom(element),
    null => false,
  };

  /// Whether [element] extends the class this checker represents, directly or
  /// indirectly. Implemented interfaces and mixins do not count, see
  /// [isAssignableFrom].
  bool isSuperOf(Element element) {
    if (element is! InterfaceElement) {
      return false;
    }
    for (var type = element.supertype; type != null; type = type.superclass) {
      if (isExactlyType(type)) {
        return true;
      }
    }
    return false;
  }
}

class const _NamedChecker(final String _name, {final String? packageName})
    extends TypeChecker {
  this : super._();

  @override
  bool isExactly(Element element) {
    if (element.name != _name) {
      return false;
    }
    final package = packageName;
    if (package == null) {
      return true;
    }
    final library = element.library?.identifier;
    if (library == null) {
      return false;
    }
    return package.startsWith('dart:')
        ? library == package || library.startsWith('$package/')
        : library.startsWith('package:$package/');
  }
}

class const _AnyChecker(final Iterable<TypeChecker> _checkers)
    extends TypeChecker {
  this : super._();

  @override
  bool isExactly(Element element) => _checkers.any((c) => c.isExactly(element));
}
