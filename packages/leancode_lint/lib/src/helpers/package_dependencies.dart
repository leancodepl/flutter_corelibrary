import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/analysis_rule/pubspec.dart';
// `PubPackage`, the only way to reach the parsed pubspec of the package owning
// a file, has no public equivalent. The SDK's own
// `depend_on_referenced_packages` reaches for it the same way.
// ignore: implementation_imports
import 'package:analyzer/src/workspace/pub.dart';
import 'package:analyzer/workspace/workspace.dart';
import 'package:meta/meta.dart';

extension PackageDependencies on ResolvedCorrectionProducer {
  /// Whether the package of the file being fixed declares a direct dependency
  /// on [packageName]. See [packageDependsOn].
  bool dependsOnPackage(String packageName) => packageDependsOn(
    packageName,
    package: sessionHelper.session.analysisContext.contextRoot.workspace
        .findPackageFor(file),
    filePath: file,
  );
}

/// Whether [package] declares a direct dependency on [packageName], as seen
/// from the file at [filePath].
///
/// A transitive dependency does not count: an import of it resolves today, but
/// breaks as soon as the intermediate package stops depending on
/// [packageName]. The package config cannot tell the two apart, hence the
/// pubspec. Dev dependencies count only outside the package's public
/// directories, since code that ships to consumers cannot rely on them.
///
/// This mirrors how the SDK's `depend_on_referenced_packages` answers the very
/// same question.
@visibleForTesting
bool packageDependsOn(
  String packageName, {
  required WorkspacePackage? package,
  required String filePath,
}) {
  if (package is! PubPackage) {
    return false;
  }
  final pubspec = package.pubspec;
  if (pubspec == null) {
    return false;
  }

  bool declares(Iterable<PubspecDependency>? dependencies) =>
      dependencies?.any((dep) => dep.name?.text == packageName) ?? false;

  return declares(pubspec.dependencies) ||
      (!_isInPublicDir(filePath, package) && declares(pubspec.devDependencies));
}

/// Mirrors `isInPublicDir` from the SDK's linter.
bool _isInPublicDir(String filePath, WorkspacePackage package) {
  final pathContext = package.root.provider.pathContext;
  String inRoot(List<String> parts) =>
      pathContext.joinAll([package.root.path, ...parts]);

  return pathContext.isWithin(inRoot(['lib']), filePath) ||
      pathContext.isWithin(inRoot(['bin']), filePath) ||
      filePath == inRoot(['hook', 'build.dart']) ||
      filePath == inRoot(['hook', 'link.dart']);
}
