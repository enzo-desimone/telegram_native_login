import 'dart:convert';

import '../../models/telegram_login_config.dart';
import '../library/library_login_attempt.dart';

/// The page that runs Telegram's web library in the system browser.
final class LoginPage {
  /// Creates the page of the login identified by [state].
  const LoginPage({
    required this.config,
    required this.nonce,
    required this.state,
    required this.number,
  });

  /// The bot to log in with.
  final TelegramLoginConfig config;

  /// The value to copy to the ID token.
  final String? nonce;

  /// The secret that authenticates the page to the loopback server.
  final String state;

  /// Tells this page from the ones already served for the same login.
  final int number;

  /// Only lets the page run its own script and Telegram's.
  ///
  /// The library styles its button with an inline style sheet.
  String get contentSecurityPolicy =>
      "default-src 'none'; "
      "script-src 'nonce-$state' https://oauth.telegram.org; "
      "style-src 'unsafe-inline'; "
      'img-src data:; '
      "connect-src 'self'; "
      "base-uri 'none'; "
      "form-action 'none'; "
      "frame-ancestors 'none'";

  /// The source of the page.
  String get html =>
      '''
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Log in with Telegram</title>
<style>
  :root { color-scheme: light dark; }
  body {
    margin: 0; min-height: 100vh; display: grid; place-content: center;
    justify-items: center; gap: 24px; padding: 24px; box-sizing: border-box;
    font: 16px/1.5 system-ui, sans-serif; text-align: center;
  }
  p { margin: 0; max-width: 28em; }
</style>
</head>
<body>
<p id="message" role="status">Log in to continue to the app.</p>
<button id="login" class="tg-auth-button">Log in with Telegram</button>
<script src="https://oauth.telegram.org/js/telegram-login.js"></script>
<script nonce="$state">
(() => {
  const {options, state} = ${_encodeForScript({
        'options': {'client_id': config.clientId, 'scope': config.libraryScopes, 'nonce': ?nonce},
        'state': state,
      })};
  const message = document.getElementById('message');
  const button = document.getElementById('login');
  const endpoint = (path) => path + '?state=' + encodeURIComponent(state);
  let isDone = false;

  const finish = async (outcome, text) => {
    isDone = true;
    button.remove();
    try {
      const response = await fetch(endpoint('/result'), {
        method: 'POST',
        headers: {'Content-Type': 'application/json'},
        body: JSON.stringify(outcome),
      });
      if (!response.ok) throw new Error(response.status);
      message.textContent = text;
    } catch (_) {
      message.textContent = 'The app is not waiting for this login anymore. Start again from the app.';
    }
  };

  if (!window.Telegram?.Login) {
    finish({error: '${LibraryLoginAttempt.libraryNotLoaded}'}, 'Telegram could not be reached. You can close this page.');
    return;
  }

  Telegram.Login.init(options, ({id_token, error}) => {
    if (isDone) return;
    if (id_token) {
      finish({id_token}, 'You are logged in. You can close this page and go back to the app.');
    } else if (error === 'popup_closed') {
      message.textContent = 'The login was not completed. Try again, or close this page to cancel.';
    } else {
      finish({error: String(error)}, 'The login failed. You can close this page and go back to the app.');
    }
  });

  addEventListener('pagehide', () => {
    if (!isDone) navigator.sendBeacon(endpoint('/closed') + '&page=$number');
  });
})();
</script>
</body>
</html>
''';

  /// Encodes [value] as JSON that cannot close the script element.
  static String _encodeForScript(Object value) =>
      jsonEncode(value).replaceAll('<', r'\u003c');
}
