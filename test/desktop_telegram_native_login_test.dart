@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_native_login/src/platform/desktop/desktop_telegram_native_login.dart';
import 'package:telegram_native_login/telegram_native_login.dart';

const _page = 'https://example.com/telegram-login.html';

Matcher _throwsLogin(TelegramLoginErrorCode code) =>
    throwsA(isA<TelegramLoginException>().having((e) => e.code, 'code', code));

/// Plays the part of the browser and of the login page.
void main() {
  late Completer<Uri> openedPage;
  late DesktopTelegramNativeLogin platform;
  final client = HttpClient();

  setUp(() {
    openedPage = Completer();
    platform = DesktopTelegramNativeLogin();
  });

  tearDownAll(() => client.close(force: true));

  TelegramLoginConfig config({
    String loginPage = _page,
    Map<String, String> pageParameters = const {},
    TelegramBrowserOpener? openBrowser,
  }) => TelegramLoginConfig(
    clientId: '42',
    scopes: const {TelegramLoginScope.profile, TelegramLoginScope.botAccess},
    desktop: TelegramDesktopConfig(
      loginPage: loginPage,
      pageParameters: pageParameters,
      openBrowser: openBrowser ?? (uri) async => openedPage.complete(uri),
    ),
  );

  /// Where the page open at [uri] sends the outcome.
  Uri endpoint(Uri uri) {
    final parameters = Uri.splitQueryString(uri.fragment);
    return Uri.http('127.0.0.1:${parameters['port']}', '/', {
      'state': parameters['state'],
    });
  }

  Future<HttpClientResponse> send(
    Uri uri,
    Map<String, String> form, {
    String method = 'POST',
    String? host,
  }) async {
    final request = await client.openUrl(method, uri);
    request.followRedirects = false;
    if (host != null) request.headers.set(HttpHeaders.hostHeader, host);
    request.write(Uri(queryParameters: form).query);
    final response = await request.close();
    await response.drain<void>();
    return response;
  }

  test('passes the login to the page, and returns its token', () async {
    const nonce = 'a+b &=#%41"</script>';
    final login = platform.signIn(
      config(pageParameters: {'lang': 'it', 'client_id': 'ignored'}),
      nonce: nonce,
    );
    final uri = await openedPage.future;
    expect(uri.removeFragment(), Uri.parse(_page));
    final parameters = Uri.splitQueryString(uri.fragment);
    expect(parameters, {
      'lang': 'it',
      'client_id': '42',
      'scope': 'profile write',
      'nonce': nonce,
      'port': matches(r'^\d+$'),
      'state': hasLength(43),
    });

    final response = await send(endpoint(uri), {'id_token': 'a.b.c'});
    expect(await login, 'a.b.c');

    // The browser goes back to the page, without the secrets of the login.
    expect(response.statusCode, HttpStatus.seeOther);
    final next = Uri.parse(response.headers.value('location')!);
    expect(next.removeFragment(), Uri.parse(_page));
    expect(Uri.splitQueryString(next.fragment), {
      'lang': 'it',
      'client_id': 'ignored',
      'outcome': 'success',
    });
  });

  test('reports the errors of the page', () async {
    for (final (error, code) in [
      ('access_denied', TelegramLoginErrorCode.accessDenied),
      ('library_not_loaded', TelegramLoginErrorCode.network),
      ('missing id_token', TelegramLoginErrorCode.invalidResponse),
      ('origin not allowed', TelegramLoginErrorCode.server),
    ]) {
      openedPage = Completer();
      final expectation = expectLater(
        platform.signIn(config()),
        _throwsLogin(code),
        reason: error,
      );
      final uri = await openedPage.future;
      final response = await send(endpoint(uri), {'error': error});
      expect(response.headers.value('location'), '$_page#outcome=failed');
      await expectation;
    }
  });

  test('only answers the page of the current login', () async {
    final login = platform.signIn(config());
    final target = endpoint(await openedPage.future);
    const forged = {'id_token': 'forged'};

    for (final uri in [
      target.replace(query: ''),
      target.replace(queryParameters: {'state': 'guess'}),
    ]) {
      expect((await send(uri, forged)).statusCode, HttpStatus.forbidden);
    }
    expect(
      (await send(target, forged, host: 'evil.example')).statusCode,
      HttpStatus.forbidden,
    );
    expect(
      (await send(target, forged, method: 'PUT')).statusCode,
      HttpStatus.methodNotAllowed,
    );

    await send(target, {'id_token': 'a.b.c'});
    expect(await login, 'a.b.c');
  });

  test('can be cancelled at any time', () async {
    expect(await platform.cancel(), isFalse);

    // Before the browser opens.
    final early = expectLater(
      platform.signIn(config()),
      _throwsLogin(TelegramLoginErrorCode.cancelled),
    );
    expect(await platform.cancel(), isTrue);
    await early;
    expect(openedPage.isCompleted, isFalse);

    // While the page is open.
    final late = expectLater(
      platform.signIn(config()),
      _throwsLogin(TelegramLoginErrorCode.cancelled),
    );
    final uri = await openedPage.future;
    expect(await platform.cancel(), isTrue);
    await late;
    expect(await platform.cancel(), isFalse);
    await expectLater(
      send(endpoint(uri), {'id_token': 'late'}),
      throwsA(isA<SocketException>()),
    );
  });

  test('supports a browser that is only over when it is closed', () async {
    final closed = Completer<void>();
    final login = platform.signIn(
      config(
        openBrowser: (uri) {
          openedPage.complete(uri);
          return closed.future;
        },
      ),
    );
    await send(endpoint(await openedPage.future), {'id_token': 'a.b.c'});
    expect(await login, 'a.b.c');
    closed.complete();
  });

  test(
    'reports a browser that does not open',
    () => expectLater(
      platform.signIn(
        config(openBrowser: (_) async => throw StateError('No browser')),
      ),
      _throwsLogin(TelegramLoginErrorCode.presentationFailed),
    ),
  );

  test(
    'reports a system that does not let it listen',
    () => IOOverrides.runZoned(
      () => expectLater(
        platform.signIn(config()),
        _throwsLogin(TelegramLoginErrorCode.presentationFailed),
      ),
      serverSocketBind:
          (_, _, {backlog = 0, v6Only = false, shared = false}) async =>
              throw const SocketException('Permission denied'),
    ),
  );

  test('validates the configuration', () async {
    for (final invalid in [
      const TelegramLoginConfig(clientId: '42'),
      for (final page in [
        '',
        'example.com/login.html',
        'http://localhost:1234',
        'https:///login.html',
        '$_page?a=b',
        '$_page#a',
      ])
        config(loginPage: page),
    ]) {
      await expectLater(
        platform.signIn(invalid),
        _throwsLogin(TelegramLoginErrorCode.invalidConfiguration),
        reason: invalid.desktop?.loginPage,
      );
    }
  });

  test('the command creates the page, and keeps it when it is there', () async {
    final directory = await Directory.systemTemp.createTemp('login_page');
    addTearDown(() => directory.delete(recursive: true));
    File file(String name) => File('${directory.path}/web/$name');
    Future<void> run() async {
      final result = await Process.run('dart', [
        'run',
        'telegram_native_login:create_login_page',
        '${directory.path}/web',
      ], runInShell: true);
      expect(result.exitCode, 0, reason: '${result.stderr}');
    }

    await run();
    final page = file('telegram-login.html');
    final script = file('telegram-login.js');
    expect(page.readAsStringSync(), contains('src="telegram-login.js"'));
    final original = script.readAsStringSync();

    page.writeAsStringSync('mine');
    script.writeAsStringSync('old');
    await run();
    expect(page.readAsStringSync(), 'mine');
    expect(script.readAsStringSync(), original);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
