import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_native_login/src/platform/host/host_telegram_native_login.dart';
import 'package:telegram_native_login/src/platform/host/messages.g.dart';
import 'package:telegram_native_login/telegram_native_login.dart';

final class _FakeHostApi implements TelegramLoginHostApi {
  LoginRequest? request;
  Future<LoginOutcome> Function() onSignIn = () async =>
      LoginSuccess(idToken: 'a.b.c');

  @override
  Future<LoginOutcome> signIn(LoginRequest request) {
    this.request = request;
    return onSignIn();
  }

  @override
  Future<bool> cancel() async => true;

  @override
  Future<bool> handleRedirect(String url) async => url == 'myapp://login';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Matcher _throwsLogin(TelegramLoginErrorCode code) =>
    throwsA(isA<TelegramLoginException>().having((e) => e.code, 'code', code));

void main() {
  const redirectUri = 'https://app42-login.tg.dev/tglogin';
  late _FakeHostApi api;
  late HostTelegramNativeLogin platform;

  setUp(() {
    api = _FakeHostApi();
    platform = HostTelegramNativeLogin(api: api);
  });

  test('sends the whole request', () async {
    final idToken = await platform.signIn(
      const TelegramLoginConfig(
        clientId: '42',
        redirectUri: redirectUri,
        callbackScheme: 'myapp',
        scopes: {TelegramLoginScope.phone, TelegramLoginScope.botAccess},
      ),
      nonce: 'n',
    );
    expect(idToken, 'a.b.c');
    final request = api.request!;
    expect(request.clientId, '42');
    expect(request.redirectUri, redirectUri);
    expect(request.callbackScheme, 'myapp');
    expect(request.scopes, ['openid', 'phone', 'telegram:bot_access']);
    expect(request.nonce, 'n');
  });

  test('translates every failure', () async {
    for (final code in LoginErrorCode.values) {
      api.onSignIn = () async =>
          LoginFailure(code: code, message: 'Oops', httpStatus: 503);
      await expectLater(
        platform.signIn(
          const TelegramLoginConfig(clientId: '42', redirectUri: redirectUri),
        ),
        throwsA(
          isA<TelegramLoginException>()
              .having((e) => e.code.name, 'code', code.name)
              .having((e) => e.message, 'message', 'Oops')
              .having((e) => e.httpStatus, 'httpStatus', 503),
        ),
      );
    }
  });

  test('translates channel errors', () async {
    api.onSignIn = () async => throw PlatformException(code: 'channel-error');
    await expectLater(
      platform.signIn(
        const TelegramLoginConfig(clientId: '42', redirectUri: redirectUri),
      ),
      _throwsLogin(TelegramLoginErrorCode.unknown),
    );
  });

  test('validates the configuration before calling the host', () async {
    for (final config in const [
      TelegramLoginConfig(clientId: '', redirectUri: redirectUri),
      TelegramLoginConfig(clientId: '42'),
      TelegramLoginConfig(clientId: '42', redirectUri: ''),
      TelegramLoginConfig(clientId: '42', redirectUri: 'myapp'),
      TelegramLoginConfig(clientId: '42', redirectUri: 'myapp:login'),
      TelegramLoginConfig(clientId: '42', redirectUri: 'http://example.com'),
      TelegramLoginConfig(clientId: '42', redirectUri: '$redirectUri?a=b'),
      TelegramLoginConfig(clientId: '42', redirectUri: '$redirectUri#a'),
    ]) {
      await expectLater(
        platform.signIn(config),
        _throwsLogin(TelegramLoginErrorCode.invalidConfiguration),
        reason: '${config.clientId} ${config.redirectUri}',
      );
    }
    expect(api.request, isNull);
  });

  test('forwards cancellations and redirects', () async {
    expect(await platform.cancel(), isTrue);
    expect(await platform.handleRedirect(Uri.parse('myapp://login')), isTrue);
    expect(await platform.handleRedirect(Uri.parse('myapp://home')), isFalse);
  });
}
