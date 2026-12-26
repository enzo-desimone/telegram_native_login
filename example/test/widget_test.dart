import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_native_login/telegram_native_login.dart';
import 'package:telegram_native_login/telegram_native_login_platform_interface.dart';
import 'package:telegram_native_login_example/main.dart';
import 'package:telegram_native_login_example/src/bot.dart';
import 'package:telegram_native_login_example/src/punched_tape.dart';

/// Shows how to fake the login in the tests of an app.
final class FakeTelegramNativeLogin extends TelegramNativeLoginPlatform {
  FakeTelegramNativeLogin(this.onSignIn);

  final Future<String> Function() onSignIn;
  TelegramLoginConfig? config;

  @override
  Future<String> signIn(TelegramLoginConfig config, {String? nonce}) {
    this.config = config;
    return onSignIn();
  }

  @override
  Future<bool> cancel() async => false;
}

const bot = Bot(
  clientId: '123456789',
  androidLoginHost: 'app123456-login.tg.dev',
  appleLoginHost: 'app654321-login.tg.dev',
  loginPage: 'https://example.com/telegram-login.html',
);

String idTokenOf(Map<String, Object> claims) =>
    'e30.${base64Url.encode(utf8.encode(jsonEncode(claims)))}.c2ln';

void main() {
  for (final path in const [
    'ios/Runner/Runner.entitlements',
    'macos/Runner/DebugProfile.entitlements',
    'macos/Runner/Release.entitlements',
  ]) {
    test('$path has the login domain of the bot', () {
      final entitlements = File(path).readAsStringSync();
      for (final service in ['applinks', 'webcredentials']) {
        expect(
          entitlements,
          contains('<string>$service:${demoBot.appleLoginHost}</string>'),
        );
      }
    });
  }

  test('the Android manifest has the login domain of the bot', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml');
    expect(
      manifest.readAsStringSync(),
      contains('android:host="${demoBot.androidLoginHost}"'),
    );
  });

  testWidgets('prints the user after the login', (tester) async {
    final login = FakeTelegramNativeLogin(
      () async => idTokenOf({
        'sub': '1',
        'name': 'Dasha K',
        'preferred_username': 'dasha_k',
        // Tests have no network: the photo cannot be loaded.
        'picture': 'https://example.com/dasha.jpg',
      }),
    );
    TelegramNativeLoginPlatform.instance = login;
    await tester.pumpWidget(const ExampleApp(bot: bot));
    await tester.tap(find.text('Phone number'));
    await tester.pump();
    await tester.tap(find.text('Log in with Telegram'));
    await tester.pumpAndSettle();

    expect(login.config?.clientId, '123456789');
    expect(login.config?.scopes, {TelegramLoginScope.profile});
    for (final strip in ['Dasha', 'K', '@dasha_k', 'ID 1', 'Not verified']) {
      expect(find.text(strip), findsOneWidget);
    }
  });

  testWidgets('shows errors, but not cancellations', (tester) async {
    var code = TelegramLoginErrorCode.network;
    TelegramNativeLoginPlatform.instance = FakeTelegramNativeLogin(
      () async => throw TelegramLoginException(code, 'Something went wrong.'),
    );
    await tester.pumpWidget(const ExampleApp(bot: bot));

    await tester.tap(find.text('Log in with Telegram'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Something went wrong.'), findsOneWidget);

    code = TelegramLoginErrorCode.cancelled;
    await tester.tap(find.text('Log in with Telegram'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Something went wrong.'), findsNothing);
    expect(find.text('Log in with Telegram'), findsOneWidget);
  });

  testWidgets('shows a sample without a login', (tester) async {
    await tester.pumpWidget(const ExampleApp(bot: bot));
    await tester.ensureVisible(find.text('Print a sample answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Print a sample answer'));
    await tester.pumpAndSettle();
    expect(find.text('Dasha'), findsOneWidget);
    expect(find.text('Sample'), findsOneWidget);
  });

  testWidgets('shows what Android and BotFather must agree on', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('telegram_native_login_example/app_identity'),
      (call) async => {
        'appId': 'com.example.app',
        'fingerprints': ['AB:CD'],
        'isLinkVerified': call.arguments == 'app123456-login.tg.dev',
      },
    );
    await tester.pumpWidget(const ExampleApp(bot: bot));
    await tester.pumpAndSettle();
    expect(find.text('Setup details'), findsNothing);

    await tester.tap(find.text('Show setup details'));
    await tester.pumpAndSettle();
    for (final value in [
      '123456789',
      'https://app123456-login.tg.dev/tglogin',
      'Verified by Android.',
      'com.example.app',
      'AB:CD',
    ]) {
      expect(find.text(value), findsOneWidget);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets(
    'uses the login domain of the app it runs in',
    (tester) async {
      final login = FakeTelegramNativeLogin(
        () async => idTokenOf({'sub': '1'}),
      );
      TelegramNativeLoginPlatform.instance = login;
      await tester.pumpWidget(const ExampleApp(bot: bot));
      await tester.tap(find.text('Log in with Telegram'));
      await tester.pumpAndSettle();

      final host = defaultTargetPlatform == TargetPlatform.android
          ? 'app123456-login.tg.dev'
          : 'app654321-login.tg.dev';
      expect(login.config?.redirectUri, 'https://$host/tglogin');

      await tester.tap(find.text('Show setup details'));
      await tester.pumpAndSettle();
      expect(find.text('https://$host/tglogin'), findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }),
  );

  for (final (name, size, textScale) in const [
    ('a small phone', Size(280, 560), 1.0),
    ('a phone with large text', Size(360, 740), 2.0),
    ('a phone in landscape', Size(740, 360), 1.0),
    ('a tablet', Size(820, 1180), 1.0),
    ('a desktop', Size(1920, 1080), 1.0),
  ]) {
    testWidgets('fits $name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(const ExampleApp());
      // Anything that overflows fails the test.
      await tester.ensureVisible(find.text('Print a sample answer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Print a sample answer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show setup details'));
      await tester.pumpAndSettle();
      expect(find.text('Setup details').hitTestable(), findsOneWidget);
      expect(find.text('Start over').hitTestable(), findsOneWidget);
    });
  }

  test('the tape is punched in ITA2', () {
    expect(ita2('Ré 9y').take(3), [0x0A, 0x04, 0x15]);
  });
}
