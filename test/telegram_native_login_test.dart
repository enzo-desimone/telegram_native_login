import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_native_login/telegram_native_login.dart';
import 'package:telegram_native_login/telegram_native_login_platform_interface.dart';

import 'src/id_tokens.dart';

final class _FakePlatform extends TelegramNativeLoginPlatform {
  Completer<String> attempt = Completer();
  String? nonce;

  @override
  Future<String> signIn(TelegramLoginConfig config, {String? nonce}) {
    this.nonce = nonce;
    return attempt.future;
  }

  @override
  Future<bool> cancel() async => false;
}

Matcher _throwsLogin(TelegramLoginErrorCode code) =>
    throwsA(isA<TelegramLoginException>().having((e) => e.code, 'code', code));

void main() {
  const telegramLogin = TelegramNativeLogin(
    TelegramLoginConfig(clientId: '42'),
  );
  late _FakePlatform platform;

  setUp(() {
    TelegramNativeLoginPlatform.instance = platform = _FakePlatform();
  });

  test('returns the token and the user it describes', () async {
    final idToken = encodeIdToken({
      'iss': 'https://oauth.telegram.org',
      'aud': '42',
      'sub': '9007199254740993',
      'id': 987654321,
      'name': 'Zoë Ünal',
      'given_name': 'Zoë',
      'family_name': 'Ünal',
      'preferred_username': 'zoe',
      'picture': 'https://example.com/zoe.jpg',
      'phone_number': '971577777777',
    });
    platform.attempt.complete(idToken);

    final result = await telegramLogin.signIn(nonce: 'n');
    expect(platform.nonce, 'n');
    expect(result.idToken, idToken);
    final user = result.user;
    expect(user.subject, '9007199254740993');
    expect(user.id, 987654321);
    expect(user.name, 'Zoë Ünal');
    expect(user.givenName, 'Zoë');
    expect(user.familyName, 'Ünal');
    expect(user.username, 'zoe');
    expect(user.photoUrl, Uri.parse('https://example.com/zoe.jpg'));
    expect(user.phoneNumber, '971577777777');
  });

  test('tolerates missing and unexpected claims', () async {
    platform.attempt.complete(
      encodeIdToken({'sub': '1', 'id': 'x', 'name': 7, 'picture': ''}),
    );
    final user = (await telegramLogin.signIn()).user;
    expect(user.subject, '1');
    expect(user.id, isNull);
    expect(user.name, isNull);
    expect(user.photoUrl, isNull);
  });

  test('rejects malformed tokens', () async {
    for (final idToken in [
      '',
      'a.b',
      'a.!.c',
      'a.e30.c',
      encodeIdToken('text'),
    ]) {
      platform.attempt = Completer()..complete(idToken);
      await expectLater(
        telegramLogin.signIn(),
        _throwsLogin(TelegramLoginErrorCode.invalidResponse),
        reason: idToken,
      );
    }
  });

  test('allows one login at a time', () async {
    final first = telegramLogin.signIn();
    await expectLater(
      telegramLogin.signIn(),
      _throwsLogin(TelegramLoginErrorCode.loginInProgress),
    );
    platform.attempt.completeError(
      const TelegramLoginException(TelegramLoginErrorCode.cancelled, ''),
    );
    await expectLater(first, _throwsLogin(TelegramLoginErrorCode.cancelled));

    platform.attempt = Completer()..complete(encodeIdToken({'sub': '1'}));
    await expectLater(telegramLogin.signIn(), completes);
  });

  test('keeps credentials and personal data out of logs', () async {
    final idToken = encodeIdToken({'sub': '1', 'phone_number': '97157'});
    platform.attempt.complete(idToken);
    final text = (await telegramLogin.signIn()).toString();
    expect(text, isNot(contains(idToken)));
    expect(text, isNot(contains('97157')));
  });
}
