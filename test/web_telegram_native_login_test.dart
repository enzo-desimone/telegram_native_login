@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_native_login/src/platform/web/telegram_login_library.dart';
import 'package:telegram_native_login/src/platform/web/web_telegram_native_login.dart';
import 'package:telegram_native_login/telegram_native_login.dart';

/// The outcome that the library passes to its callback.
JSObject _response({String? idToken, String? error}) => JSObject()
  ..['id_token'] = idToken?.toJS
  ..['error'] = error?.toJS;

Matcher _throwsLogin(TelegramLoginErrorCode code) =>
    throwsA(isA<TelegramLoginException>().having((e) => e.code, 'code', code));

void main() {
  late WebTelegramNativeLogin platform;
  late List<Map<Object?, Object?>> requests;
  late int closed;
  // What the fake library does when it is asked to log in.
  late void Function(JSFunction callback) onAuth;

  setUp(() {
    platform = WebTelegramNativeLogin();
    requests = [];
    closed = 0;
    globalContext['Telegram'] = JSObject()
      ..['Login'] = (JSObject()
        ..['auth'] = (JSObject options, JSFunction callback) {
          requests.add(options.dartify()! as Map<Object?, Object?>);
          onAuth(callback);
        }.toJS
        ..['close'] = (() => closed++).toJS);
  });

  tearDown(() => globalContext.delete('Telegram'.toJS));

  test('logs in with the library', () async {
    onAuth = (callback) =>
        callback.callAsFunction(null, _response(idToken: 'a.b.c'));
    final idToken = await platform.signIn(
      const TelegramLoginConfig(
        clientId: '42',
        scopes: {TelegramLoginScope.phone, TelegramLoginScope.botAccess},
      ),
      nonce: 'n',
    );
    expect(idToken, 'a.b.c');
    expect(requests, [
      {
        'client_id': '42',
        'scope': ['phone', 'write'],
        'nonce': 'n',
      },
    ]);
  });

  test('reports the errors of the library', () async {
    onAuth = (callback) =>
        callback.callAsFunction(null, _response(error: 'popup_closed'));
    await expectLater(
      platform.signIn(const TelegramLoginConfig(clientId: '42')),
      _throwsLogin(TelegramLoginErrorCode.cancelled),
    );
  });

  test('reports a blocked popup, and leaves window.open as it was', () async {
    final original = globalContext['open'];
    addTearDown(() => globalContext['open'] = original);
    final blocked = ((JSAny? url, JSAny? target, JSAny? features) => null).toJS;
    globalContext['open'] = blocked;
    onAuth = (_) => globalContext.callMethod<JSAny?>(
      'open'.toJS,
      'about:blank'.toJS,
      ''.toJS,
      ''.toJS,
    );

    await expectLater(
      platform.signIn(const TelegramLoginConfig(clientId: '42')),
      _throwsLogin(TelegramLoginErrorCode.presentationFailed),
    );
    expect(globalContext['open'].strictEquals(blocked).toDart, isTrue);
  });

  test('can be cancelled', () async {
    expect(await platform.cancel(), isFalse);

    late JSFunction callback;
    onAuth = (value) => callback = value;
    final expectation = expectLater(
      platform.signIn(const TelegramLoginConfig(clientId: '42')),
      _throwsLogin(TelegramLoginErrorCode.cancelled),
    );
    expect(await platform.cancel(), isTrue);
    await expectation;
    expect(closed, 1);

    // The library notices later that its popup is gone.
    callback.callAsFunction(null, _response(error: 'popup_closed'));
  });

  test('recognizes the library only if it is complete', () {
    expect(TelegramLoginLibrary.loaded, isNotNull);
    // The Mini Apps script defines the same global.
    globalContext['Telegram'] = JSObject()..['WebApp'] = JSObject();
    expect(TelegramLoginLibrary.loaded, isNull);
    globalContext.delete('Telegram'.toJS);
    expect(TelegramLoginLibrary.loaded, isNull);
  });
}
