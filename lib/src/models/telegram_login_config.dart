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
/// | Windows, Linux | [loopbackOrigin]                             |
final class TelegramLoginConfig {
  /// Creates a configuration.
  const TelegramLoginConfig({
    required this.clientId,
    this.redirectUri,
    this.callbackScheme,
    this.loopbackOrigin,
    this.scopes = const {TelegramLoginScope.profile},
  });

  /// The client ID of the bot.
  final String clientId;

  /// Where Telegram sends the user back to on Android, iOS and macOS, exactly
  /// as it is registered.
  ///
  /// Either the HTTPS link that Telegram provides, for example
  /// `https://app123456-login.tg.dev/tglogin`, or a link with a custom scheme,
  /// for example `myapp://telegram-login`.
  ///
  /// Prefer the HTTPS link: the operating system verifies that it belongs to
  /// the app, while any app can claim a custom scheme.
  final String? redirectUri;

  /// The custom scheme, for example `myapp`, that ends the browser login on
  /// Apple systems that do not support an HTTPS [redirectUri] there.
  ///
  /// These are iOS before 17.4 and macOS before 14.4. More recent systems, and
  /// logins that happen in the Telegram app, do not use it.
  final String? callbackScheme;

  /// The local origin that serves the login page on Windows and Linux, for
  /// example `http://localhost:53682`.
  ///
  /// Choose a free port and register the origin among the allowed URLs of the
  /// bot. The plugin listens to it only while a login is in progress.
  final String? loopbackOrigin;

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

  /// Returns the loopback origin, or throws if it cannot work.
  Uri requireLoopbackOrigin() {
    final value = loopbackOrigin;
    if (value == null) {
      throw _invalid('loopbackOrigin is required on this platform.');
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.isScheme('http') ||
        !const {'localhost', '127.0.0.1'}.contains(uri.host) ||
        !uri.hasPort ||
        !const {'', '/'}.contains(uri.path) ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw _invalid(
        'loopbackOrigin must look like "http://localhost:53682", '
        'but it is "$value".',
      );
    }
    return uri;
  }

  static TelegramLoginException _invalid(String message) =>
      TelegramLoginException(
        TelegramLoginErrorCode.invalidConfiguration,
        message,
      );
}
