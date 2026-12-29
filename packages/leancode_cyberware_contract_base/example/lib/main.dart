import 'dart:js_interop';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:leancode_cyberware_contract_base/leancode_cyberware_contract_base.dart';
import 'package:leancode_cyberware_contract_base_example/contract.dart';
import 'package:material_ui/material_ui.dart';

typedef HostCubit = ConnectToHostCubit<RemoteMethods, HostMethods>;

void main() {
  final color = ValueNotifier(Colors.white);

  // The host page calls this to change the background.
  final methods = RemoteMethods(
    setColor: ((SetColorParams params) {
      color.value = Color(params.color);
    }).toJS,
  );

  runApp(
    BlocProvider(
      create: (context) => HostCubit(
        ConnectToHostCubitOptions(
          connect: () => connectToHost(methods),
          contractVersion: '1.0.0',
          contractVersionRange: '^1.0.0',
        ),
      )..connect(),
      child: MaterialApp(home: HomePage(color: color)),
    ),
  );
}

class const HomePage({super.key, required final ValueNotifier<Color> color})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: color,
      builder: (context, color, child) =>
          Scaffold(backgroundColor: color, body: child),
      child: Center(
        child: BlocBuilder<HostCubit, ConnectToHostState<HostMethods>>(
          builder: (context, state) => switch (state) {
            ConnectToHostStateIdle() => const Text('Not connected'),
            ConnectToHostStateConnected(:final host) => FilledButton(
              onPressed: () => host.showNotification(
                NotificationParams(message: 'Hello from Flutter!'),
              ),
              child: const Text('Notify the host'),
            ),
            ConnectToHostStateIncompatible(
              :final hostVersion,
              :final remoteVersion,
            ) =>
              Text('The host uses $hostVersion, this app uses $remoteVersion'),
            ConnectToHostStateError(:final error) => Text('Error: $error'),
          },
        ),
      ),
    );
  }
}
