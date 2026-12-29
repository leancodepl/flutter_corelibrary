<div align="center">

[![Banner][banner-img]][leancode-landing]

</div>

# cqrs

[![cqrs pub.dev badge][pub-badge]][pub-badge-link]
[![][build-badge]][build-badge-link]
[![][codecov-badge]][codecov-badge-link]

A library for convenient communication with CQRS-compatible backends, using queries and commands.

## Installation

```sh
dart pub add cqrs
```

## Queries, commands and operations

In CQRS, reading data and changing it are separate requests. Each request is a class with the data to send, and `Cqrs` has a method for each kind:

| Kind | What it does | Send it with | On success you get |
| --- | --- | --- | --- |
| `Query<T>` | Reads data and changes nothing | `cqrs.get(query)` | `QuerySuccess<T>` with the data |
| `Command` | Changes something and returns no data | `cqrs.run(command)` | `CommandSuccess` |
| `Operation<T>` | Changes something and returns data | `cqrs.perform(operation)` | `OperationSuccess<T>` with the data |

Prefer queries and commands. Use an operation when the caller needs data that only the change itself can give, such as a payment link for a new order.

## Usage

Create a `Cqrs` with an HTTP client and the address of your backend:

```dart
// The client should authenticate the requests and refresh the tokens,
// like the one from package:login_client does.
//
// Remember about the trailing slash, as otherwise resolved paths may be
// invalid.
final cqrs = Cqrs(loginClient, Uri.parse('https://flowers.garden/api/'));
```

Then send a query and handle its result. The methods don't throw when a request fails, they return a failure with the reason:

```dart
final result = await cqrs.get(const AllFlowers(page: 1));

switch (result) {
  case QuerySuccess(:final data):
    print('Got ${data.length} flowers');
  case QueryFailure(error: QueryError.network):
    print('No connection');
  case QueryFailure(:final error):
    print('Something failed: $error');
}
```

Operations work the same way, with `OperationSuccess`, `OperationFailure` and `OperationError`. See the [example][example] for a complete program with all three kinds.

### Validation errors

The backend can reject a command because of the data in it. The result is then a `CommandFailure` with `CommandError.validation` and a list of `ValidationError`s. Each one has:

- `code`: a number that identifies the error,
- `message`: a description for developers, not for showing to users,
- `propertyName`: the command's property that caused the error.

Check for the codes you want to handle with `hasError` and `hasErrorForProperty`:

```dart
final result = await cqrs.run(const AddFlower(name: '', pretty: true));

switch (result) {
  case CommandSuccess():
    print('Added a flower');
  case CommandFailure() when result.hasError(AddFlower.nameRequired):
    print('A flower needs a name');
  case CommandFailure(isInvalid: true, :final validationErrors):
    print('Invalid data: $validationErrors');
  case CommandFailure(:final error):
    print('Something failed: $error');
}
```

### Middlewares

A middleware sees every result before you do. Use it for things that should work the same in the whole app, such as logging the user out when the backend rejects their token:

```dart
class LogoutMiddleware extends CqrsMiddleware {
  const LogoutMiddleware(this.logOut);

  final Future<void> Function() logOut;

  @override
  Future<QueryResult<T>> handleQueryResult<T>(QueryResult<T> result) async {
    if (result case QueryFailure(error: QueryError.authentication)) {
      await logOut();
    }

    return result;
  }
}
```

Pass it in `Cqrs(middlewares: [...])` or add it later with `addMiddleware`. Override `handleCommandResult` and `handleOperationResult` to cover commands and operations too.

## Creating queries and commands

### With the contracts generator

If your backend is built with the [LeanCode CoreLibrary][corelibrary], don't write these classes by hand. [`leancode_contracts_generator`][contracts-generator] creates them from the backend's C# contracts, including the validation error codes:

```sh
dart pub add leancode_contracts
dart pub add --dev leancode_contracts_generator json_serializable build_runner

# Create a config file, once
dart run leancode_contracts_generator init

# Generate the contracts, every time they change
dart run leancode_contracts_generator
dart run build_runner build
```

It needs the .NET SDK. See [its documentation][contracts-generator] for the setup.

### By hand

`cqrs` doesn't depend on the generator, so you can also write the classes yourself. `getFullName` returns the name the backend knows the request by, and `resultFactory` turns the JSON response into your type:

```dart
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

class AddFlower implements Command {
  const AddFlower({required this.name, required this.pretty});

  static const nameRequired = 1;

  final String name;
  final bool pretty;

  @override
  String getFullName() => 'AddFlower';

  @override
  Map<String, dynamic> toJson() => {'Name': name, 'Pretty': pretty};
}
```

Every request is a `POST` with the class as JSON, sent to `query/`, `command/` or `operation/` followed by the full name, for example `https://flowers.garden/api/query/AllFlowers`.

---

## 🛠️ Maintained by LeanCode
<div align="center">

  [<img src="https://leancodepublic.blob.core.windows.net/public/wide.png" alt="LeanCode Logo" height="100" />][leancode-landing]

</div>

This package is built with 💙 by **[LeanCode][leancode-landing]**.
We are **top-tier experts** focused on Flutter Enterprise solutions.

### Why LeanCode?

- **Creators of [Patrol][patrol-landing]** – the next-gen testing framework for Flutter.

- **Production-Ready** – We use this package in apps with millions of users.
- **Full-Cycle Product Development** – We take your product from scratch to long-term maintenance.

<div align="center">
  <br />

  **Need help with your Flutter project?**

  [**👉 Hire our team**][leancode-estimate]
  &nbsp;&nbsp;•&nbsp;&nbsp;
  [Check our other packages][leancode-packages]

</div>

[pub-badge]: https://img.shields.io/pub/v/cqrs
[pub-badge-link]: https://pub.dev/packages/cqrs
[build-badge]: https://img.shields.io/github/actions/workflow/status/leancodepl/flutter_corelibrary/cqrs-test.yml?branch=master
[build-badge-link]: https://github.com/leancodepl/flutter_corelibrary/actions/workflows/cqrs-test.yml
[codecov-badge]: https://img.shields.io/codecov/c/gh/leancodepl/flutter_corelibrary?flag=cqrs
[codecov-badge-link]: https://codecov.io/gh/leancodepl/flutter_corelibrary
[banner-img]: https://raw.githubusercontent.com/leancodepl/flutter_corelibrary/refs/heads/master/packages/cqrs/doc/imgs/banner.png
[leancode-landing]: https://leancode.co/?utm_source=github.com&utm_medium=referral&utm_campaign=cqrs
[leancode-estimate]: https://leancode.co/get-estimate?utm_source=github.com&utm_medium=referral&utm_campaign=cqrs
[leancode-packages]: https://pub.dev/packages?q=publisher%3Aleancode.co&sort=downloads
[patrol-landing]: https://patrol.leancode.co/?utm_source=github.com&utm_medium=referral&utm_campaign=cqrs
[example]: https://github.com/leancodepl/flutter_corelibrary/blob/master/packages/cqrs/example/main.dart
[corelibrary]: https://github.com/leancodepl/corelibrary
[contracts-generator]: https://pub.dev/packages/leancode_contracts_generator
