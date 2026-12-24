# 📨 Telegram Native Login

<p align="center">
  <img src="example/cover.png" alt="Telegram Native Login, for Android, iOS, macOS, Web, Windows and Linux: await telegramLogin.signIn() prints Hello, Dasha K!" width="820" />
</p>

<p align="center">
  <a href="https://vdes.it/telegram-native-login/demo/"><img src="https://img.shields.io/badge/Live%20Demo-Try%20it%20now-FFCD1C?style=for-the-badge&logo=telegram&logoColor=white&labelColor=131B66" alt="Live Demo" /></a>
  <a href="https://pub.dev/packages/telegram_native_login"><img src="https://img.shields.io/pub/v/telegram_native_login?style=for-the-badge&logo=dart&color=131B66" alt="Pub Version" /></a>
  <a href="https://pub.dev/packages/telegram_native_login/score"><img src="https://img.shields.io/pub/points/telegram_native_login?style=for-the-badge&color=131B66" alt="Pub Points" /></a>
  <a href="#-supported-platforms"><img src="https://img.shields.io/badge/Platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20macOS%20%7C%20Windows%20%7C%20Linux-131B66?style=for-the-badge" alt="Platform Support" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-333333?style=for-the-badge" alt="License" /></a>
</p>

---

**Telegram Native Login** lets people log in to your Flutter app with their **Telegram** account, on **Android, iOS, macOS, Web, Windows and Linux**. The flow is written natively in **Kotlin** and **Swift**, from scratch, on top of Telegram's [OpenID Connect endpoints][docs]: **no third-party SDKs**, **no client secret**, and no code to add to your `MainActivity` or `AppDelegate`.

```dart
final result = await telegramLogin.signIn();
print('Hello, ${result.user.name}!');
```

**👉 [Try the live demo](https://vdes.it/telegram-native-login/demo/)**: log in from your browser with your own Telegram account. It is the [example app](#-example-app) built for the web. It has no backend, so what Telegram answers stays in your browser.

---

## 📑 Table of Contents

- [✨ Features](#-features)
- [📱 Supported Platforms](#-supported-platforms)
- [📦 Installation](#-installation)
- [🚀 Quick Start](#-quick-start)
- [🔧 Platform Setup](#-platform-setup)
  - [Android](#android)
  - [iOS](#ios)
  - [macOS](#macos)
  - [Web](#web)
  - [Windows and Linux](#windows-and-linux)
- [🎨 Customizing the Login Page](#-customizing-the-login-page)
- [🧩 Writing Your Own Login Page](#-writing-your-own-login-page)
- [🔐 Validating the Token](#-validating-the-token)
- [🧪 Testing Your App](#-testing-your-app)
- [📄 API Reference](#-api-reference)
- [📟 Example App](#-example-app)
- [🩺 Troubleshooting](#-troubleshooting)
- [❓ Frequently Asked Questions](#-frequently-asked-questions)
- [🔍 How It Works](#-how-it-works)
- [🤝 Contributing](#-contributing)
- [👤 Author & License](#-author--license)

---

## ✨ Features

- **🌍 Six platforms, one call**: `signIn()` opens the Telegram app, a system sheet, a popup or the browser, whichever is right for the device.
- **🔒 Secure by default**: there is no client secret, the native logins are protected by PKCE (S256), and the objects that carry a token do not print it.
- **⏳ It never hangs**: closing the browser, leaving Telegram without approving, or a blocked popup end the login with an error that you can handle. On Windows and Linux you [offer a button](#step-4-configure-the-app) to cancel.
- **🧭 It leaves your navigation alone**: redirects do not reach your router as deep links, and the Android launch mode of your activity does not matter.
- **🎨 A login page that is yours**: on Windows and Linux people log in on a page that you can restyle, translate, or [write from scratch](#-writing-your-own-login-page).
- **🧱 Fully typed**: one exception, one enum of reasons, and a user object.
- **🧪 Easy to test**: replace the platform implementation with a fake.

---

## 📱 Supported Platforms

| Platform | Minimum | How the user logs in                                           | What you need                          |
| -------- | ------- | -------------------------------------------------------------- | -------------------------------------- |
| Android  | 7.0     | Telegram app, or a Custom Tab if it is not installed           | [An intent filter](#android)           |
| iOS      | 15.0    | Telegram app, or the system login sheet if it is not installed | [Associated domains](#ios)             |
| macOS    | 12.0    | System login sheet                                             | [Associated domains](#macos)           |
| Web      | —       | Popup of Telegram's official web library                       | [Nothing in the app](#web)             |
| Windows  | 10      | Browser, on a page of yours                                    | [A login page](#windows-and-linux)     |
| Linux    | —       | Browser, on a page of yours _(experimental)_                   | [A login page](#windows-and-linux)     |

Requires Flutter 3.44 or later.

---

## 📦 Installation

```bash
flutter pub add telegram_native_login
```

Or add it to your `pubspec.yaml`:

```yaml
dependencies:
  telegram_native_login: ^0.1.0
```

---

## 🚀 Quick Start

### Step 1: Register your app in BotFather

Open [@BotFather](https://t.me/botfather), choose your bot, and go to **Bot Settings → Login Widget**. Take note of the **client ID**, and register the platforms you support:

| Platform       | What to register                                                      |
| -------------- | --------------------------------------------------------------------- |
| Android        | Package name and SHA-256 fingerprint of **every** signing certificate |
| iOS, macOS     | Bundle ID and Team ID                                                 |
| Web            | The [exact address](#web) of the page where users log in              |
| Windows, Linux | The exact address of [your login page](#windows-and-linux)            |

When you register a mobile app, BotFather gives you its **login domain**, such as `app123456-login.tg.dev`. The examples below use it: replace it with yours. The number is **not** the client ID.

> [!TIP]
> The [example app](#-example-app) reads the fingerprint, the package name and the state of the link from the installed app, and shows them ready to copy.

### Step 2: Set up your platforms

Follow the section of each platform you support: [Android](#android), [iOS](#ios), [macOS](#macos), [Web](#web), [Windows and Linux](#windows-and-linux).

### Step 3: Log in

One configuration serves all the platforms: each one reads what it needs.

```dart
import 'package:telegram_native_login/telegram_native_login.dart';

const telegramLogin = TelegramNativeLogin(
  TelegramLoginConfig(
    clientId: '123456789',
    // Android, iOS and macOS.
    redirectUri: 'https://app123456-login.tg.dev/tglogin',
    // Windows and Linux.
    desktop: TelegramDesktopConfig(
      loginPage: 'https://example.com/telegram-login.html',
    ),
    scopes: {TelegramLoginScope.profile, TelegramLoginScope.phone},
  ),
);

Future<void> logIn() async {
  try {
    final result = await telegramLogin.signIn();
    await myBackend.authenticate(result.idToken);
  } on TelegramLoginException catch (e) {
    switch (e.code) {
      case TelegramLoginErrorCode.cancelled:
      case TelegramLoginErrorCode.accessDenied:
        break; // The user changed their mind.
      case TelegramLoginErrorCode.network:
        showMessage('Check your connection and try again.');
      default:
        log('Telegram login failed', error: e);
        showMessage('Something went wrong.');
    }
  }
}
```

Call `warmUp()` when the login screen appears. On the web it loads Telegram's library in advance, so that the browser does not block the popup. On the other platforms it does nothing.

```dart
@override
void initState() {
  super.initState();
  telegramLogin.warmUp();
}
```

> [!WARNING]
> `result.user` is there to greet the user, not to authenticate them: the plugin does not verify the token. [Your backend must](#-validating-the-token).

---

## 🔧 Platform Setup

### Android

Add the intent filter of your redirect URI to `android/app/src/main/AndroidManifest.xml`, inside `<application>`:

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

The activity belongs to the plugin: do not add the filter to your own.

To get the fingerprints to register, run `./gradlew signingReport` in `android/`. If you use Play App Signing, also register the certificate shown in the Play Console.

Android verifies the link when it installs the app. To check that it did, run:

```bash
adb shell pm get-app-links com.example.app
```

The domain must be `verified`. If it is not, the package name or the fingerprint registered in BotFather is not the one of the app you installed.

### iOS

In Xcode, open **Signing & Capabilities**, add **Associated Domains**, and add both of these:

```text
applinks:app123456-login.tg.dev
webcredentials:app123456-login.tg.dev
```

The first one brings the user back from the Telegram app. The second one lets the system login sheet accept the link, which it does from iOS 17.4.

Associated domains require a paid membership of the Apple Developer Program: Xcode does not offer them to personal teams.

To log in with the sheet on **earlier versions** of iOS, register a custom scheme too, and set it as the `callbackScheme` of the configuration.

Optionally, declare the scheme of Telegram in `ios/Runner/Info.plist`. It lets the plugin find out that Telegram is not installed without asking the server, which saves a request:

```xml
<key>LSApplicationQueriesSchemes</key>
<array>
  <string>tg</string>
</array>
```

### macOS

Add the `webcredentials` domain as on iOS, and allow outgoing connections in both `macos/Runner/DebugProfile.entitlements` and `macos/Runner/Release.entitlements`:

```xml
<key>com.apple.security.network.client</key>
<true/>
```

HTTPS redirect URIs require macOS 14.4. Set a `callbackScheme` to support earlier versions.

### Web

There is nothing to configure in the app. In BotFather, register the **exact address** of the page that calls `signIn()`, for example `https://example.com/` or `https://example.com/app/`.

> [!IMPORTANT]
> Telegram compares the whole address, including the path and the final slash, but without what follows `?` or `#`. `/app/` and `/app/index.html` are two addresses, even if they show the same page.

- **Default URLs**: Flutter puts its routes after `#`. One address is enough: the one of the app.
- **`usePathUrlStrategy()`**: every route has its own address. Register all the ones where users can log in.
- **Local development**: BotFather does not accept local addresses. To try the login, publish the app on a site with HTTPS.
- **Headers**: if your server sends `Cross-Origin-Opener-Policy`, its value must be `same-origin-allow-popups`. With `same-origin` the popup cannot report the result, and every login looks cancelled.

### Windows and Linux

Telegram has no SDK for these systems, and does not redirect to the address of a desktop app. The login happens in the user's browser instead, on **a page of yours**, which hands the outcome to the app:

1. `signIn()` opens your page in the browser.
2. The page shows Telegram's login, through the official web library.
3. The page sends the ID token to the app, which listens on `127.0.0.1` for as long as the login lasts.
4. The browser goes back to your page, which tells the user that they can return to the app.

The plugin gives you a page that is ready to use. You need a site with HTTPS: any static hosting is enough.

#### Step 1: Create the page

In the directory of your app, run:

```bash
dart run telegram_native_login:create_login_page
```

It creates two files in `web/`, or in the directory that you pass:

| File                  | What it is                                                   |
| --------------------- | ------------------------------------------------------------ |
| `telegram-login.html` | The page. **It is yours**: change whatever you like          |
| `telegram-login.js`   | The logic. Do not edit it: upgrades of the plugin replace it |

Run the command again after upgrading the plugin. It updates the script, and never touches your page. If your site tells browsers to keep scripts for a long time, also change the address of the script in the page, for example to `telegram-login.js?v=2`.

#### Step 2: Publish it

If your app also runs on the web, there is nothing else to do: `flutter build web` includes the files in `web/`. Otherwise, upload both of them to the same directory of your site.

Open the page in a browser. It must say _Start the login from the app_, and **the address must not change**: some hosts remove `.html` from it. If yours does, use the address without the extension in the next two steps.

> [!NOTE]
> If your site uses Rocket Loader of Cloudflare, add `data-cfasync="false"` to the scripts of the page. Rocket Loader would otherwise delay and rewrite them.

#### Step 3: Register it

In [@BotFather](https://t.me/botfather), go to **Bot Settings → Login Widget** and add the address of the page to the allowed URLs, for example `https://example.com/telegram-login.html`.

#### Step 4: Configure the app

Set the same address in the configuration:

```dart
const telegramLogin = TelegramNativeLogin(
  TelegramLoginConfig(
    clientId: '123456789',
    desktop: TelegramDesktopConfig(
      loginPage: 'https://example.com/telegram-login.html',
    ),
  ),
);
```

The plugin cannot know that the user closed the browser: `signIn()` keeps waiting. **Show a button that calls `cancel()`** while a login is in progress:

```dart
TextButton(onPressed: telegramLogin.cancel, child: const Text('Cancel'))
```

#### Opening the browser your way

The plugin opens the default browser. On Linux it does so with `xdg-open`, which almost every desktop includes: it is in the `xdg-utils` package. Set `openBrowser` to do it differently, for example with [`url_launcher`](https://pub.dev/packages/url_launcher):

```dart
Future<void> openBrowser(Uri uri) async {
  if (!await launchUrl(uri)) throw Exception('There is no browser.');
}

TelegramDesktopConfig(
  loginPage: 'https://example.com/telegram-login.html',
  openBrowser: openBrowser,
)
```

#### Going back to the app

The browser stays in front after the login. To show your window again, use a package such as [`window_manager`](https://pub.dev/packages/window_manager):

```dart
final result = await telegramLogin.signIn();
await windowManager.show();
await windowManager.focus();
```

#### Giving up after a while

```dart
final timeout = Timer(const Duration(minutes: 5), telegramLogin.cancel);
try {
  final result = await telegramLogin.signIn();
} finally {
  timeout.cancel();
}
```

---

## 🎨 Customizing the Login Page

The page for Windows and Linux is plain HTML, CSS and JavaScript. Choose how far to go:

| You want                                        | You write           | You keep            | Where to look                                                           |
| ----------------------------------------------- | ------------------- | ------------------- | ----------------------------------------------------------------------- |
| Your texts, logo and colors                     | Parts of the HTML   | `telegram-login.js` | This section                                                            |
| Your own layout, with your own markup           | All the HTML        | `telegram-login.js` | This section, and the [page of the example](example/login_page)         |
| Your own logic too, or a framework such as React | HTML and JavaScript | Nothing             | [Writing Your Own Login Page](#-writing-your-own-login-page)            |

If you keep the script of the plugin, the page only has to load the two scripts at the end of the body, in this order:

```html
<script src="https://oauth.telegram.org/js/telegram-login.js"></script>
<script src="telegram-login.js"></script>
```

### What to show, and when

Give an element the statuses in which it is visible, with `data-when`:

```html
<p data-when="ready incomplete" hidden>Welcome! Log in to continue.</p>
<p data-when="success" hidden>All done, you can close this page.</p>
```

| Status       | Meaning                                             |
| ------------ | --------------------------------------------------- |
| `ready`      | The user can log in                                 |
| `incomplete` | The user closed Telegram's popup, and can try again |
| `success`    | The app received the login                          |
| `failed`     | The login failed, and the app knows why             |
| `invalid`    | The page was not opened by the app                  |

The status is also in the `data-status` attribute of `<html>`, for your styles:

```css
html[data-status="success"] main { border: 2px solid seagreen; }
```

### Who logged in

After the login, the page shows the user. It fills the elements that have `data-user`, and hides the ones that Telegram did not provide:

| `data-user` | Content                                                         |
| ----------- | --------------------------------------------------------------- |
| `photo`     | The profile photo. Use it on an `<img>`                         |
| `initial`   | The first letter of the name, to show when there is no photo    |
| `name`      | The full name                                                   |
| `username`  | The username, with `@`                                          |
| `phone`     | The phone number, if the app asks for it and the user shares it |

Telegram can return the address of a photo that does not load. The page then hides the photo, and the initial below it stays visible. If you do not want to show the user, remove these elements: the page does not keep any data without them.

### The button

An element with the class `tg-auth-button` becomes Telegram's button. Change its look with `data-style`, which accepts `square`, `outlined`, `icon` and `shine`, also together. The text of `outlined` is black: use it on light backgrounds only.

To use a button of your own, give it the attribute `data-login` instead:

```html
<button class="tg-auth-button" data-style="outlined square">Log in</button>
<button class="my-button" data-login>Continue with Telegram</button>
```

### The language

Pass `lang` from the app. It becomes the language of the page and of Telegram's popup:

```dart
TelegramDesktopConfig(
  loginPage: 'https://example.com/telegram-login.html',
  pageParameters: {'lang': 'it'},
)
```

Write the texts in all your languages, and hide the ones that do not apply:

```html
<p data-when="ready" hidden>
  <span lang="en">Log in to continue to the app.</span>
  <span lang="it">Accedi per continuare nell'app.</span>
</p>
```

```css
/* Italian for Italian, and English for every other language. */
html:lang(it) [lang="en"], html:not(:lang(it)) [lang="it"] { display: none; }
```

### Anything else

`pageParameters` accepts any value, such as the theme of the app. The page receives them all, with every change of status, in the `telegramlogin` event, together with the `user`. Listen to it from a file of yours, loaded **before** `telegram-login.js`:

```js
// my-page.js
document.addEventListener('telegramlogin', ({ detail }) => {
  document.documentElement.dataset.theme = detail.parameters.theme;
  if (detail.status === 'success') celebrate();
});
```

> [!NOTE]
> The `Content-Security-Policy` of the page allows images from any HTTPS address, for the profile photos, and everything else only from your own site. To load fonts or scripts from elsewhere, add their origin to it.

---

## 🧩 Writing Your Own Login Page

You can write the HTML **and** the JavaScript yourself, with or without a framework. The app does not care how the page is made: it only needs the page to follow this contract.

### 1. The app opens your page

The parameters are in the **fragment** of the address, after `#`, encoded like a query:

```text
https://example.com/login#client_id=123456789&scope=profile+phone&port=53124&state=Jx0…
```

| Parameter   | What it is                                                                                 |
| ----------- | ------------------------------------------------------------------------------------------ |
| `client_id` | The client ID of the bot                                                                   |
| `scope`     | What to ask for, separated by spaces: `profile`, `phone`, `write`. It can be empty         |
| `nonce`     | The nonce passed to `signIn()`. Missing if there is none                                   |
| `port`      | The port on which the app listens                                                          |
| `state`     | The secret of this login. The app ignores the answers without it                           |
| others      | Everything you put in `pageParameters`                                                     |

### 2. Your page asks Telegram

Load `https://oauth.telegram.org/js/telegram-login.js` and call `Telegram.Login.auth(options, callback)` **from a click**, or the browser blocks the popup. The callback receives either an `id_token` or an `error`.

| Option      | Value                                                                        |
| ----------- | ---------------------------------------------------------------------------- |
| `client_id` | The parameter with the same name                                             |
| `scope`     | The parameter with the same name, as a list                                  |
| `nonce`     | The parameter with the same name, if there is one                            |
| `lang`      | Optional: the language of the popup, for example from your `pageParameters`  |

### 3. Your page answers the app

Submit a form with `POST` to `http://127.0.0.1:<port>/?state=<state>`, with **one** of these fields:

| Field      | Value                              | What `signIn()` does                                    |
| ---------- | ---------------------------------- | ------------------------------------------------------- |
| `id_token` | The token, as Telegram returned it | Completes with the user                                 |
| `error`    | `popup_closed`                     | Fails with `cancelled`                                  |
| `error`    | `access_denied`                    | Fails with `accessDenied`                               |
| `error`    | `library_not_loaded`               | Fails with `network`                                    |
| `error`    | Any other text                     | Fails with `server`, and the text is in the message     |

### 4. The app sends the user back

The app answers with a redirect to your page. The fragment now contains your `pageParameters` and `outcome`, which is `success` or `failed`: show the user how it went.

### A complete page

It works as it is. `login.html`:

```html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Log in to My App</title>
</head>
<body>
  <p id="message">Log in to continue to My App.</p>
  <button id="login" hidden>Continue with Telegram</button>

  <script src="https://oauth.telegram.org/js/telegram-login.js"></script>
  <script src="login.js"></script>
</body>
</html>
```

`login.js`:

```js
const params = new URLSearchParams(location.hash.slice(1));
const message = document.getElementById('message');
const button = document.getElementById('login');

// Submits a form, as in step 3. The browser leaves the page, then comes back.
function answerApp(name, value) {
  const state = encodeURIComponent(params.get('state'));
  const form = document.createElement('form');
  form.method = 'POST';
  form.action = `http://127.0.0.1:${params.get('port')}/?state=${state}`;
  const field = document.createElement('input');
  field.type = 'hidden';
  field.name = name;
  field.value = value;
  form.append(field);
  document.body.append(form);
  form.submit();
}

function logIn() {
  const options = {
    client_id: params.get('client_id'),
    scope: params.get('scope').split(' ').filter(Boolean),
    nonce: params.get('nonce') ?? undefined,
  };
  Telegram.Login.auth(options, ({ id_token, error }) => {
    if (id_token) {
      answerApp('id_token', id_token);
    } else if (error === 'popup_closed') {
      message.textContent = 'Not finished yet. Try again when you are ready.';
    } else {
      answerApp('error', error);
    }
  });
}

if (params.has('outcome')) {
  message.textContent = params.get('outcome') === 'success'
    ? 'Done! You can go back to My App.'
    : 'The login failed. Try again from My App.';
} else if (!/^\d{1,5}$/.test(params.get('port') ?? '')) {
  message.textContent = 'Open My App to log in.';
} else if (!window.Telegram?.Login) {
  answerApp('error', 'library_not_loaded');
} else {
  button.hidden = false;
  button.addEventListener('click', logIn);
}
```

### Rules to follow

- **Check that `port` is a number** before using it. Otherwise a crafted link could send the token of your users to another site.
- **Use a form, not `fetch`.** Browsers restrict the requests that a website makes to the user's computer, and the app does not send the headers that `fetch` would need.
- **Read the fragment before your framework does.** Routers that keep their routes after `#` replace it: do not use one on this page.
- **Do not redirect** from the address that you registered to another one. The parameters may get lost, and Telegram rejects the login.
- **Keep the token in the page.** Do not log it, and do not send it to analytics: it identifies the user until it expires.
- **Send the right headers, if you send any.** `Cross-Origin-Opener-Policy` must be `same-origin-allow-popups`. A `Content-Security-Policy` must allow `https://oauth.telegram.org` in `script-src`, inline styles in `style-src`, and `http://127.0.0.1:*` in `form-action`.

> [!TIP]
> Start from [`telegram-login.js`](lib/src/platform/desktop/page/telegram-login.js), the script of the plugin. It follows the same contract in a little more than a hundred lines, and also shows the user after the login.

The contract is part of the public API of the plugin: a change that breaks your page is a breaking change, and the [changelog](CHANGELOG.md) will say so.

---

## 🔐 Validating the Token

`result.user` is decoded from the token **without verifying it**. Send `result.idToken` to your backend, which must check:

1. the signature, against the [public keys of Telegram][jwks];
2. that `iss` is `https://oauth.telegram.org`;
3. that `aud` is your client ID;
4. that `exp` has not passed;
5. that `nonce` is the one you generated, if you use it.

For example, with [`jose`](https://www.npmjs.com/package/jose) on Node.js:

```js
import { createRemoteJWKSet, jwtVerify } from 'jose';

const jwks = createRemoteJWKSet(
  new URL('https://oauth.telegram.org/.well-known/jwks.json'),
);

export async function authenticate(idToken) {
  const { payload } = await jwtVerify(idToken, jwks, {
    issuer: 'https://oauth.telegram.org',
    audience: '123456789',
  });
  return payload.sub;
}
```

### Protecting against replayed tokens

Generate a random nonce on your backend and pass it to the login:

```dart
final result = await telegramLogin.signIn(nonce: nonce);
```

Telegram documents the nonce for the web library, which the plugin uses on the web, Windows and Linux. On the other platforms it is sent as the standard OpenID Connect parameter: make sure that the claim comes back before you require it.

### Is the login page secure?

- The page holds no secrets, and your site receives nothing: the parameters of the login are in the fragment of the address, which browsers do not send, and the token goes straight from the browser to the app.
- The data of the user stays in the browser tab, and the page deletes it as soon as it shows it: after a reload it is gone. Only the photo is loaded from Telegram.
- The app only listens on `127.0.0.1`, on a random port, during a login. It only accepts requests that carry the random secret of that login.
- The `Content-Security-Policy` of the page lets it send the token only to the computer it runs on.

---

## 🧪 Testing Your App

Replace the platform implementation with a fake:

```dart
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

## 📄 API Reference

### `TelegramNativeLogin`

| Method                 | Returns                       | Description                                                              |
| ---------------------- | ----------------------------- | ------------------------------------------------------------------------ |
| `signIn({nonce})`      | `Future<TelegramLoginResult>` | Logs the user in. Throws a `TelegramLoginException` if it does not succeed |
| `warmUp()`             | `Future<void>`                | Loads Telegram's library in advance on the web                           |
| `cancel()`             | `Future<bool>`                | Ends the login in progress, which fails with `cancelled`                 |
| `handleRedirect(uri)`  | `Future<bool>`                | Only for iOS apps that [intercept URLs](#-troubleshooting) before Flutter |

### `TelegramLoginConfig`

| Field            | Used by             | Description                                               |
| ---------------- | ------------------- | --------------------------------------------------------- |
| `clientId`       | All                 | The client ID of the bot                                  |
| `redirectUri`    | Android, iOS, macOS | Link on your login domain, where the user comes back      |
| `callbackScheme` | iOS, macOS          | Custom scheme for systems without HTTPS callbacks         |
| `desktop`        | Windows, Linux      | Your [login page](#windows-and-linux), and how to open it |
| `scopes`         | All                 | What to ask the user for. Defaults to `{profile}`         |

### `TelegramDesktopConfig`

| Field            | Description                                                                   |
| ---------------- | ----------------------------------------------------------------------------- |
| `loginPage`      | The address of your login page, exactly as registered in BotFather            |
| `pageParameters` | Values of your choice for the page, such as `lang`. Do not pass secrets       |
| `openBrowser`    | [Opens the page](#opening-the-browser-your-way). Defaults to the default browser |

### `TelegramLoginScope`

| Scope       | Gives you                                              |
| ----------- | ------------------------------------------------------ |
| `profile`   | Telegram ID, name, username and photo                  |
| `phone`     | Verified phone number, if the user agrees to share it  |
| `botAccess` | Permission for your bot to send messages to the user   |

### `TelegramLoginResult`

| Field     | Type           | Description                                                    |
| --------- | -------------- | -------------------------------------------------------------- |
| `idToken` | `String`       | The token to [validate on your backend](#-validating-the-token) |
| `user`    | `TelegramUser` | What the token says about the user                             |

### `TelegramUser`

| Field                     | Type      | Description                                                 |
| ------------------------- | --------- | ----------------------------------------------------------- |
| `subject`                 | `String`  | The stable identifier of the user for this bot              |
| `id`                      | `int?`    | The Telegram ID                                             |
| `name`                    | `String?` | The full name                                               |
| `givenName`, `familyName` | `String?` | First and last name                                         |
| `username`                | `String?` | The username, without `@`                                   |
| `photoUrl`                | `Uri?`    | The profile photo. It may not load: have something else ready |
| `phoneNumber`             | `String?` | The phone number in international format                    |

### `TelegramLoginException`

| Field        | Type                     | Description                                                  |
| ------------ | ------------------------ | ------------------------------------------------------------ |
| `code`       | `TelegramLoginErrorCode` | Why the login did not succeed                                |
| `message`    | `String`                 | A description in English for you, not for your users         |
| `httpStatus` | `int?`                   | The status with which Telegram answered, when there is one   |

### `TelegramLoginErrorCode`

| Code                   | Meaning                                                              |
| ---------------------- | -------------------------------------------------------------------- |
| `cancelled`            | The user closed the login, or you called `cancel()`                  |
| `accessDenied`         | The user refused to log in                                           |
| `loginInProgress`      | Another `signIn()` has not completed yet                             |
| `invalidConfiguration` | The configuration is incomplete or malformed for this platform       |
| `presentationFailed`   | The login could not be shown: blocked popup, or no browser           |
| `network`              | Telegram could not be reached                                        |
| `server`               | Telegram rejected the login. Check what is registered in BotFather   |
| `invalidResponse`      | Telegram answered with something unexpected                          |
| `unknown`              | Unexpected platform error                                            |

---

## 📟 Example App

The [example](example) is a telegram form from the days of the teleprinter: Telegram's answer is printed on strips of paper, whatever the size of the window. [Try it in your browser](https://vdes.it/telegram-native-login/demo/), or run it on any platform with your own bot:

```bash
cd example
cp bot.sample.json bot.json   # Then write your values in it.
flutter run --dart-define-from-file=bot.json
```

**Show setup details** opens a panel with what this build and BotFather must agree on, ready to copy: client ID, App Link and whether Android verified it, package name, SHA-256 fingerprint, bundle ID, or the exact address of the page.

Its [README](example/README.md) explains the values that each platform needs.

---

## 🩺 Troubleshooting

### Web, Windows, Linux

**The popup says `redirect_uri required`.** The address in the browser is not among the allowed URLs of the bot. They must be identical, including `www`, the extension and the final slash: `/app/` and `/app/index.html` are two addresses, even if they show the same page. If you have just registered the address, close the popup and try again after a minute.

**Every login is reported as cancelled, or as not completed.** See [Cross-Origin-Opener-Policy](#web). It applies to your login page too.

### Windows and Linux only

**The page always says to start the login from the app.** Your site redirects to another address and loses the part after `#`. Set the final address as the `loginPage`.

**After the login, the browser cannot connect to `127.0.0.1`.** The app is not waiting anymore: the login was cancelled, or the app was closed. Start again from the app.

### Android only

**The browser opens a web page instead of going back to the app.** The App Link is not verified. Check that the fingerprint registered in BotFather is that of the certificate that signed _this_ build, reinstall the app, and look at the output of `adb shell pm get-app-links com.example.app`.

### iOS and macOS

**The login fails with `invalidConfiguration`, and the message mentions associated domains.** The `webcredentials` entry is missing, or Apple's CDN has cached an older version of the association. During development, append `?mode=developer` to the entries to skip the CDN. Then turn on **Associated Domains Development** in the developer settings of the device, or run `swcutil developer-mode -e true` on a Mac.

**On iOS, Telegram opens, but the app does not receive the redirect.** Check the `applinks` entry. If other code in your app intercepts URLs before Flutter, pass them to `telegramLogin.handleRedirect(uri)`, which returns whether the login was waiting for them.

---

## ❓ Frequently Asked Questions

### Do I need a client secret?

No. An app cannot keep a secret, and this plugin never asks for one: PKCE protects the login on Android, iOS and macOS, and the web library does not need it.

### Do I need a backend?

Not to show who the user is. You do need one to trust it: anybody can write a token by hand, and only [validating it](#-validating-the-token) tells a real one from a fake.

### Does it work if Telegram is not installed?

Yes. The login continues in the browser, where the user can log in with their phone number.

### Why do Windows and Linux need a web page?

Because Telegram only sends users back to verified links and to HTTPS addresses, and a desktop app has neither. A static page is enough, and [the plugin writes it for you](#windows-and-linux).

### Can I write the HTML and JavaScript of that page myself?

Yes, all of it. Follow the [contract between the page and the app](#-writing-your-own-login-page), which includes a complete page to start from.

### Can I use it on `localhost`?

Not on the web: BotFather does not accept local addresses. On Windows and Linux you can, because the app opens your published page even while you develop.

---

## 🔍 How It Works

On Android, iOS and macOS the plugin runs the OAuth 2.0 authorization code flow with PKCE:

1. It generates a random code verifier, which never leaves the memory of the app.
2. If Telegram is installed, it asks Telegram for a link that authorizes the login in the app, and opens it. Otherwise it opens the authorization page in a Custom Tab, or in an `ASWebAuthenticationSession`.
3. Telegram redirects the user to the redirect URI, with a code. The redirect is a verified link (an App Link on Android, a Universal Link on iOS), which no other app can intercept. On Android a dedicated activity receives it, closes the Custom Tab, and brings your activity back.
4. It exchanges the code and the verifier for the ID token.

If the user comes back without a redirect, the login is cancelled. The login does not survive the death of the app: if the system kills it while the user is in Telegram, they have to start again.

On the web, Windows and Linux the login runs in Telegram's official web library.

---

## 🤝 Contributing

Contributions, feature requests and issues are welcome: [open an issue](https://github.com/enzo-desimone/telegram_native_login/issues).

The Dart and native sides talk through [Pigeon](https://pub.dev/packages/pigeon). After editing `pigeons/messages.dart`, regenerate the bindings:

```bash
dart run pigeon --input pigeons/messages.dart
```

Run the tests:

```bash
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

---

## 👤 Author & License

<a href="https://vdes.it">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://vdes.it/logo-dark.svg">
    <img src="https://vdes.it/logo-social.png" alt="VDES - Vincenzo De Simone" width="140">
  </picture>
</a>

Made and maintained by [Vincenzo De Simone (VDES)](https://vdes.it), a software engineer from Parma, Italy, who builds custom software, apps, e-commerce and automation for professionals and companies.

- **Work with me**: [work@vdes.it](mailto:work@vdes.it) or [vdes.it](https://vdes.it)
- **More Flutter and Dart packages**: [pub.dev/publishers/vdes.it](https://pub.dev/publishers/vdes.it/packages)
- **Follow**: [GitHub](https://github.com/enzo-desimone) and [LinkedIn](https://www.linkedin.com/in/enzo-desimone/)

Released under the [MIT License](LICENSE). This is an unofficial package, not affiliated with Telegram. The flow follows the one of the official SDKs for [iOS][ios-sdk] and [Android][android-sdk].

[docs]: https://core.telegram.org/bots/telegram-login
[jwks]: https://oauth.telegram.org/.well-known/jwks.json
[ios-sdk]: https://github.com/TelegramMessenger/telegram-login-ios
[android-sdk]: https://github.com/TelegramMessenger/telegram-login-android
