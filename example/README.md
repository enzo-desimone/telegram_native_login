# 📟 telegram_native_login example

A telegram form from the days of the teleprinter. Log in with your own bot, and Telegram's answer is printed on strips of paper, on every platform and in every window size.

**👉 [Try it in your browser](https://vdes.it/telegram-native-login/demo/)**, with nothing to install.

<p align="center">
  <img src="telegram-native-login.png" alt="The example on a desktop, with the setup details, and on a phone, after a login" width="820" />
</p>

---

## 🚀 Run it with your bot

You need Flutter 3.47 or later.

1. Copy `bot.sample.json` to `bot.json`, and write the values of your bot in it. Git ignores this file.

   | Value                         | Used by             | What it is                                                                         |
   | ----------------------------- | ------------------- | ---------------------------------------------------------------------------------- |
   | `TELEGRAM_CLIENT_ID`          | All                 | The client ID in **Bot Settings → Login Widget** of [@BotFather](https://t.me/botfather) |
   | `TELEGRAM_LOGIN_HOST`         | Android, iOS, macOS | The login domain that BotFather gives you when you register a mobile app           |
   | `TELEGRAM_DESKTOP_LOGIN_PAGE` | Windows, Linux      | The address of [your login page](../README.md#windows-and-linux)                   |

2. Run the app:

   ```bash
   flutter run --dart-define-from-file=bot.json
   ```

3. Press **Show setup details**. The panel reads the values of this build from the installed app, ready to copy to BotFather:

   | Platform       | What it shows                                                                       |
   | -------------- | ----------------------------------------------------------------------------------- |
   | Android        | Package name, SHA-256 fingerprint, and whether Android has verified the App Link   |
   | iOS, macOS     | Bundle ID and Team ID                                                               |
   | Web            | The exact address of the page                                                       |
   | Windows, Linux | The address of the login page                                                       |

Without a bot, **Print a sample answer** shows the form filled in with an invented user.

On Android and on the desktop there is nothing else to change: the App Link follows `bot.json`.

### iOS and macOS

The example does not come with a team or with the domain of a bot. Open `ios/Runner.xcworkspace` or `macos/Runner.xcworkspace` in Xcode, and in **Signing & Capabilities**:

1. Choose your team. If Xcode says that the bundle ID is not available, choose another one.
2. Add **Associated Domains**, with the entries for [iOS](../README.md#ios) or for [macOS](../README.md#macos).
3. Register in BotFather the bundle ID and the Team ID that the panel shows.

### Linux

Install the [Linux requirements of Flutter](https://docs.flutter.dev/platform-integration/linux/setup). The login page opens with `xdg-open`.

---

## 🌐 On the web

BotFather does not accept local addresses. To log in, publish the example on a site with HTTPS, for instance at `https://example.com/demo/`:

```bash
flutter build web --base-href /demo/ --dart-define-from-file=bot.json
```

---

## 🗂 Where to look

| File                                                     | What it shows                                                      |
| -------------------------------------------------------- | ------------------------------------------------------------------ |
| [`lib/main.dart`](lib/main.dart)                         | The configuration, the login, and what to do with every error      |
| [`lib/src/telegram_form.dart`](lib/src/telegram_form.dart) | The screen, from a small phone to an ultrawide monitor             |
| [`lib/src/setup_panel.dart`](lib/src/setup_panel.dart)   | What to register in BotFather on each platform                     |
| [`test/widget_test.dart`](test/widget_test.dart)         | How to fake the login in your tests                                |
| [`login_page/`](login_page)                              | A login page for Windows and Linux with its own style, in three languages |

The page in `login_page/` is the one of VDES: replace the name, the logo and the contacts with yours. Upload the whole folder to a site with HTTPS, and use the address of its `telegram-login.html`.

The pattern of holes on the paper tape is not random. It is ITA2, the five-bit code of real teleprinters: it says what the app is doing, and it runs while the app waits for Telegram.
