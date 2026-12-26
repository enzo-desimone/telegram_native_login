import 'package:flutter/foundation.dart';

/// What [@BotFather](https://t.me/botfather) says about the bot, in **Bot
/// Settings → Login Widget**.
///
/// None of these values is a secret: they are part of every app that uses them.
final class Bot {
  const Bot({
    this.clientId = '',
    this.androidLoginHost = '',
    this.appleLoginHost = '',
    this.loginPage = '',
  });

  /// Reads the values passed with `--dart-define-from-file=bot.json`.
  const Bot.fromEnvironment()
    : this(
        clientId: const String.fromEnvironment(clientIdKey),
        androidLoginHost: const String.fromEnvironment(androidLoginHostKey),
        appleLoginHost: const String.fromEnvironment(appleLoginHostKey),
        loginPage: const String.fromEnvironment(loginPageKey),
      );

  static const clientIdKey = 'TELEGRAM_CLIENT_ID';
  static const androidLoginHostKey = 'TELEGRAM_ANDROID_LOGIN_HOST';
  static const appleLoginHostKey = 'TELEGRAM_APPLE_LOGIN_HOST';
  static const loginPageKey = 'TELEGRAM_DESKTOP_LOGIN_PAGE';

  final String clientId;

  /// The login domain of the Android app, such as `app123456-login.tg.dev`.
  ///
  /// `android/app/build.gradle.kts` gives it to the manifest too.
  final String androidLoginHost;

  /// The login domain of the iOS and macOS app, such as
  /// `app654321-login.tg.dev`.
  ///
  /// It is also in the associated domains, in Xcode.
  final String appleLoginHost;

  /// The address of the login page for Windows and Linux.
  final String loginPage;

  static bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// The login domain of this app: BotFather gives a different one to each.
  String get loginHost => _isAndroid ? androidLoginHost : appleLoginHost;

  /// The name of the value that sets [loginHost].
  String get loginHostKey =>
      _isAndroid ? androidLoginHostKey : appleLoginHostKey;

  /// The link that brings users back to the app on Android, iOS and macOS.
  String get redirectUri => 'https://$loginHost/tglogin';

  /// Whether there is everything that the login needs on this platform.
  bool get isReady =>
      clientId.isNotEmpty &&
      (kIsWeb ||
          switch (defaultTargetPlatform) {
            TargetPlatform.windows ||
            TargetPlatform.linux => loginPage.isNotEmpty,
            _ => loginHost.isNotEmpty,
          });
}
