import 'package:flutter/foundation.dart';

/// What [@BotFather](https://t.me/botfather) says about the bot, in **Bot
/// Settings → Login Widget**.
///
/// None of these values is a secret: they are part of every app that uses them.
final class Bot {
  const Bot({this.clientId = '', this.loginHost = '', this.loginPage = ''});

  /// Reads the values passed with `--dart-define-from-file=bot.json`.
  const Bot.fromEnvironment()
    : this(
        clientId: const String.fromEnvironment(clientIdKey),
        loginHost: const String.fromEnvironment(loginHostKey),
        loginPage: const String.fromEnvironment(loginPageKey),
      );

  static const clientIdKey = 'TELEGRAM_CLIENT_ID';
  static const loginHostKey = 'TELEGRAM_LOGIN_HOST';
  static const loginPageKey = 'TELEGRAM_DESKTOP_LOGIN_PAGE';

  final String clientId;

  /// The login domain of the mobile app, such as `app123456-login.tg.dev`.
  final String loginHost;

  /// The address of the login page for Windows and Linux.
  final String loginPage;

  /// The link that brings users back to the app on Android, iOS and macOS.
  ///
  /// `android/app/build.gradle.kts` gives the same host to the manifest.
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
