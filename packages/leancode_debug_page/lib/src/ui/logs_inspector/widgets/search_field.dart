import 'package:material_ui/material_ui.dart';

class const SearchField({
  super.key,
  required final String initialPhrase,
  required final ValueChanged<String> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: initialPhrase,
      onChanged: onChanged,
      decoration: const InputDecoration(
        border: UnderlineInputBorder(),
        labelText: 'Search',
        icon: Icon(Icons.search),
      ),
    );
  }
}
