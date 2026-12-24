/// Why a Telegram login failed.
enum TelegramLoginErrorCode {
  /// The user closed the login, or the app cancelled it.
  cancelled,

  /// The user explicitly refused to log in.
  accessDenied,

  /// Another login is already in progress.
  loginInProgress,

  /// The configuration is incomplete or malformed for this platform.
  invalidConfiguration,

  /// The login could not be shown, for example because the browser blocked the
  /// popup, or there is no browser.
  presentationFailed,

  /// Telegram could not be reached.
  network,

  /// Telegram rejected the login. This usually means that the app, or its
  /// redirect URI, is not registered correctly in @BotFather.
  server,

  /// Telegram answered with something that the plugin does not understand.
  invalidResponse,

  /// An unexpected platform error.
  unknown,
}

/// Thrown when a Telegram login does not succeed.
final class TelegramLoginException implements Exception {
  /// Creates an exception.
  const TelegramLoginException(this.code, this.message, {this.httpStatus});

  /// The reason of the failure, to decide how to react.
  final TelegramLoginErrorCode code;

  /// A description of the failure for developers. It is not localized.
  final String message;

  /// The HTTP status returned by Telegram, if [code] is
  /// [TelegramLoginErrorCode.server] and the status was an error.
  final int? httpStatus;

  @override
  String toString() => 'TelegramLoginException(${code.name}): $message';
}
