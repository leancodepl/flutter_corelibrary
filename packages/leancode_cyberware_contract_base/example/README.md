# Example

A Flutter app in an iframe that talks to its host page:

- the button in the app shows a message on the host page,
- the button on the host page changes the app's background.

Run it and open `host.html` instead of the default page:

```sh
flutter run -d web-server --web-port 8080
# Open http://localhost:8080/host.html
```

- `web/host.html` is the host page.
- `lib/contract.dart` has the methods both sides can call.
- `lib/main.dart` connects to the host and shows the connection's state.
