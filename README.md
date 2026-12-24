# telegram_native_login

Log in with Telegram on every platform Flutter supports.

The flow is written natively in Kotlin and Swift, from scratch, on top of
Telegram's [OpenID Connect endpoints][docs]. There are no third-party SDKs to
download and no code to add to your `MainActivity` or `AppDelegate`.

```dart
const telegramLogin = TelegramNativeLogin(
  TelegramLoginConfig(
    clientId: '123456789',
    redirectUri: 'https://app123456-login.tg.dev/tglogin',
  ),
);

final result = await telegramLogin.signIn();
print('Hello, ${result.user.name}!');
```

## Platforms

| Platform | Minimum | How the user logs in                                            |
| -------- | ------- | --------------------------------------------------------------- |
| Android  | 7.0     | Telegram app, or a Custom Tab if it is not installed            |
| iOS      | 15.0    | Telegram app, or the system login sheet if it is not installed  |
| macOS    | 12.0    | System login sheet                                              |
| Web      | —       | Popup of Telegram's official web library                        |
| Windows  | 10      | System browser _(experimental, [see below](#windows-and-linux))_ |
| Linux    | —       | System browser _(experimental, [see below](#windows-and-linux))_ |

Requires Flutter 3.44 or later.

## Features

- **It always completes.** Closing the browser, leaving Telegram without
  approving, or a blocked popup end the login with an error you can handle,
  never with a `Future` that hangs.
- **It does not depend on your navigation.** Redirects do not reach your router
  as deep links, and the Android launch mode of your activity does not matter.
- **It is secure by default.** Every login uses its own PKCE (S256) verifier,
  no client secret is involved, and tokens stay out of logs.
- **It is typed.** One exception, one enum of reasons, and a user object.
- **It is easy to test.** Replace the platform implementation with a fake.

## Setup

### 1. Register your app in BotFather

Open [@BotFather](https://t.me/botfather), choose your bot, and go to **Bot
Settings → Login Widget**. Take note of the **client ID** and register the
platforms you support:

| Platform       | What to register                                                      |
| -------------- | --------------------------------------------------------------------- |
| Android        | Package name and SHA-256 fingerprint of **every** signing certificate |
| iOS, macOS     | Bundle ID and Team ID                                                 |
| Web            | The origin of your site, for example `https://example.com`            |
| Windows, Linux | The loopback origin, for example `http://localhost:53682`             |

For mobile apps Telegram provides a domain such as `app123456-login.tg.dev`. The
examples below use it: replace it with yours.

To get the fingerprints on Android, run `./gradlew signingReport`. If you use
Play App Signing, also register the certificate shown in the Play Console.

### 2. Add the package

```sh
flutter pub add telegram_native_login
```

### 3. Configure the platforms

#### Android

Add the intent filter of your redirect URI to
`android/app/src/main/AndroidManifest.xml`, inside `<application>`:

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

To use a custom scheme instead, remove `android:autoVerify` and set `scheme` and
`host` to those of your URI, for example `myapp` and `telegram-login`.

#### iOS

In Xcode, open **Signing & Capabilities**, add **Associated Domains**, and add
both of these:

```text
applinks:app123456-login.tg.dev
webcredentials:app123456-login.tg.dev
```

The first one brings the user back from the Telegram app. The second one lets the
system login sheet accept the link, which it does from iOS 17.4.

To log in with the sheet on **earlier versions** of iOS, register a custom scheme
too, and set it as the `callbackScheme` of the configuration.

To use a custom scheme only, skip the associated domains and declare it in
`ios/Runner/Info.plist`:

```xml
<key>CFBundleURLTypes</key>
<array>
  <dict>
    <key>CFBundleURLSchemes</key>
    <array>
      <string>myapp</string>
    </array>
  </dict>
</array>
```

Optionally, declare the scheme of Telegram as well. It lets the plugin find out
that Telegram is not installed without asking the server, which saves a request:

```xml
<key>LSApplicationQueriesSchemes</key>
<array>
  <string>tg</string>
</array>
```

#### macOS

Add the `webcredentials` domain as on iOS, and allow outgoing connections in both
`macos/Runner/DebugProfile.entitlements` and `macos/Runner/Release.entitlements`:

```xml
<key>com.apple.security.network.client</key>
<true/>
```

HTTPS redirect URIs require macOS 14.4. Set a `callbackScheme` to support earlier
versions.

#### Web

There is nothing to configure. If your server sends the
`Cross-Origin-Opener-Policy` header, its value must be
`same-origin-allow-popups`: with `same-origin` the popup cannot report the
result, and every login looks cancelled.

#### Windows and Linux

Telegram has no SDK for desktop apps. The plugin opens the system browser on a
page that it serves from your computer while the login lasts, and which uses the
official web library. Choose a port that is likely to be free, register the
origin in BotFather, and set it as the `loopbackOrigin`:

```dart
TelegramLoginConfig(
  clientId: '123456789',
  loopbackOrigin: 'http://localhost:53682',
)
```

> [!NOTE]
> Telegram does not document whether it accepts loopback origins. This is why
> these platforms are experimental: try them with your bot before relying on
> them.

## Usage

### Configure

A single configuration can serve all the platforms. Each one reads what it needs.

```dart
const telegramLogin = TelegramNativeLogin(
  TelegramLoginConfig(
    clientId: '123456789',
    redirectUri: 'https://app123456-login.tg.dev/tglogin',
    loopbackOrigin: 'http://localhost:53682',
    scopes: {TelegramLoginScope.profile, TelegramLoginScope.phone},
  ),
);
```

| Field            | Used by             | Description                                             |
| ---------------- | ------------------- | ------------------------------------------------------- |
| `clientId`       | All                 | The client ID of the bot                                |
| `redirectUri`    | Android, iOS, macOS | Where Telegram sends the user back, as registered       |
| `callbackScheme` | iOS, macOS          | Custom scheme for systems without HTTPS callbacks       |
| `loopbackOrigin` | Windows, Linux      | Local origin that serves the login page                 |
| `scopes`         | All                 | What to ask the user for. Defaults to `{profile}`       |

| Scope       | Gives you                                                  |
| ----------- | ---------------------------------------------------------- |
| `profile`   | Telegram ID, name, username and photo                      |
| `phone`     | Verified phone number, if the user agrees to share it      |
| `botAccess` | Permission for your bot to send messages to the user       |

### Log in

```dart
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

| Code                   | Meaning                                                               |
| ---------------------- | --------------------------------------------------------------------- |
| `cancelled`            | The user closed the login, or you called `cancel()`                   |
| `accessDenied`         | The user refused to log in                                            |
| `loginInProgress`      | Another `signIn()` has not completed yet                              |
| `invalidConfiguration` | The configuration is incomplete or malformed for this platform        |
| `presentationFailed`   | The login could not be shown: blocked popup, no browser, port in use  |
| `network`              | Telegram could not be reached                                         |
| `server`               | Telegram rejected the login. Check what is registered in BotFather    |
| `invalidResponse`      | Telegram answered with something unexpected                           |
| `unknown`              | Unexpected platform error                                             |

### Warm up

Call `warmUp()` when the login screen appears. On the web it loads Telegram's
library in advance, so that the browser does not block the popup. It does nothing
on the other platforms.

```dart
@override
void initState() {
  super.initState();
  telegramLogin.warmUp();
}
```

### Cancel

```dart
await telegramLogin.cancel(); // signIn() fails with `cancelled`.
```

### Validate the token on your backend

`result.user` is decoded from the token **without verifying it**. It is meant to
greet the user, not to authenticate them. Send `result.idToken` to your backend,
which must check:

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

To protect against replayed tokens, generate a random nonce on your backend and
pass it to `signIn(nonce: nonce)`. Telegram documents the nonce for the web
library, which the plugin uses on the web, Windows and Linux. On the other
platforms it is sent as the standard OpenID Connect parameter: make sure that the
claim comes back before you require it.

### Test your app

Replace the platform implementation with a fake:

```dart
import 'package:telegram_native_login/telegram_native_login.dart';
import 'package:telegram_native_login/telegram_native_login_platform_interface.dart';

final class FakeTelegramLogin extends TelegramNativeLoginPlatform {
  @override
  Future<String> signIn(TelegramLoginConfig config, {String? nonce}) async =>
      'e30.eyJzdWIiOiIxIiwibmFtZSI6IkFkYSJ9.c2ln'; // {"sub":"1","name":"Ada"}

  @override
  Future<bool> cancel() async => false;
}

void main() {
  setUp(() => TelegramNativeLoginPlatform.instance = FakeTelegramLogin());
}
```

## How it works

On Android, iOS and macOS the plugin runs the OAuth 2.0 authorization code flow
with PKCE:

1. It generates a random code verifier, which never leaves the memory of the app.
2. If Telegram is installed, it asks Telegram for a link that authorizes the login
   in the app, and opens it. Otherwise it opens the authorization page in a
   Custom Tab, or in an `ASWebAuthenticationSession`.
3. Telegram redirects the user to the redirect URI, with a code. On Android the
   redirect is received by a dedicated activity, which also closes the Custom Tab
   and brings your activity back.
4. It exchanges the code and the verifier for the ID token.

If the user comes back without a redirect, the login is cancelled.

The login does not survive the death of the app: if the system kills it while the
user is in Telegram, they have to start again.

## Troubleshooting

**Android: the browser opens a web page instead of going back to the app.**
The App Link is not verified. Check that the fingerprint registered in BotFather
is that of the certificate that signed _this_ build, reinstall the app, and look
at the output of:

```sh
adb shell pm get-app-links com.example.app
```

**iOS: the login fails with `invalidConfiguration`, and the message mentions
associated domains.** The `webcredentials` entry is missing, or Apple's CDN has
cached an older version of the association. During development, append
`?mode=developer` to the entries.

**iOS: Telegram opens, but the app does not receive the redirect.** Check the
`applinks` entry. If other code in your app intercepts URLs before Flutter, pass
them to `telegramLogin.handleRedirect(uri)`, which returns whether the login was
waiting for them.

**Web: every login is reported as cancelled.** See
[Cross-Origin-Opener-Policy](#web).

## Example

The [example](example) runs on all the platforms with your own bot:

```sh
cd example
flutter run --dart-define=TELEGRAM_CLIENT_ID=123456789
```

## Contributing

The Dart and native sides talk through [Pigeon](https://pub.dev/packages/pigeon).
After editing `pigeons/messages.dart`, regenerate the bindings:

```sh
dart run pigeon --input pigeons/messages.dart
```

Run the tests:

```sh
flutter test                                                     # Dart
flutter test --platform chrome                                   # Web
cd example/android && ./gradlew :telegram_native_login:testDebugUnitTest
cd example/ios && xcodebuild test -workspace Runner.xcworkspace -scheme Runner \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

## License

[MIT](LICENSE). This is an unofficial package, not affiliated with Telegram. The
flow follows the one of the official SDKs for [iOS][ios-sdk] and
[Android][android-sdk].

[docs]: https://core.telegram.org/bots/telegram-login
[jwks]: https://oauth.telegram.org/.well-known/jwks.json
[ios-sdk]: https://github.com/TelegramMessenger/telegram-login-ios
[android-sdk]: https://github.com/TelegramMessenger/telegram-login-android
