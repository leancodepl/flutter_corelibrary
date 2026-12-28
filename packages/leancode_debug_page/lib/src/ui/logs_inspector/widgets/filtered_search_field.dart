import 'package:flutter/widgets.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/widgets/labeled_dropdown.dart';
import 'package:leancode_debug_page/src/ui/logs_inspector/widgets/search_field.dart';

class const FilteredSearchField<T>({
  super.key,
  required final String initialPhrase,
  required final ValueChanged<String> onPhraseChanged,
  required final T initialFilterValue,
  required final List<DropdownOption<T>> filterOptions,
  required final ValueChanged<T?> onFilterChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          flex: 3,
          child: SearchField(
            initialPhrase: initialPhrase,
            onChanged: onPhraseChanged,
          ),
        ),
        Flexible(
          flex: 2,
          child: LabeledDropdown<T>(
            title: const Text('by'),
            initialValue: initialFilterValue,
            onChanged: onFilterChanged,
            options: filterOptions,
          ),
        ),
      ],
    );
  }
}
