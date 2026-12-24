import 'package:flutter_test/flutter_test.dart';
import 'package:telegram_native_login/telegram_native_login.dart';
import 'package:telegram_native_login/telegram_native_login_platform_interface.dart';
import 'package:telegram_native_login_example/main.dart';

/// Shows how to fake the login in the tests of an app.
final class FakeTelegramNativeLogin extends TelegramNativeLoginPlatform {
  FakeTelegramNativeLogin(this.onSignIn);

  final Future<String> Function() onSignIn;

  @override
  Future<String> signIn(TelegramLoginConfig config, {String? nonce}) =>
      onSignIn();

  @override
  Future<bool> cancel() async => false;
}

void main() {
  testWidgets('shows the user after the login', (tester) async {
    // The payload is {"sub":"1","name":"Ada","preferred_username":"ada"}.
    TelegramNativeLoginPlatform.instance = FakeTelegramNativeLogin(
      () async => 'e30.eyJzdWIiOiIxIiwibmFtZSI6IkFkYSIsInByZWZlcnJlZF91c2VybmFtZSI6ImFkYSJ9.c2ln',
    );
    await tester.pumpWidget(const ExampleApp());
    await tester.tap(find.text('Log in with Telegram'));
    await tester.pumpAndSettle();

    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('@ada'), findsOneWidget);
  });

  testWidgets('shows errors, but not cancellations', (tester) async {
    var code = TelegramLoginErrorCode.network;
    TelegramNativeLoginPlatform.instance = FakeTelegramNativeLogin(
      () async => throw TelegramLoginException(code, 'Something went wrong'),
    );
    await tester.pumpWidget(const ExampleApp());

    await tester.tap(find.text('Log in with Telegram'));
    await tester.pumpAndSettle();
    expect(find.text('Something went wrong'), findsOneWidget);

    code = TelegramLoginErrorCode.cancelled;
    await tester.tap(find.text('Log in with Telegram'));
    await tester.pumpAndSettle();
    expect(find.text('Something went wrong'), findsNothing);
    expect(find.text('Log in with Telegram'), findsOneWidget);
  });
}
