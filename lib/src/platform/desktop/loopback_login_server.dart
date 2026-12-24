import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../models/telegram_login_config.dart';
import '../../models/telegram_login_exception.dart';
import '../library/library_login_attempt.dart';
import 'login_page.dart';

/// Serves the login page to the browser and receives the outcome from it.
///
/// It only accepts connections from this computer, and only answers requests
/// that carry the secret of the current login, which keeps out the other pages
/// open in the browser.
final class LoopbackLoginServer {
  LoopbackLoginServer._(
    this._origin,
    this._config,
    this._nonce,
    this._attempt,
    this._sockets,
  ) {
    for (final socket in _sockets) {
      socket.listen((request) => unawaited(_handle(request)));
    }
  }

  final Uri _origin;
  final TelegramLoginConfig _config;
  final String? _nonce;
  final LibraryLoginAttempt _attempt;
  final List<HttpServer> _sockets;
  final String _state = _randomToken();

  /// The number of the last page served. Reloading the page serves another one.
  int _lastPage = 0;

  /// Starts serving [origin]. The browser decides the outcome of [attempt].
  static Future<LoopbackLoginServer> start(
    Uri origin,
    TelegramLoginConfig config,
    String? nonce,
    LibraryLoginAttempt attempt,
  ) async {
    final sockets = <HttpServer>[];
    try {
      sockets.add(
        await HttpServer.bind(InternetAddress.loopbackIPv4, origin.port),
      );
    } on SocketException catch (e) {
      throw TelegramLoginException(
        TelegramLoginErrorCode.presentationFailed,
        'Could not listen to $origin: ${e.osError?.message ?? e.message}',
      );
    }
    if (origin.host == 'localhost') {
      // Browsers may try IPv6 first. Without it they fall back to IPv4.
      try {
        sockets.add(
          await HttpServer.bind(InternetAddress.loopbackIPv6, origin.port),
        );
      } on SocketException {
        // IPv6 is disabled.
      }
    }
    return LoopbackLoginServer._(origin, config, nonce, attempt, sockets);
  }

  /// The address of the login page.
  Uri get loginUri =>
      _origin.replace(path: '/', queryParameters: {'state': _state});

  /// Stops serving, after the responses in progress.
  Future<void> close() =>
      Future.wait([for (final socket in _sockets) socket.close()]);

  Future<void> _handle(HttpRequest request) async {
    // The next login may use the same port: do not let the browser reuse a
    // connection to a server that is gone.
    final response = request.response..persistentConnection = false;
    try {
      // The host check defeats DNS rebinding.
      if (request.headers.value(HttpHeaders.hostHeader) != _origin.authority ||
          request.uri.queryParameters['state'] != _state) {
        response.statusCode = HttpStatus.forbidden;
      } else {
        switch ((request.method, request.uri.path)) {
          case ('GET', '/'):
            _writePage(response);
          case ('POST', '/result'):
            final (:idToken, :error) = await _readOutcome(request);
            response.statusCode = HttpStatus.noContent;
            // Answer first: ending the attempt stops the server.
            await response.close();
            _attempt.complete(idToken: idToken, error: error);
          case ('POST', '/closed'):
            response.statusCode = HttpStatus.noContent;
            await response.close();
            // When the page is reloaded, the browser requests the new one
            // before it closes the old one.
            if (request.uri.queryParameters['page'] == '$_lastPage') {
              _attempt.cancel('The user closed the login page.');
            }
          default:
            response.statusCode = HttpStatus.notFound;
        }
      }
    } on FormatException {
      response.statusCode = HttpStatus.badRequest;
    } on IOException {
      // The browser went away. There is nobody to answer to.
    } finally {
      unawaited(response.close().then((_) {}, onError: (_) {}));
    }
  }

  void _writePage(HttpResponse response) {
    final page = LoginPage(
      config: _config,
      nonce: _nonce,
      state: _state,
      number: ++_lastPage,
    );
    response.headers
      ..contentType = ContentType.html
      ..set(HttpHeaders.cacheControlHeader, 'no-store')
      ..set('Content-Security-Policy', page.contentSecurityPolicy)
      ..set('X-Content-Type-Options', 'nosniff');
    response.write(page.html);
  }

  static Future<({String? idToken, String? error})> _readOutcome(
    HttpRequest request,
  ) async => switch (jsonDecode(await utf8.decodeStream(request))) {
    {'id_token': final String idToken} => (idToken: idToken, error: null),
    {'error': final String error} => (idToken: null, error: error),
    _ => throw const FormatException('Unexpected body.'),
  };

  static String _randomToken() {
    final random = Random.secure();
    final bytes = List.generate(32, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }
}
