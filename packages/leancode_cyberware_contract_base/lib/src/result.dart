import 'dart:js_interop';

/// Result of a raw (JS-level) host connection attempt.
sealed class const RawConnectToHostResult<TJSHostMethods extends JSObject>(
  /// Tears down the connection and releases resources.
  final JSFunction destroy,
) {
  /// Creates a [RawConnectToHostResult] with the given [destroy] callback.
  this;

  /// Converts this raw result into a typed [ConnectToHostResult] by applying
  /// [wrapHost] to the underlying JS host proxy.
  ConnectToHostResult<THostMethods> toTyped<THostMethods>(
    THostMethods Function(TJSHostMethods) wrapHost,
  ) {
    return switch (this) {
      RawConnectToHostResultConnected(:final host, :final destroy) =>
        ConnectToHostResultConnected(
          wrapHost(host),
          // ignore: unnecessary_lambdas Tear-offs of external extension interop member 'callAsFunction' are disallowed.
          () => destroy.callAsFunction(),
        ),
      RawConnectToHostResultError(:final error, :final destroy) =>
        ConnectToHostResultError<THostMethods>(
          error,
          // ignore: unnecessary_lambdas Tear-offs of external extension interop member 'callAsFunction' are disallowed.
          () => destroy.callAsFunction(),
        ),
    };
  }
}

/// A successful raw connection carrying the JS [host] proxy.
final class const RawConnectToHostResultConnected<
  TJSHostMethods extends JSObject
>(
  /// The JS interop proxy exposing the host methods.
  final TJSHostMethods host,
  super.destroy,
) extends RawConnectToHostResult<TJSHostMethods> {
  /// Creates a connected result with the JS [host] proxy and [destroy] callback.
  this;
}

/// A failed raw connection carrying the [error].
final class const RawConnectToHostResultError<TJSHostMethods extends JSObject>(
  /// The error that occurred during connection.
  final Object error,
  super.destroy,
) extends RawConnectToHostResult<TJSHostMethods> {
  /// Creates an error result with the given [error] and [destroy] callback.
  this;
}

/// Result of a typed host connection attempt.
sealed class const ConnectToHostResult<THostMethods>(
  /// Tears down the connection and releases resources.
  final void Function() destroy,
) {
  /// Creates a [ConnectToHostResult] with the given [destroy] callback.
  this;
}

/// A successful typed connection carrying the [host] methods.
final class const ConnectToHostResultConnected<THostMethods>(
  /// The typed host methods proxy.
  final THostMethods host,
  super.destroy,
) extends ConnectToHostResult<THostMethods> {
  /// Creates a connected result with the typed [host] and [destroy] callback.
  this;
}

/// A failed typed connection carrying the [error].
final class const ConnectToHostResultError<THostMethods>(
  /// The error that occurred during connection.
  final Object error,
  super.destroy,
) extends ConnectToHostResult<THostMethods> {
  /// Creates an error result with the given [error] and [destroy] callback.
  this;
}
