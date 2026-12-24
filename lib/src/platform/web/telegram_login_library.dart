import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Telegram's official login library for the web.
///
/// See https://core.telegram.org/bots/telegram-login.
extension type TelegramLoginLibrary._(JSObject _) implements JSObject {
  /// Where Telegram serves the library from.
  static const url = 'https://oauth.telegram.org/js/telegram-login.js';

  /// The library, if the page has already loaded it.
  static TelegramLoginLibrary? get loaded => _telegram?.login;

  /// Adds the library to the page. Throws a [StateError] if that is impossible.
  static Future<TelegramLoginLibrary> load() async {
    if (loaded case final library?) return library;

    final script = web.HTMLScriptElement()
      ..src = url
      ..async = true;
    final done = Completer<void>();
    script
      ..onload = ((web.Event _) => done.complete()).toJS
      ..onerror = ((JSAny? _) {
        done.completeError(StateError('$url could not be loaded.'));
      }).toJS;
    web.document.head!.append(script);

    try {
      await done.future;
    } on StateError {
      script.remove();
      rethrow;
    }
    return loaded ?? (throw StateError('$url does not define Telegram.Login.'));
  }

  /// Opens the login popup and calls [callback] once, with the outcome.
  external void auth(
    TelegramLoginOptions options,
    JSExportedDartFunction callback,
  );

  /// Closes the login popup, if any.
  external void close();
}

/// The options of [TelegramLoginLibrary.auth].
extension type TelegramLoginOptions._(JSObject _) implements JSObject {
  /// Creates options for the bot identified by [client_id].
  external factory TelegramLoginOptions({
    // The names are part of the JavaScript API.
    // ignore: non_constant_identifier_names
    String client_id,
    JSArray<JSString> scope,
    String? nonce,
  });
}

/// The outcome of [TelegramLoginLibrary.auth].
extension type TelegramLoginResponse._(JSObject _) implements JSObject {
  /// The encoded ID token, if the login succeeded.
  @JS('id_token')
  external String? get idToken;

  /// What went wrong, if the login failed.
  external String? get error;
}

/// The global object that Telegram's scripts share.
@JS('Telegram')
external _Telegram? get _telegram;

extension type _Telegram._(JSObject _) implements JSObject {
  @JS('Login')
  external TelegramLoginLibrary? get login;
}
