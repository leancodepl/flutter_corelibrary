import 'package:flutter/widgets.dart';
import 'package:leancode_debug_page/src/ui/typography.dart';

class const MapView({super.key, required final Map<Object, Object> map})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DefaultTextStyle.merge(
      style: DebugPageTypography.medium,
      child: Table(
        children: map.entries.map((entry) {
          return TableRow(
            children: [
              Text(entry.key.toString()),
              Text(entry.value.toString()),
            ],
          );
        }).toList(),
      ),
    );
  }
}
