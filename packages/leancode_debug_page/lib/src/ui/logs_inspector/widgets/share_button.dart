import 'package:material_ui/material_ui.dart';

class const ShareButton({
  super.key,
  required final void Function(Rect sharePositionOrigin) onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: () {
        final box = context.findRenderObject()! as RenderBox;
        onPressed(box.localToGlobal(Offset.zero) & box.size);
      },
      child: const Icon(Icons.share),
    );
  }
}
