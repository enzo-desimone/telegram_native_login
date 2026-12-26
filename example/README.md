# 📟 telegram_native_login example

A telegram form from the days of the teleprinter: log in, and Telegram's answer is printed on strips of paper, on every platform and in every window size.

**👉 [Try it in your browser](https://vdes.it/telegram-native-login/demo/)**, with nothing to install.

<p align="center">
  <img src="telegram-native-login.png" alt="The example on a desktop, with the setup details, and on a phone, after a login" width="820" />
</p>

---

## 🚀 Run it with your bot

You need Flutter 3.47 or later.

1. Copy `bot.sample.json` to `bot.json`, which Git ignores, and write the values of your bot in it:

   | Value                         | Used by             | What it is                                                    |
   | ----------------------------- | ------------------- | ------------------------------------------------------------- |
   | `TELEGRAM_CLIENT_ID`          | All                 | The client ID that BotFather gives you                        |
   | `TELEGRAM_ANDROID_LOGIN_HOST` | Android             | The login domain that BotFather gives to your Android app     |
   | `TELEGRAM_APPLE_LOGIN_HOST`   | iOS, macOS          | The login domain that BotFather gives to your Apple app       |
   | `TELEGRAM_DESKTOP_LOGIN_PAGE` | Windows, Linux      | The address of [your login page](../README.md#windows-and-linux) |

2. Run the app:

   ```bash
   flutter run --dart-define-from-file=bot.json
   ```

3. Press **Show setup details**, and register in BotFather the values that it shows for this build.

Then, depending on the platform:

- **Android, Windows**: nothing else to do.
- **iOS, macOS**: open `Runner.xcworkspace`, in `ios/` or `macos/`, with Xcode. In **Signing & Capabilities** choose your team, and add the [associated domains](../README.md#ios-and-macos). If the bundle ID is not available, choose another one.
- **Linux**: install the [requirements of Flutter](https://docs.flutter.dev/platform-integration/linux/setup). The login page opens with `xdg-open`.
- **Web**: BotFather does not accept local addresses. Publish the app on a site with HTTPS, for instance at `https://example.com/demo/`:

  ```bash
  flutter build web --base-href /demo/ --dart-define-from-file=bot.json
  ```

---

## 🗂 Where to look

| File                                                       | What it shows                                                 |
| ---------------------------------------------------------- | ------------------------------------------------------------- |
| [`lib/main.dart`](lib/main.dart)                           | The configuration, the login, and what to do with every error |
| [`lib/src/telegram_form.dart`](lib/src/telegram_form.dart) | A screen that adapts from a small phone to an ultrawide monitor |
| [`test/widget_test.dart`](test/widget_test.dart)           | How to fake the login in your tests                           |
| [`login_page/`](login_page)                                | A login page for Windows and Linux with its own style, in three languages |

The page in `login_page/` is the one of VDES: before using it, replace the name, the logo and the contacts with yours.

The holes on the paper tape are not random: they spell what the app is doing, in ITA2, the code of real teleprinters.
