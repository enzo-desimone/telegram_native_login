/// Opens [uri] in a browser.
typedef TelegramBrowserOpener = Future<void> Function(Uri uri);

/// How users log in on Windows and Linux.
///
/// Telegram cannot redirect to an app on these systems. The login happens in
/// the browser instead, on a page of yours that hands the outcome to the app.
/// The README explains how to create it, and `doc/login-page.md` how to customize
/// it or write your own.
final class TelegramDesktopConfig {
  /// Creates a configuration.
  const TelegramDesktopConfig({
    required this.loginPage,
    this.pageParameters = const {},
    this.openBrowser,
  });

  /// The address of your login page, for example
  /// `https://example.com/telegram-login.html`.
  ///
  /// It must use HTTPS, and be registered exactly as it is here among the
  /// allowed URLs of the bot.
  final String loginPage;

  /// Values of your choice to pass to the page, for example to match the theme
  /// of the app.
  ///
  /// The page knows about `lang`, a language code such as `it`: it applies to
  /// the page and to Telegram's popup. The names that the plugin needs for
  /// itself are `client_id`, `scope`, `nonce`, `port`, `state` and `outcome`:
  /// it overrides them.
  ///
  /// They end up in the history of the browser: do not pass secrets.
  final Map<String, String> pageParameters;

  /// Opens the login page. Defaults to the default browser of the system.
  ///
  /// Set it to choose another browser, or to open it with a package that the
  /// app already uses. A failure makes the login fail with
  /// `TelegramLoginErrorCode.presentationFailed`.
  final TelegramBrowserOpener? openBrowser;
}
