# 🤝 Contributing

Contributions, feature requests and bug reports are welcome: [open an issue](https://github.com/enzo-desimone/telegram_native_login/issues).

## Where things are

| Platform           | Code                          | How it logs in                                                       |
| ------------------ | ----------------------------- | -------------------------------------------------------------------- |
| Android            | `android/` (Kotlin)           | OAuth 2.0 with PKCE, in the Telegram app or in a Custom Tab          |
| iOS, macOS         | `darwin/` (Swift)             | OAuth 2.0 with PKCE, in the Telegram app or in the system sheet      |
| Web                | `lib/src/platform/web/`       | Telegram's official web library                                      |
| Windows, Linux     | `lib/src/platform/desktop/`   | The same library, on [a page](doc/login-page.md) opened in the browser |

Dart talks to Kotlin and Swift through [Pigeon](https://pub.dev/packages/pigeon). After editing `pigeons/messages.dart`, regenerate the bindings:

```bash
dart run pigeon --input pigeons/messages.dart
```

The flow follows the one of Telegram's official SDKs for [iOS](https://github.com/TelegramMessenger/telegram-login-ios) and [Android](https://github.com/TelegramMessenger/telegram-login-android).

## Tests

```bash
dart format .
flutter analyze
flutter test
flutter test --platform chrome test/web_telegram_native_login_test.dart
(cd example && flutter test)
```

The tests of the native code run from the example. Build it once before, with `flutter build apk` or `flutter build ios --simulator`:

```bash
(cd example/android && ./gradlew :telegram_native_login:testDebugUnitTest)
(cd example/ios && xcodebuild test -workspace Runner.xcworkspace -scheme Runner \
  -destination 'platform=iOS Simulator,name=iPhone 17')
```
