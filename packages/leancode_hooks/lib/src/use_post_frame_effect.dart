import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// Registers [effect] to be run in
/// [WidgetsBinding.addPostFrameCallback].
///
/// By default the effect runs only after the first build. Pass [keys] to run it
/// again when any of them changes, or `null` to run it after every build.
void usePostFrameEffect(
  VoidCallback effect, {
  List<Object?>? keys = const [],
}) {
  useEffect(
    () {
      WidgetsBinding.instance.addPostFrameCallback((_) => effect());
      return null;
    },
    keys,
  );
}
