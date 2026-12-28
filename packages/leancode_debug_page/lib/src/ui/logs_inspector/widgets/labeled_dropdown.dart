import 'package:material_ui/material_ui.dart';

typedef DropdownOption<T> = ({T? value, String label});

class const LabeledDropdown<T>({
  super.key,
  required final Widget title,
  required final List<DropdownOption<T>> options,
  required final ValueChanged<T?> onChanged,
  final T? initialValue,
}) extends StatefulWidget {
  @override
  State<StatefulWidget> createState() {
    return _LabeledDropdownState<T>();
  }
}

class _LabeledDropdownState<T>() extends State<LabeledDropdown<T>> {
  T? _selectedValue;

  @override
  void initState() {
    super.initState();
    _selectedValue = widget.initialValue;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        widget.title,
        const SizedBox(width: 20),
        Expanded(
          child: DropdownButton<T>(
            isExpanded: true,
            value: _selectedValue,
            onChanged: (value) {
              setState(() => _selectedValue = value);
              widget.onChanged(value);
            },
            items: widget.options
                .map(
                  (item) => DropdownMenuItem<T>(
                    value: item.value,
                    child: Text(item.label),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}
