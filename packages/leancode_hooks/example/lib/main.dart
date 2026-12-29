import 'package:bloc/bloc.dart';
import 'package:leancode_hooks/leancode_hooks.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp(home: FlowersPage()));

/// Searches for flowers. The state is the list of names that match.
class FlowersCubit() extends Cubit<List<String>> {
  this : super(_flowers);

  static const _flowers = ['Daisy', 'Lily', 'Orchid', 'Rose', 'Tulip'];

  void search(String query) => emit([
    for (final flower in _flowers)
      if (flower.toLowerCase().contains(query.toLowerCase())) flower,
  ]);
}

class const FlowersPage({super.key}) extends HookWidget {
  @override
  Widget build(BuildContext context) {
    // Creates the cubit once and closes it with the widget.
    final cubit = useBloc(FlowersCubit.new);
    // Rebuilds the widget when the cubit's state changes.
    final flowers = useBlocState(cubit);

    // Searches only after the user stops typing for a moment.
    final debounce = useDebounce(const Duration(milliseconds: 300));

    final focusNode = useFocusNode();
    final isFocused = useFocused(focusNode);

    // Focuses the search field after the first frame.
    usePostFrameEffect(focusNode.requestFocus);

    return Scaffold(
      appBar: AppBar(title: const Text('Flowers')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              focusNode: focusNode,
              decoration: InputDecoration(
                hintText: isFocused ? 'Type a name' : 'Search',
              ),
              onChanged: (query) => debounce(() => cubit.search(query)),
            ),
          ),
          for (final flower in flowers) ListTile(title: Text(flower)),
        ],
      ),
    );
  }
}
