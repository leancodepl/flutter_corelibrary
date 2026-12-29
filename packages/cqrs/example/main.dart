// This is a console program, so it prints its results.
// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:cqrs/cqrs.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A query: asks for data and doesn't change anything.
class AllFlowers implements Query<List<Flower>> {
  const AllFlowers({required this.page});

  final int page;

  @override
  String getFullName() => 'AllFlowers';

  @override
  List<Flower> resultFactory(dynamic json) => [
        for (final flower in json as List)
          Flower.fromJson(flower as Map<String, dynamic>),
      ];

  @override
  Map<String, dynamic> toJson() => {'Page': page};
}

/// A command: changes something and only says whether it succeeded.
class AddFlower implements Command {
  const AddFlower({required this.name, required this.pretty});

  /// The backend's code for an empty [name].
  static const nameRequired = 1;

  final String name;
  final bool pretty;

  @override
  String getFullName() => 'AddFlower';

  @override
  Map<String, dynamic> toJson() => {'Name': name, 'Pretty': pretty};
}

/// An operation: changes something and returns data.
class PickFlower implements Operation<Flower> {
  const PickFlower({required this.name});

  final String name;

  @override
  String getFullName() => 'PickFlower';

  @override
  Flower resultFactory(dynamic json) =>
      Flower.fromJson(json as Map<String, dynamic>);

  @override
  Map<String, dynamic> toJson() => {'Name': name};
}

class Flower {
  const Flower({required this.name, required this.pretty});

  Flower.fromJson(Map<String, dynamic> json)
      : name = json['Name'] as String,
        pretty = json['Pretty'] as bool;

  final String name;
  final bool pretty;
}

Future<void> main() async {
  // In an app, pass an HTTP client that authenticates the requests, and the
  // address of your backend. Remember about the trailing slash.
  final cqrs = Cqrs(
    MockClient(fakeBackend),
    Uri.parse('https://flowers.garden/api/'),
  );

  await addFlower(cqrs, const AddFlower(name: 'Daisy', pretty: true));
  await addFlower(cqrs, const AddFlower(name: '', pretty: false));

  switch (await cqrs.get(const AllFlowers(page: 1))) {
    case QuerySuccess(:final data):
      print('Flowers: ${data.map((flower) => flower.name).join(', ')}');
    case QueryFailure(:final error):
      print('Could not get the flowers: $error');
  }

  switch (await cqrs.perform(const PickFlower(name: 'Daisy'))) {
    case OperationSuccess(:final data):
      print('Picked: ${data.name}');
    case OperationFailure(:final error):
      print('Could not pick the flower: $error');
  }
}

Future<void> addFlower(Cqrs cqrs, AddFlower command) async {
  final result = await cqrs.run(command);

  switch (result) {
    case CommandSuccess():
      print('Added: ${command.name}');
    case CommandFailure() when result.hasError(AddFlower.nameRequired):
      print('A flower needs a name');
    case CommandFailure(:final error):
      print('Could not add the flower: $error');
  }
}

final _flowers = <Map<String, dynamic>>[
  {'Name': 'Rose', 'Pretty': true},
];

/// Stands in for a real backend, so that this example runs on its own.
Future<http.Response> fakeBackend(http.Request request) async {
  final body = jsonDecode(request.body) as Map<String, dynamic>;

  switch (request.url.path) {
    case '/api/query/AllFlowers':
      return http.Response(jsonEncode(_flowers), 200);

    case '/api/command/AddFlower':
      final errors = [
        if (body['Name'] == '')
          {
            'ErrorCode': AddFlower.nameRequired,
            'ErrorMessage': 'Name is required',
            'PropertyName': 'Name',
          },
      ];
      if (errors.isEmpty) {
        _flowers.add({'Name': body['Name'], 'Pretty': body['Pretty']});
      }
      return http.Response(
        jsonEncode({
          'WasSuccessful': errors.isEmpty,
          'ValidationErrors': errors,
        }),
        errors.isEmpty ? 200 : 422,
      );

    case '/api/operation/PickFlower':
      final flower = _flowers.firstWhere((f) => f['Name'] == body['Name']);
      _flowers.remove(flower);
      return http.Response(jsonEncode(flower), 200);

    default:
      return http.Response('', 404);
  }
}
