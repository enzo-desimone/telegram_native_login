import 'package:flutter/foundation.dart';

/// The bot that the example logs in with: the demo bot of VDES.
///
/// To use yours, replace these values with the ones that
/// [@BotFather](https://t.me/botfather) shows in **Bot Settings → Login
/// Widget**. None of them is a secret: they are part of every app that uses
/// them.
const demoBot = Bot(
  clientId: '8719696498',
  androidLoginHost: 'app1529727632-login.tg.dev',
  appleLoginHost: 'app2843219543-login.tg.dev',
  loginPage: 'https://vdes.it/telegram-native-login/index.html',
);

/// What BotFather says about a bot.
final class Bot {
  const Bot({
    required this.clientId,
    required this.androidLoginHost,
    required this.appleLoginHost,
    required this.loginPage,
  });

  final String clientId;

  /// The login domain of the Android app.
  ///
  /// It is also in `android/app/src/main/AndroidManifest.xml`.
  final String androidLoginHost;

  /// The login domain of the iOS and macOS app.
  ///
  /// It is also in the associated domains, in Xcode.
  final String appleLoginHost;

  /// The address of the login page for Windows and Linux.
  final String loginPage;

  /// The login domain of this app: BotFather gives a different one to each.
  String get loginHost => defaultTargetPlatform == TargetPlatform.android
      ? androidLoginHost
      : appleLoginHost;

  /// The link that brings users back to the app on Android, iOS and macOS.
  String get redirectUri => 'https://$loginHost/tglogin';
}
