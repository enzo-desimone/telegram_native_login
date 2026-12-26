# 📨 Telegram Native Login

<p align="center">
  <img src="example/cover.png" alt="Telegram Native Login, for Android, iOS, macOS, Web, Windows and Linux: await telegramLogin.signIn() prints Hello, Dasha K!" width="820" />
</p>

<p align="center">
  <a href="https://vdes.it/telegram-native-login/demo/"><img src="https://img.shields.io/badge/Live%20Demo-Try%20it%20now-FFCD1C?style=for-the-badge&logo=telegram&logoColor=white&labelColor=131B66" alt="Live Demo" /></a>
  <a href="https://pub.dev/packages/telegram_native_login"><img src="https://img.shields.io/pub/v/telegram_native_login?style=for-the-badge&logo=dart&color=131B66" alt="Pub Version" /></a>
  <a href="https://pub.dev/packages/telegram_native_login/score"><img src="https://img.shields.io/pub/points/telegram_native_login?style=for-the-badge&color=131B66" alt="Pub Points" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-333333?style=for-the-badge" alt="License" /></a>
</p>

Let people log in to your Flutter app with their **Telegram** account. Written from scratch in **Kotlin** and **Swift**: no third-party SDKs, and no client secret.

```dart
final result = await telegramLogin.signIn();
print('Hello, ${result.user.name}!');
```

**👉 [Try the live demo](https://vdes.it/telegram-native-login/demo/)** with your own account. It has no backend: what Telegram answers stays in your browser.

- **🌍 Six platforms, one call**: it opens the Telegram app, a system sheet, a popup or the browser, whichever is right for the device.
- **🔒 Secure by default**: verified links and PKCE on Android, iOS and macOS, and objects that do not print the tokens they carry.
- **⏳ Clear outcomes**: one exception with one enum of reasons, also when the user gives up halfway.
- **🎨 Your own login page** on Windows and Linux: restyle it, translate it, or write it from scratch.

---

## 📱 Supported Platforms

| Platform                  | Minimum | How the user logs in                                |
| ------------------------- | ------- | --------------------------------------------------- |
| [Android](#android)       | 7.0     | Telegram app, or browser tab if it is not installed |
| [iOS](#ios-and-macos)     | 15.0    | Telegram app, or system sheet if it is not installed |
| [macOS](#ios-and-macos)   | 12.0    | System sheet                                        |
| [Web](#web)               | —       | Popup                                               |
| [Windows](#windows-and-linux) | 10  | Browser, on a page of yours                         |
| [Linux](#windows-and-linux)   | —   | Browser, on a page of yours _(experimental)_        |

---

## 🚀 Quick Start

### 1. Install

```bash
flutter pub add telegram_native_login
```

It requires Flutter 3.44 or later.

### 2. Register your app

Open [@BotFather](https://t.me/botfather), choose your bot, and go to **Bot Settings → Login Widget**. Take note of the **client ID**, and register the platforms you support:

| Platform       | What to register                                                      |
| -------------- | --------------------------------------------------------------------- |
| Android        | Package name and SHA-256 fingerprint of **every** signing certificate |
| iOS, macOS     | Bundle ID and Team ID                                                 |
| Web            | The exact address of the page where users log in                      |
| Windows, Linux | The exact address of [your login page](#windows-and-linux)            |

BotFather gives every app you register its own **login domain**: one for Android, and another one for iOS and macOS. In this page, `app123456-login.tg.dev` is the one for Android, and `app654321-login.tg.dev` the one for iOS and macOS. Replace them with yours.

### 3. Set up your platforms

[Android](#android) · [iOS and macOS](#ios-and-macos) · [Web](#web) · [Windows and Linux](#windows-and-linux)

### 4. Log in

One configuration serves all the platforms: each one reads what it needs.

```dart
import 'package:flutter/foundation.dart';
import 'package:telegram_native_login/telegram_native_login.dart';

final telegramLogin = TelegramNativeLogin(
  TelegramLoginConfig(
    clientId: '123456789',
    // Android, or iOS and macOS: each with its own login domain.
    redirectUri: defaultTargetPlatform == TargetPlatform.android
        ? 'https://app123456-login.tg.dev/tglogin'
        : 'https://app654321-login.tg.dev/tglogin',
    // Windows and Linux.
    desktop: const TelegramDesktopConfig(
      loginPage: 'https://example.com/telegram-login.html',
    ),
    // What to ask for: profile, phone, botAccess.
    scopes: const {TelegramLoginScope.profile, TelegramLoginScope.phone},
  ),
);

Future<void> logIn() async {
  try {
    final result = await telegramLogin.signIn();
    await myBackend.authenticate(result.idToken);
  } on TelegramLoginException catch (e) {
    if (e.code == TelegramLoginErrorCode.cancelled) return;
    showMessage('Something went wrong. Try again.');
  }
}
```

If your app runs on the web, also call `telegramLogin.warmUp()` when the login screen appears. It loads Telegram's library in advance, so that the browser does not block the popup.

> [!WARNING]
> `result.user` is there to greet the user, not to authenticate them: the plugin does not verify the token. [Your backend must](#-validating-the-token).

Every option, field and error code is in the [API reference](https://pub.dev/documentation/telegram_native_login/latest/).

---

## 🔧 Platform Setup

### Android

Add this to `android/app/src/main/AndroidManifest.xml`, inside `<application>`, with the login domain of your Android app:

```xml
<activity
    android:name="dev.telegram_native_login.TelegramLoginRedirectActivity"
    android:exported="true">
    <intent-filter android:autoVerify="true">
        <action android:name="android.intent.action.VIEW" />
        <category android:name="android.intent.category.DEFAULT" />
        <category android:name="android.intent.category.BROWSABLE" />
        <data
            android:scheme="https"
            android:host="app123456-login.tg.dev"
            android:pathPrefix="/tglogin" />
    </intent-filter>
</activity>
```

To get the fingerprints to register, run `./gradlew signingReport` in `android/`. With Play App Signing, also register the certificate shown in the Play Console.

### iOS and macOS

In Xcode, open **Signing & Capabilities** and add **Associated Domains**, which requires a paid Apple Developer membership. Then add these entries, with the login domain of your Apple app:

```text
applinks:app654321-login.tg.dev
webcredentials:app654321-login.tg.dev
```

macOS only needs the second one. It also needs to connect to the internet: add this to both `DebugProfile.entitlements` and `Release.entitlements`, in `macos/Runner/`:

```xml
<key>com.apple.security.network.client</key>
<true/>
```

To support the system sheet before iOS 17.4 and macOS 14.4, also register a custom scheme and set it as the `callbackScheme` of the configuration.

### Web

There is nothing to configure in the app. In BotFather, register the exact address of the page that calls `signIn()`, final slash included. `/app/` and `/app/index.html` are two addresses.

- With `usePathUrlStrategy()`, every route has its own address: register all the ones where users can log in.
- BotFather does not accept `localhost`. To try the login, publish the app on a site with HTTPS.

### Windows and Linux

Telegram cannot send users back to a desktop app, so they log in **on a page of your site**, which hands the outcome to the app. The plugin writes it for you:

1. Create the page, in the directory of your app:

   ```bash
   dart run telegram_native_login:create_login_page
   ```

2. Publish `telegram-login.html` and `telegram-login.js` together, on any site with HTTPS. The command puts them in `web/`, so `flutter build web` already includes them.
3. Register the address of the page in BotFather, and set it as the `loginPage` of the configuration.

The app cannot know that the user closed the browser: show a button that calls `telegramLogin.cancel()` while a login is in progress.

**📖 [The login page guide](doc/login-page.md)** explains how to customize the page, and how to **write your own** in HTML and JavaScript.

---

## 🔐 Validating the Token

Send `result.idToken` to your backend. With any JWT library, it must check:

- the signature, against the [public keys of Telegram](https://oauth.telegram.org/.well-known/jwks.json);
- that `iss` is `https://oauth.telegram.org`, and `aud` is your client ID;
- that `exp` has not passed.

To reject replayed tokens, generate a random nonce on your backend, pass it to `signIn(nonce: nonce)`, and compare it with the `nonce` claim. Telegram only documents it for the web, Windows and Linux: elsewhere, make sure that the claim comes back before you require it.

---

## 🧪 Testing Your App

Replace the platform implementation with a fake:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_native_login/telegram_native_login.dart';
import 'package:telegram_native_login/telegram_native_login_platform_interface.dart';

final class FakeTelegramLogin extends TelegramNativeLoginPlatform {
  @override
  Future<String> signIn(TelegramLoginConfig config, {String? nonce}) async =>
      'e30.eyJzdWIiOiIxIiwibmFtZSI6IkRhc2hhIEsifQ.c2ln'; // {"sub":"1","name":"Dasha K"}

  @override
  Future<bool> cancel() async => false;
}

void main() {
  setUp(() => TelegramNativeLoginPlatform.instance = FakeTelegramLogin());
}
```

---

## 🩺 Troubleshooting

**The popup says `redirect_uri required`.** The address in the browser is not registered in BotFather exactly as it is, `www` and final slash included. After registering it, wait a minute.

**On the web, every login looks cancelled.** Your server sends `Cross-Origin-Opener-Policy: same-origin`. Change it to `same-origin-allow-popups`.

**On Android, a web page opens instead of the app.** The link is not verified. Check that BotFather has the fingerprint of the certificate that signed _this_ build, then install the app again. `adb shell pm get-app-links <package name>` must say `verified`.

**On iOS or macOS, the error mentions associated domains.** The `webcredentials` entry is missing, it has the login domain of Android, or Apple still has an old copy of the association: `https://app-site-association.cdn-apple.com/a/v1/<login domain>` must show your Team ID and bundle ID. During development, add `?mode=developer` to the entries, and turn on **Associated Domains Development** in the developer settings of the device (on a Mac, run `swcutil developer-mode -e true`).

**On iOS, Telegram opens but the app does not receive the login.** Check the `applinks` entry. If other code intercepts URLs before Flutter, pass them to `telegramLogin.handleRedirect(uri)`.

---

## 📟 Example App

The [example](example) comes with a demo bot: on Windows and Linux you can log in right away. With your own bot it runs on every platform, and shows what to register in BotFather, ready to copy.

---

## 👤 Author & License

<a href="https://vdes.it">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://vdes.it/logo-dark.svg">
    <img src="https://vdes.it/logo-social.png" alt="VDES - Vincenzo De Simone" width="140">
  </picture>
</a>

Made and maintained by [Vincenzo De Simone (VDES)](https://vdes.it), who builds custom software, apps, e-commerce and automation for professionals and companies.

**Work with me**: [work@vdes.it](mailto:work@vdes.it) · [vdes.it](https://vdes.it) · [GitHub](https://github.com/enzo-desimone) · [LinkedIn](https://www.linkedin.com/in/enzo-desimone/) · [more Flutter packages](https://pub.dev/publishers/vdes.it/packages)

Contributions are welcome: start from the [contributing guide](CONTRIBUTING.md). Released under the [MIT License](LICENSE). This is an unofficial package, not affiliated with Telegram.
