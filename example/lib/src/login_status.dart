import 'package:telegram_native_login/telegram_native_login.dart';

sealed class LoginStatus {
  const LoginStatus();
}

final class LoggedOut extends LoginStatus {
  const LoggedOut();
}

final class WaitingForTelegram extends LoginStatus {
  const WaitingForTelegram();
}

final class LoggedIn extends LoginStatus {
  const LoggedIn(this.result) : isSample = false;

  /// An invented user, to see the form filled in without a bot.
  const LoggedIn.sample()
    : isSample = true,
      result = const TelegramLoginResult(
        idToken: '',
        user: TelegramUser(
          subject: '1234567890',
          id: 1234567890,
          name: 'Dasha K',
          username: 'dasha_k',
          phoneNumber: '440000000000',
        ),
      );

  final TelegramLoginResult result;
  final bool isSample;
}

final class LoginFailed extends LoginStatus {
  const LoginFailed(this.error);

  final TelegramLoginException error;
}
