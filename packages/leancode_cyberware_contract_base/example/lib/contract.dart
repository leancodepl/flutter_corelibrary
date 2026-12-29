/// The contract between the host page and this app.
///
/// In a real project, `@leancodepl/cyberware-contract-generator-dart` generates
/// these types from a schema shared with the host page.
library;

import 'dart:js_interop';

import 'package:leancode_cyberware_contract_base/leancode_cyberware_contract_base.dart';

/// Methods that this app can call on the host page.
extension type HostMethods._(JSObject _) implements JSObject {
  external JSPromise<JSAny?> showNotification(NotificationParams params);
}

extension type NotificationParams._(JSObject _) implements JSObject {
  external factory({required String message});
}

/// Methods that the host page can call on this app.
extension type RemoteMethods._(JSObject _) implements JSObject {
  external factory({required JSFunction setColor});
}

extension type SetColorParams._(JSObject _) implements JSObject {
  external int get color;
}

Future<ConnectToHostResult<HostMethods>> connectToHost(
  RemoteMethods methods,
) async {
  final result = await connectToHostRaw<HostMethods>(methods);
  return result.toTyped((host) => host);
}
