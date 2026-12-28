import 'package:flutter/widgets.dart';
import 'package:leancode_debug_page/leancode_debug_page.dart';
import 'package:leancode_debug_page/src/ui/debug_page_button.dart';

/// Shows the debug page's entry button above [child] when
/// [DebugPageController.showEntryButton] is set.
///
/// Wrap the app widget with it.
class const DebugPageOverlay({
  super.key,
  required final DebugPageController _controller,

  /// The widget to show the entry button above, usually the app widget.
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      // The default value for alignment is AlignmentDirectional.topStart, which
      // needs a Directionality ancestor, which we do not want, hence
      // Alignment.center
      alignment: Alignment.center,
      fit: StackFit.passthrough,
      children: [
        child,
        ValueListenableBuilder(
          valueListenable: _controller.isOpen,
          builder: (context, isOpen, child) {
            if (_controller.showEntryButton && !isOpen) {
              return child!;
            }

            return const SizedBox();
          },
          child: DebugPageButton(controller: _controller),
        ),
      ],
    );
  }
}
