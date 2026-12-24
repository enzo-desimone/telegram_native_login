import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../models/telegram_login_config.dart';
import '../../models/telegram_login_exception.dart';
import '../library/library_login_attempt.dart';

/// Receives the outcome of a login from the login page open in the browser.
///
/// It only accepts connections from this computer, and only requests that carry
/// the secret of the current login, which keeps out every other page.
final class LoopbackLoginServer {
  LoopbackLoginServer._(
    this._server,
    this._attempt,
    this._page,
    this._pageParameters,
  ) {
    _server.listen((request) => unawaited(_handle(request)));
  }

  final HttpServer _server;
  final LibraryLoginAttempt _attempt;
  final Uri _page;
  final Map<String, String> _pageParameters;
  final String _state = _randomToken();

  /// Starts listening for the outcome of [attempt], on a free port.
  ///
  /// Throws a [TelegramLoginException] if the system does not allow it.
  static Future<LoopbackLoginServer> start(
    LibraryLoginAttempt attempt, {
    required Uri page,
    Map<String, String> pageParameters = const {},
  }) async {
    try {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      return LoopbackLoginServer._(server, attempt, page, pageParameters);
    } on SocketException catch (e) {
      throw TelegramLoginException(
        TelegramLoginErrorCode.presentationFailed,
        'Could not listen for the outcome of the login: ${e.message}',
      );
    }
  }

  /// The address that opens the page to log in with [config].
  Uri loginUri(TelegramLoginConfig config, {String? nonce}) => _pageWith({
    'client_id': config.clientId,
    'scope': config.libraryScopes.join(' '),
    'nonce': ?nonce,
    'port': '${_server.port}',
    'state': _state,
  });

  /// Stops listening, after the responses in progress.
  Future<void> close() => _server.close();

  /// The parameters go in the fragment, which browsers do not send to the site.
  /// `page/telegram-login.js` reads them.
  Uri _pageWith(Map<String, String> parameters) => _page.replace(
    fragment: Uri(queryParameters: {..._pageParameters, ...parameters}).query,
  );

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    try {
      final host = request.headers.value(HttpHeaders.hostHeader);
      // The host check defeats DNS rebinding.
      if (host != '${_server.address.address}:${_server.port}' ||
          request.uri.queryParameters['state'] != _state) {
        response.statusCode = HttpStatus.forbidden;
      } else if (request.method != 'POST') {
        response.statusCode = HttpStatus.methodNotAllowed;
      } else {
        final form = Uri.splitQueryString(await utf8.decodeStream(request));
        final idToken = form['id_token'];
        // Back to the page, which tells the user how it went.
        final outcome = {'outcome': idToken == null ? 'failed' : 'success'};
        response
          ..statusCode = HttpStatus.seeOther
          ..headers.set(HttpHeaders.locationHeader, '${_pageWith(outcome)}');
        // Answer first: ending the attempt stops the server.
        await response.close();
        _attempt.complete(idToken: idToken, error: form['error']);
      }
    } on FormatException {
      response.statusCode = HttpStatus.badRequest;
    } on IOException {
      // The browser went away. There is nobody to answer to.
    } finally {
      unawaited(response.close().then((_) {}, onError: (_) {}));
    }
  }

  static String _randomToken() {
    final random = Random.secure();
    final bytes = List.generate(32, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }
}
