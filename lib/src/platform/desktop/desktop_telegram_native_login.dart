import 'dart:async';
import 'dart:io';

import '../../models/telegram_desktop_config.dart';
import '../../models/telegram_login_config.dart';
import '../../models/telegram_login_exception.dart';
import '../library/library_login_attempt.dart';
import '../telegram_native_login_platform.dart';
import 'loopback_login_server.dart';

/// Logs in through the system browser on Windows and Linux.
///
/// Telegram has no SDK for these systems. It does not redirect to local
/// addresses, and documents its token endpoint as requiring a client secret,
/// which an app cannot keep. Its web library needs neither, so the login runs
/// in a page published by the developer, which hands the outcome to the app over
/// the loopback interface.
final class DesktopTelegramNativeLogin extends TelegramNativeLoginPlatform {
  LibraryLoginAttempt? _attempt;

  /// Makes this the implementation in use. Called by Flutter.
  static void registerWith() {
    TelegramNativeLoginPlatform.instance = DesktopTelegramNativeLogin();
  }

  @override
  Future<String> signIn(TelegramLoginConfig config, {String? nonce}) async {
    config.checkClientId();
    final (desktop, page) = config.requireDesktop();
    final attempt = _attempt = LibraryLoginAttempt();
    LoopbackLoginServer? server;
    try {
      server = await LoopbackLoginServer.start(
        attempt,
        page: page,
        pageParameters: desktop.pageParameters,
      );
      if (!attempt.isDone) {
        final uri = server.loginUri(config, nonce: nonce);
        // Not awaited: it may only complete when the browser is closed.
        unawaited(
          _present(desktop.openBrowser ?? _openSystemBrowser, uri, attempt),
        );
      }
      return await attempt.idToken;
    } finally {
      _attempt = null;
      await server?.close();
    }
  }

  @override
  Future<bool> cancel() async => _attempt?.cancel() ?? false;

  static Future<void> _present(
    TelegramBrowserOpener openBrowser,
    Uri uri,
    LibraryLoginAttempt attempt,
  ) async {
    try {
      await openBrowser(uri);
    } on Object catch (e) {
      attempt.fail(
        TelegramLoginException(
          TelegramLoginErrorCode.presentationFailed,
          'Could not open the browser: $e',
        ),
      );
    }
  }

  static Future<void> _openSystemBrowser(Uri uri) async {
    // Neither command goes through a shell, so the URI needs no escaping.
    final (command, arguments) = Platform.isWindows
        ? ('rundll32.exe', ['url.dll,FileProtocolHandler', '$uri'])
        : ('xdg-open', ['$uri']);
    await Process.start(command, arguments, mode: ProcessStartMode.detached);
  }
}
