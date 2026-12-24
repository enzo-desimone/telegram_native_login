import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:telegram_native_login/telegram_native_login.dart';

/// Checks that the implementation of the current platform is registered and
/// answers. A complete login needs a person, and a bot.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const telegramLogin = TelegramNativeLogin(
    TelegramLoginConfig(clientId: '123456789'),
  );

  testWidgets('there is nothing to cancel before a login', (tester) async {
    expect(await telegramLogin.cancel(), isFalse);
  });

  testWidgets('unrelated links are left to the app', (tester) async {
    expect(
      await telegramLogin.handleRedirect(Uri.parse('https://example.com/')),
      isFalse,
    );
  });
}
