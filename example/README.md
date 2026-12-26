# 📟 telegram_native_login example

A telegram form from the days of the teleprinter: log in, and Telegram's answer is printed on strips of paper, on every platform and in every window size.

**👉 [Try it in your browser](https://vdes.it/telegram-native-login/demo/)**, with nothing to install.

<p align="center">
  <img src="https://raw.githubusercontent.com/enzo-desimone/telegram_native_login/main/example/telegram-native-login.png" alt="The example on a desktop, with the setup details, and on a phone, after a login" width="820" />
</p>

---

## 🚀 Run it

You need Flutter 3.47 or later. From this folder:

```bash
flutter run
```

The example comes with the demo bot of VDES. On **Windows and Linux** you can log in right away.

On the other platforms, Telegram only accepts the apps and the pages that are registered: Android checks the certificate that signed the app, iOS and macOS your Apple team, and the web the address of the page. There, use your own bot. On iOS and macOS you also need your own team to build the app.

---

## 🤖 Use your bot

1. Replace the values of `demoBot`, in [`lib/src/bot.dart`](lib/src/bot.dart). None of them is a secret:

   | Value              | Used by        | What it is                                                       |
   | ------------------ | -------------- | ---------------------------------------------------------------- |
   | `clientId`         | All            | The client ID that BotFather gives you                           |
   | `androidLoginHost` | Android        | The login domain that BotFather gives to your Android app        |
   | `appleLoginHost`   | iOS, macOS     | The login domain that BotFather gives to your Apple app          |
   | `loginPage`        | Windows, Linux | The address of [your login page](../README.md#windows-and-linux) |

2. Run the app, press **Show setup details**, and register in BotFather the values that it shows for this build.

Then, depending on the platform:

- **Android**: write your `androidLoginHost` in [`AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) too, as the `android:host` of the login link.
- **iOS, macOS**: open `Runner.xcworkspace`, in `ios/` or `macos/`, with Xcode. In **Signing & Capabilities** choose your team and another bundle ID, then replace the login domain in the [associated domains](../README.md#ios-and-macos) with your `appleLoginHost`.
- **Linux**: install the [requirements of Flutter](https://docs.flutter.dev/platform-integration/linux/setup). The login page opens with `xdg-open`.
- **Web**: BotFather does not accept local addresses. Publish the app on a site with HTTPS, for instance at `https://example.com/demo/`:

  ```bash
  flutter build web --base-href /demo/
  ```

---

## 🗂 Where to look

| File                                                       | What it shows                                                 |
| ---------------------------------------------------------- | ------------------------------------------------------------- |
| [`lib/main.dart`](lib/main.dart)                           | The configuration, the login, and what to do with every error |
| [`lib/src/bot.dart`](lib/src/bot.dart)                     | The values of the bot                                         |
| [`lib/src/telegram_form.dart`](lib/src/telegram_form.dart) | A screen that adapts from a small phone to an ultrawide monitor |
| [`test/widget_test.dart`](test/widget_test.dart)           | How to fake the login in your tests                           |
| [`login_page/`](login_page)                                | A login page for Windows and Linux with its own style, in three languages |

The page in `login_page/` is the one of VDES: before using it, replace the name, the logo and the contacts with yours.

The holes on the paper tape are not random: they spell what the app is doing, in ITA2, the code of real teleprinters.
