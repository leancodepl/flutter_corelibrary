# Example

Shows the API endpoint the app uses. Before running it, create the native
projects with `flutter create .` and set up the `app://` links as described in
the [`app_links` README](https://pub.dev/packages/app_links).

Then close the app and open it with a link that overrides the endpoint, for
example on Android:

```sh
adb shell "am start -a android.intent.action.VIEW -d 'app://app/override?apiAddress=https%3A%2F%2Flocal.example.com'"
```
