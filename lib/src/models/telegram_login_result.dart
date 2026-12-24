import 'package:meta/meta.dart';

import 'telegram_login_exception.dart';
import 'telegram_user.dart';

/// A successful Telegram login.
final class TelegramLoginResult {
  /// Creates a result. Useful to fake a login in tests.
  const TelegramLoginResult({required this.idToken, required this.user});

  /// Creates a result from an encoded [idToken].
  ///
  /// Throws a [TelegramLoginException] if it is not a JSON Web Token.
  @internal
  factory TelegramLoginResult.fromIdToken(String idToken) {
    try {
      return TelegramLoginResult(
        idToken: idToken,
        user: parseTelegramUser(idToken),
      );
    } on FormatException catch (e) {
      throw TelegramLoginException(
        TelegramLoginErrorCode.invalidResponse,
        'Telegram returned a malformed ID token: ${e.message}',
      );
    }
  }

  /// The OpenID Connect ID token: a JSON Web Token signed by Telegram.
  ///
  /// Send it to your backend, which must
  /// [validate it](https://core.telegram.org/bots/telegram-login#validating-id-tokens)
  /// before trusting it.
  final String idToken;

  /// The user described by [idToken].
  ///
  /// **The plugin does not verify the signature of the token.** Use this to
  /// greet the user, never to decide what they have access to.
  final TelegramUser user;

  // The token is a credential: keep it out of logs.
  @override
  String toString() => 'TelegramLoginResult(user: $user)';
}
