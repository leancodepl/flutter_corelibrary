import 'package:material_ui/material_ui.dart';

class const RequestSharingConfiguration({required final bool includeResponse});

Future<RequestSharingConfiguration?> showShareRequestLogDialog(
  BuildContext context,
) {
  return showDialog<RequestSharingConfiguration>(
    context: context,
    builder: (context) => const _ShareRequestLogDialog(),
  );
}

class const _ShareRequestLogDialog() extends StatefulWidget {
  @override
  State<StatefulWidget> createState() {
    return _ShareRequestLogDialogState();
  }
}

class _ShareRequestLogDialogState() extends State<_ShareRequestLogDialog> {
  bool includeResponse = false;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CheckboxListTile(
              title: const Text('Include response'),
              value: includeResponse,
              onChanged: (value) =>
                  setState(() => includeResponse = value ?? false),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                    RequestSharingConfiguration(
                      includeResponse: includeResponse,
                    ),
                  );
                },
                child: const Text('Share'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
