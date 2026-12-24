import 'dart:async';
import 'dart:js_interop';

import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:web/web.dart' as web;

import '../../models/telegram_login_config.dart';
import '../../models/telegram_login_exception.dart';
import '../library/library_login_attempt.dart';
import '../telegram_native_login_platform.dart';
import 'telegram_login_library.dart';

/// Logs in through the popup of Telegram's official web library.
final class WebTelegramNativeLogin extends TelegramNativeLoginPlatform {
  Future<TelegramLoginLibrary>? _library;
  LibraryLoginAttempt? _attempt;

  /// Makes this the implementation in use. Called by Flutter.
  static void registerWith(Registrar registrar) {
    TelegramNativeLoginPlatform.instance = WebTelegramNativeLogin();
  }

  @override
  Future<void> warmUp() async {
    try {
      await _loadLibrary();
    } on TelegramLoginException {
      // signIn() tries again, and reports the error if it persists.
    }
  }

  @override
  Future<String> signIn(TelegramLoginConfig config, {String? nonce}) async {
    config.checkClientId();
    final attempt = _attempt = LibraryLoginAttempt();
    try {
      // Do not await a library that is already there: a popup that opens too
      // long after the user's click gets blocked.
      final library = TelegramLoginLibrary.loaded ?? await _loadLibrary();
      if (!attempt.isDone) _openPopup(library, config, nonce, attempt);
      return await attempt.idToken;
    } finally {
      _attempt = null;
    }
  }

  @override
  Future<bool> cancel() async {
    final isCancelled = _attempt?.cancel() ?? false;
    if (isCancelled) TelegramLoginLibrary.loaded?.close();
    return isCancelled;
  }

  Future<TelegramLoginLibrary> _loadLibrary() =>
      _library ??= TelegramLoginLibrary.load().onError<StateError>((e, _) {
        _library = null;
        throw TelegramLoginException(TelegramLoginErrorCode.network, e.message);
      });

  static void _openPopup(
    TelegramLoginLibrary library,
    TelegramLoginConfig config,
    String? nonce,
    LibraryLoginAttempt attempt,
  ) {
    void onResponse(TelegramLoginResponse response) =>
        attempt.complete(idToken: response.idToken, error: response.error);

    final options = TelegramLoginOptions(
      client_id: config.clientId,
      scope: [for (final scope in config.libraryScopes) scope.toJS].toJS,
      nonce: nonce,
    );
    final isBlocked = _isPopupBlockedDuring(
      () => library.auth(options, onResponse.toJS),
    );
    if (isBlocked) {
      attempt.fail(
        const TelegramLoginException(
          TelegramLoginErrorCode.presentationFailed,
          'The browser blocked the login popup. Call signIn() in response to a '
          'click, and warmUp() when the login screen appears.',
        ),
      );
    }
  }

  /// Runs [action], and returns whether the browser refused to open a window.
  ///
  /// The library never calls back if its popup is blocked, which would leave
  /// the login pending forever. It opens the popup synchronously, so observing
  /// `window.open` for the duration of the call is enough to find out.
  static bool _isPopupBlockedDuring(void Function() action) {
    var isBlocked = false;
    final open = _windowOpen;
    _windowOpen = (JSAny? url, JSAny? target, JSAny? features) {
      final popup = open.callAsFunction(web.window, url, target, features);
      isBlocked = popup == null;
      return popup;
    }.toJS;
    try {
      action();
    } finally {
      _windowOpen = open;
    }
    return isBlocked;
  }
}

@JS('window.open')
external JSFunction get _windowOpen;

@JS('window.open')
external set _windowOpen(JSFunction value);
