import 'telegram_desktop_config.dart';
import 'telegram_login_exception.dart';
import 'telegram_login_scope.dart';

/// Describes the Telegram bot that users log in with.
///
/// All the values come from the **Login Widget** settings of the bot in
/// [@BotFather](https://t.me/botfather).
///
/// Every platform reads only what it needs, so that one configuration can serve
/// them all:
///
/// | Platform       | Needs                                        |
/// | -------------- | -------------------------------------------- |
/// | Android        | [redirectUri]                                |
/// | iOS, macOS     | [redirectUri], optionally [callbackScheme]   |
/// | Web            | Nothing else                                 |
/// | Windows, Linux | [desktop]                                    |
final class TelegramLoginConfig {
  /// Creates a configuration.
  const TelegramLoginConfig({
    required this.clientId,
    this.redirectUri,
    this.callbackScheme,
    this.desktop,
    this.scopes = const {TelegramLoginScope.profile},
  });

  /// The client ID of the bot.
  final String clientId;

  /// Where Telegram sends the user back to on Android, iOS and macOS.
  ///
  /// It is a link on the login domain that BotFather gives to the app, for
  /// example `https://app123456-login.tg.dev/tglogin`. The operating system
  /// verifies that the domain belongs to the app, so that no other app can
  /// intercept the login.
  ///
  /// Every app has its own domain: the one of the Android app does not work on
  /// iOS and macOS, nor the other way around.
  final String? redirectUri;

  /// The custom scheme, for example `myapp`, that ends the browser login on
  /// Apple systems that do not support an HTTPS [redirectUri] there.
  ///
  /// These are iOS before 17.4 and macOS before 14.4. More recent systems, and
  /// logins that happen in the Telegram app, do not use it.
  final String? callbackScheme;

  /// How users log in on Windows and Linux.
  final TelegramDesktopConfig? desktop;

  /// What to ask the user for.
  ///
  /// The identity of the user is always included. An empty set asks for nothing
  /// else.
  final Set<TelegramLoginScope> scopes;
}

/// Validation shared by the platform implementations.
extension TelegramLoginConfigValidation on TelegramLoginConfig {
  /// The OAuth names of the requested scopes.
  List<String> get scopeValues => [
    'openid',
    for (final scope in scopes) scope.value,
  ];

  /// Throws if there is no [TelegramLoginConfig.clientId].
  void checkClientId() {
    if (clientId.isEmpty) throw _invalid('clientId is empty.');
  }

  /// Returns the redirect URI, or throws if it cannot work.
  String requireRedirectUri() {
    final value = redirectUri;
    if (value == null) {
      throw _invalid('redirectUri is required on this platform.');
    }
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw _invalid('redirectUri is not an absolute link: "$value".');
    }
    if (uri.isScheme('http')) {
      throw _invalid('redirectUri must use https or a custom scheme.');
    }
    if (uri.hasQuery || uri.hasFragment) {
      throw _invalid('redirectUri must not have a query or a fragment.');
    }
    return value;
  }

  /// Returns the desktop configuration and the address of its login page, or
  /// throws if they cannot work.
  (TelegramDesktopConfig, Uri) requireDesktop() {
    final desktop = this.desktop;
    if (desktop == null) {
      throw _invalid('desktop is required on this platform.');
    }
    final page = Uri.tryParse(desktop.loginPage);
    if (page == null ||
        !page.isScheme('https') ||
        page.host.isEmpty ||
        page.hasQuery ||
        page.hasFragment) {
      throw _invalid(
        'desktop.loginPage must look like '
        '"https://example.com/telegram-login.html", '
        'but it is "${desktop.loginPage}".',
      );
    }
    return (desktop, page);
  }

  static TelegramLoginException _invalid(String message) =>
      TelegramLoginException(
        TelegramLoginErrorCode.invalidConfiguration,
        message,
      );
}
