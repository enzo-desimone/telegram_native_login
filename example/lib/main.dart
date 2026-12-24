import 'package:material_ui/material_ui.dart';
import 'package:telegram_native_login/telegram_native_login.dart';

/// Run the example with your own bot:
///
/// ```sh
/// flutter run --dart-define=TELEGRAM_CLIENT_ID=123456789
/// ```
const telegramLogin = TelegramNativeLogin(
  TelegramLoginConfig(
    clientId: String.fromEnvironment(
      'TELEGRAM_CLIENT_ID',
      defaultValue: '123456789',
    ),
    // Android, iOS and macOS. The scheme is also declared in
    // AndroidManifest.xml and in Info.plist.
    redirectUri: 'telegram-native-login-example://login',
    // Windows and Linux.
    loopbackOrigin: 'http://localhost:53682',
    scopes: {TelegramLoginScope.profile, TelegramLoginScope.phone},
  ),
);

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Telegram Native Login',
    theme: ThemeData(colorSchemeSeed: const Color(0xFF229ED9)),
    darkTheme: ThemeData(
      colorSchemeSeed: const Color(0xFF229ED9),
      brightness: Brightness.dark,
    ),
    home: const LoginPage(),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _isSigningIn = false;
  TelegramUser? _user;
  String? _error;

  @override
  void initState() {
    super.initState();
    telegramLogin.warmUp();
  }

  Future<void> _signIn() async {
    setState(() {
      _isSigningIn = true;
      _error = null;
    });
    TelegramUser? user;
    String? error;
    try {
      final result = await telegramLogin.signIn();
      // A real app sends result.idToken to its backend here, and considers the
      // user logged in only after the backend has validated it.
      user = result.user;
    } on TelegramLoginException catch (e) {
      // Closing the login is not an error for the user.
      if (e.code != TelegramLoginErrorCode.cancelled) error = e.message;
    }
    if (!mounted) return;
    setState(() {
      _isSigningIn = false;
      _user = user;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Telegram Native Login')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              if (_user case final user?)
                _UserDetails(
                  user: user,
                  onSignOut: () => setState(() => _user = null),
                )
              else if (_isSigningIn) ...[
                const CircularProgressIndicator(),
                const TextButton(onPressed: _cancel, child: Text('Cancel')),
              ] else
                FilledButton.icon(
                  onPressed: _signIn,
                  icon: const Icon(Icons.send),
                  label: const Text('Log in with Telegram'),
                ),
              if (_error case final error?)
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static void _cancel() => telegramLogin.cancel();
}

class _UserDetails extends StatelessWidget {
  const _UserDetails({required this.user, required this.onSignOut});

  final TelegramUser user;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) => Column(
    spacing: 8,
    children: [
      if (user.photoUrl case final photoUrl?)
        CircleAvatar(
          radius: 40,
          foregroundImage: NetworkImage(photoUrl.toString()),
        ),
      Text(
        user.name ?? user.subject,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      if (user.username case final username?) Text('@$username'),
      if (user.phoneNumber case final phoneNumber?) Text('+$phoneNumber'),
      TextButton(onPressed: onSignOut, child: const Text('Start over')),
    ],
  );
}
