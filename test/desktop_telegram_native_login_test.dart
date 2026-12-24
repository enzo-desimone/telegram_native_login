@TestOn('vm')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_native_login/src/platform/desktop/desktop_telegram_native_login.dart';
import 'package:telegram_native_login/telegram_native_login.dart';

Matcher _throwsLogin(TelegramLoginErrorCode code) =>
    throwsA(isA<TelegramLoginException>().having((e) => e.code, 'code', code));

/// Plays the part of the browser against the real loopback server.
void main() {
  late int port;
  late TelegramLoginConfig config;
  late Completer<Uri> openedPage;
  late DesktopTelegramNativeLogin platform;
  final client = HttpClient();

  setUp(() async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    port = socket.port;
    await socket.close();
    config = TelegramLoginConfig(
      clientId: '42',
      loopbackOrigin: 'http://127.0.0.1:$port',
      scopes: const {TelegramLoginScope.profile, TelegramLoginScope.botAccess},
    );
    openedPage = Completer();
    platform = DesktopTelegramNativeLogin(
      openBrowser: (uri) async => openedPage.complete(uri),
    );
  });

  tearDownAll(() => client.close(force: true));

  Future<(int, String)> send(
    String method,
    Uri uri, {
    Object? body,
    String? host,
  }) async {
    final request = await client.openUrl(method, uri);
    if (host != null) request.headers.set(HttpHeaders.hostHeader, host);
    if (body != null) request.write(body);
    final response = await request.close();
    return (response.statusCode, await utf8.decodeStream(response));
  }

  Uri endpoint(Uri page, String path) => page.replace(path: path);

  test('serves the login page and returns its token', () async {
    final login = platform.signIn(config, nonce: '</script>');
    final page = await openedPage.future;
    expect(page.origin, config.loopbackOrigin);

    final (status, html) = await send('GET', page);
    expect(status, HttpStatus.ok);
    expect(html, contains('"client_id":"42"'));
    expect(html, contains('"scope":["profile","write"]'));
    expect(html, contains(r'"nonce":"\u003c/script>"'));

    final (resultStatus, _) = await send(
      'POST',
      endpoint(page, '/result'),
      body: jsonEncode({'id_token': 'a.b.c'}),
    );
    expect(resultStatus, HttpStatus.noContent);
    expect(await login, 'a.b.c');

    // The port is released as soon as the login is over.
    await (await ServerSocket.bind(InternetAddress.loopbackIPv4, port)).close();
  });

  test('reports the errors of the login page', () async {
    for (final (error, code) in [
      ('popup_closed', TelegramLoginErrorCode.cancelled),
      ('access_denied', TelegramLoginErrorCode.accessDenied),
      ('library_not_loaded', TelegramLoginErrorCode.network),
      ('missing id_token', TelegramLoginErrorCode.invalidResponse),
      ('origin not allowed', TelegramLoginErrorCode.server),
    ]) {
      openedPage = Completer();
      final expectation = expectLater(
        platform.signIn(config),
        _throwsLogin(code),
        reason: error,
      );
      await send(
        'POST',
        endpoint(await openedPage.future, '/result'),
        body: jsonEncode({'error': error}),
      );
      await expectation;
    }
  });

  test('only answers the page of the current login', () async {
    final login = platform.signIn(config);
    final page = await openedPage.future;
    final result = endpoint(page, '/result');
    const body = '{"id_token":"forged"}';

    final forged = result.replace(queryParameters: {'state': 'guess'});
    final missing = Uri.parse('http://127.0.0.1:$port/result');
    expect((await send('POST', forged, body: body)).$1, HttpStatus.forbidden);
    expect((await send('POST', missing, body: body)).$1, HttpStatus.forbidden);
    expect(
      (await send('POST', result, body: body, host: 'evil.example')).$1,
      HttpStatus.forbidden,
    );
    for (final malformed in ['', '{}', '[]', '{"id_token":1}']) {
      expect(
        (await send('POST', result, body: malformed)).$1,
        HttpStatus.badRequest,
        reason: malformed,
      );
    }
    expect((await send('GET', result)).$1, HttpStatus.notFound);

    await send('POST', result, body: '{"id_token":"a.b.c"}');
    expect(await login, 'a.b.c');
  });

  test('closing the page cancels the login, reloading it does not', () async {
    var isOver = false;
    final expectation = expectLater(
      platform.signIn(config).whenComplete(() => isOver = true),
      _throwsLogin(TelegramLoginErrorCode.cancelled),
    );
    final page = await openedPage.future;

    // The request that a page sends when it is closed.
    Future<Uri> load() async {
      final (_, source) = await send('GET', page);
      final number = RegExp(r"'&page=(\d+)'").firstMatch(source)![1]!;
      final closed = endpoint(page, '/closed');
      return closed.replace(
        queryParameters: {...closed.queryParameters, 'page': number},
      );
    }

    final closeFirst = await load();
    // Browsers request the new page before they close the old one.
    final closeReloaded = await load();
    await send('POST', closeFirst);
    await pumpEventQueue();
    expect(isOver, isFalse);

    await send('POST', closeReloaded);
    await expectation;
  });

  test('can be cancelled at any time', () async {
    expect(await platform.cancel(), isFalse);

    // Before the browser opens.
    final early = expectLater(
      platform.signIn(config),
      _throwsLogin(TelegramLoginErrorCode.cancelled),
    );
    expect(await platform.cancel(), isTrue);
    await early;
    expect(openedPage.isCompleted, isFalse);

    // While the page is open.
    final late = expectLater(
      platform.signIn(config),
      _throwsLogin(TelegramLoginErrorCode.cancelled),
    );
    await openedPage.future;
    expect(await platform.cancel(), isTrue);
    await late;
    expect(await platform.cancel(), isFalse);
  });

  test('reports a port that is already in use', () async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
    addTearDown(socket.close);
    await expectLater(
      platform.signIn(config),
      _throwsLogin(TelegramLoginErrorCode.presentationFailed),
    );
  });

  test('validates the loopback origin', () async {
    for (final origin in [
      null,
      '',
      'localhost:1234',
      'http://localhost',
      'https://localhost:1234',
      'http://example.com:1234',
      'http://localhost:1234/path',
    ]) {
      await expectLater(
        platform.signIn(
          TelegramLoginConfig(clientId: '42', loopbackOrigin: origin),
        ),
        _throwsLogin(TelegramLoginErrorCode.invalidConfiguration),
        reason: origin,
      );
    }
  });
}
