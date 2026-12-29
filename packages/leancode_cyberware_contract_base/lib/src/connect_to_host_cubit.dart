import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:leancode_cyberware_contract_base/src/result.dart';
import 'package:leancode_cyberware_contract_base/src/url_params.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:web/web.dart' as web;

/// Configuration options for [ConnectToHostCubit].
class const ConnectToHostCubitOptions<TRemoteMethods, THostMethods>({
  /// A function that establishes the connection and returns the host methods.
  required final Future<ConnectToHostResult<THostMethods>> Function() connect,

  /// The contract version implemented by remote.
  required final String contractVersion,

  /// A semver range of host contract versions this remote is compatible with.
  required final String contractVersionRange,
}) {
  /// Creates options for [ConnectToHostCubit].
  this;
}

/// A [Cubit] that manages the lifecycle of connecting to a host application
/// from within an iframe.
class ConnectToHostCubit<TRemoteMethods, THostMethods>(
  final ConnectToHostCubitOptions<TRemoteMethods, THostMethods> _options,
) extends Cubit<ConnectToHostState<THostMethods>> {
  /// Creates a [ConnectToHostCubit]. Call [connect] to connect to the host.
  this : super(ConnectToHostStateIdle<THostMethods>());

  void Function()? _destroy;

  /// Attempts to connect to the host application.
  ///
  /// Does nothing if the app is not running inside an iframe or if the host
  /// contract version is missing or incompatible.
  Future<void> connect() async {
    // `window.parent == window` means this page is top-level, not inside an iframe.
    if (identical(web.window.parent, web.window)) {
      return;
    }

    final hostVersion = UrlParamsBase.contractVersion;
    if (hostVersion == null || hostVersion.isEmpty) {
      return;
    }

    final range = VersionConstraint.parse(_options.contractVersionRange);
    Version hostVer;
    try {
      hostVer = Version.parse(hostVersion);
    } catch (_) {
      emit(
        ConnectToHostStateIncompatible<THostMethods>(
          hostVersion,
          _options.contractVersion,
        ),
      );
      return;
    }
    if (!range.allows(hostVer)) {
      emit(
        ConnectToHostStateIncompatible<THostMethods>(
          hostVersion,
          _options.contractVersion,
        ),
      );
      return;
    }

    try {
      final result = await _options.connect();

      if (!isClosed) {
        _destroy = result.destroy;

        switch (result) {
          case ConnectToHostResultConnected(:final host):
            emit(ConnectToHostStateConnected<THostMethods>(host));
          case ConnectToHostResultError(:final error):
            emit(ConnectToHostStateError<THostMethods>(error));
        }
      }
    } catch (err) {
      if (!isClosed) {
        emit(ConnectToHostStateError<THostMethods>(err));
      }
    }
  }

  @override
  Future<void> close() {
    _destroy?.call();
    return super.close();
  }
}

/// Base state for the host connection lifecycle.
sealed class const ConnectToHostState<THostMethods>() with Equatable;

/// Initial idle state before any connection attempt.
final class const ConnectToHostStateIdle<THostMethods>()
    extends ConnectToHostState<THostMethods> {
  /// Creates an idle state.
  this;

  @override
  List<Object?> get props => [];
}

/// Successfully connected to the host.
final class const ConnectToHostStateConnected<THostMethods>(
  /// The host methods available after a successful connection.
  final THostMethods host,
) extends ConnectToHostState<THostMethods> {
  /// Creates a connected state with the given [host] methods.
  this;

  @override
  List<Object?> get props => [host];
}

/// The host and remote contract versions are incompatible.
final class const ConnectToHostStateIncompatible<THostMethods>(
  /// The version reported by the host.
  final String hostVersion,

  /// The version expected by the remote.
  final String remoteVersion,
) extends ConnectToHostState<THostMethods> {
  /// Creates an incompatible state with the mismatched versions.
  this;

  @override
  List<Object?> get props => [hostVersion, remoteVersion];
}

/// An error occurred while connecting to the host.
final class const ConnectToHostStateError<THostMethods>(
  /// The error that occurred during the connection attempt.
  final Object error,
) extends ConnectToHostState<THostMethods> {
  /// Creates an error state with the given [error].
  this;

  @override
  List<Object?> get props => [error];
}
