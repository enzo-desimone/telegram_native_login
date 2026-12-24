# telegram_native_login example

Logs in with your own bot on all the platforms:

```sh
flutter run --dart-define=TELEGRAM_CLIENT_ID=123456789
```

Register these in the **Login Widget** settings of the bot in
[@BotFather](https://t.me/botfather) first:

| Platform       | What to register                                                       |
| -------------- | ---------------------------------------------------------------------- |
| Android        | `dev.telegram_native_login_example`, and your debug SHA-256 fingerprint |
| iOS, macOS     | The bundle ID of the target, and your Team ID                          |
| Web            | The origin printed by `flutter run`. Fix the port with `--web-port`    |
| Windows, Linux | `http://localhost:53682`                                               |

On Android, iOS and macOS the redirect URI is
`telegram-native-login-example://login`.
