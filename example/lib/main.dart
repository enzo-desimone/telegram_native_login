import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:telegram_native_login/telegram_native_login.dart';

import 'src/app_identity.dart';
import 'src/bot.dart';
import 'src/form_theme.dart';
import 'src/login_status.dart';
import 'src/setup_panel.dart';
import 'src/telegram_form.dart';

/// Run the example with your own bot. Copy `bot.sample.json` to `bot.json`,
/// write your values in it, and:
///
/// ```sh
/// flutter run --dart-define-from-file=bot.json
/// ```
void main() => runApp(const ExampleApp(bot: Bot.fromEnvironment()));

/// One configuration for all the platforms: each one reads what it needs.
TelegramNativeLogin telegramLogin(Bot bot, Set<TelegramLoginScope> scopes) =>
    TelegramNativeLogin(
      TelegramLoginConfig(
        clientId: bot.clientId,
        // Android, iOS and macOS.
        redirectUri: bot.redirectUri,
        // Windows and Linux.
        desktop: TelegramDesktopConfig(loginPage: bot.loginPage),
        scopes: scopes,
      ),
    );

class ExampleApp extends StatelessWidget {
  const ExampleApp({required this.bot, super.key});

  final Bot bot;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Telegram Native Login',
    debugShowCheckedModeBanner: false,
    theme: formTheme(Brightness.light),
    darkTheme: formTheme(Brightness.dark),
    home: LoginPage(bot: bot),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({required this.bot, super.key});

  final Bot bot;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  Set<TelegramLoginScope> _scopes = const {
    TelegramLoginScope.profile,
    TelegramLoginScope.phone,
  };
  LoginStatus _status = const LoggedOut();
  AppIdentity _identity = const AppIdentity();
  bool _showSetup = false;

  TelegramNativeLogin get _telegramLogin => telegramLogin(widget.bot, _scopes);

  @override
  void initState() {
    super.initState();
    _telegramLogin.warmUp();
    unawaited(_readIdentity());
  }

  Future<void> _readIdentity() async {
    final identity = await AppIdentity.read(loginHost: widget.bot.loginHost);
    if (mounted) setState(() => _identity = identity);
  }

  Future<void> _logIn() async {
    setState(() => _status = const WaitingForTelegram());
    LoginStatus status;
    try {
      final result = await _telegramLogin.signIn();
      // A real app sends result.idToken to its backend here, and considers the
      // user logged in only after the backend has validated it.
      status = LoggedIn(result);
    } on TelegramLoginException catch (e) {
      status = switch (e.code) {
        // The user changed their mind: it is not an error.
        TelegramLoginErrorCode.cancelled ||
        TelegramLoginErrorCode.accessDenied => const LoggedOut(),
        _ => LoginFailed(e),
      };
    }
    if (mounted) setState(() => _status = status);
  }

  @override
  Widget build(BuildContext context) => TelegramForm(
    status: _status,
    isBotReady: widget.bot.isReady,
    scopes: _scopes,
    onScopesChanged: (scopes) => setState(() => _scopes = scopes),
    onLogIn: _logIn,
    onCancel: _telegramLogin.cancel,
    onStartOver: () => setState(() => _status = const LoggedOut()),
    onShowSample: () => setState(() => _status = LoggedIn.sample()),
    onToggleSetup: () => setState(() => _showSetup = !_showSetup),
    setup: _showSetup ? SetupPanel(bot: widget.bot, identity: _identity) : null,
  );
}
