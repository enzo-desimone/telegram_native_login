import 'dart:async';

import '../../models/telegram_login_config.dart';
import '../../models/telegram_login_exception.dart';
import '../../models/telegram_login_scope.dart';

/// A login that runs in Telegram's web library, in the app itself on the web
/// and in the system browser on desktop.
///
/// The first outcome wins: the ones that follow, such as the library reporting
/// that [cancel] closed its popup, are ignored.
final class LibraryLoginAttempt {
  /// Starts an attempt.
  LibraryLoginAttempt() {
    // It may fail before anybody listens to it.
    idToken.ignore();
  }

  /// Reported by the login page when the library is missing.
  static const libraryNotLoaded = 'library_not_loaded';

  final _idToken = Completer<String>();

  /// The encoded ID token. Fails with a [TelegramLoginException].
  Future<String> get idToken => _idToken.future;

  /// Whether the outcome is known.
  bool get isDone => _idToken.isCompleted;

  /// Ends the attempt with the response of the library.
  void complete({String? idToken, String? error}) {
    if (idToken == null || idToken.isEmpty) return fail(_exception(error));
    if (!isDone) _idToken.complete(idToken);
  }

  /// Ends the attempt with [exception].
  void fail(TelegramLoginException exception) {
    if (!isDone) _idToken.completeError(exception);
  }

  /// Cancels the attempt. Returns false if it is already over.
  bool cancel([String message = 'The login was cancelled.']) {
    if (isDone) return false;
    fail(TelegramLoginException(TelegramLoginErrorCode.cancelled, message));
    return true;
  }

  static TelegramLoginException _exception(String? error) => switch (error) {
    'popup_closed' => const TelegramLoginException(
      TelegramLoginErrorCode.cancelled,
      'The user closed the login popup.',
    ),
    'access_denied' => const TelegramLoginException(
      TelegramLoginErrorCode.accessDenied,
      'The user refused to log in.',
    ),
    libraryNotLoaded => const TelegramLoginException(
      TelegramLoginErrorCode.network,
      'The browser could not load the login library of Telegram.',
    ),
    null ||
    '' ||
    'missing id_token' ||
    'malformed id_token' => const TelegramLoginException(
      TelegramLoginErrorCode.invalidResponse,
      'Telegram did not return a valid ID token.',
    ),
    _ => TelegramLoginException(
      TelegramLoginErrorCode.server,
      'Telegram rejected the login: $error',
    ),
  };
}

/// Translates the scopes for Telegram's web library, which has its own names.
extension LibraryScopes on TelegramLoginConfig {
  /// The value of the `scope` option.
  List<String> get libraryScopes => [
    for (final scope in scopes)
      switch (scope) {
        TelegramLoginScope.profile => 'profile',
        TelegramLoginScope.phone => 'phone',
        TelegramLoginScope.botAccess => 'write',
      },
  ];
}
