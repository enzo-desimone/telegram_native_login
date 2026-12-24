import 'dart:async';
import 'dart:io';

import 'package:meta/meta.dart';

import '../../models/telegram_login_config.dart';
import '../../models/telegram_login_exception.dart';
import '../library/library_login_attempt.dart';
import '../telegram_native_login_platform.dart';
import 'loopback_login_server.dart';

/// Logs in through the system browser on Windows and Linux.
///
/// Telegram has no SDK for these systems, and documents its token endpoint as
/// requiring a client secret, which an app cannot keep. Its web library does
/// not need one, so the plugin serves a page that uses it, on the loopback
/// interface, for as long as the login lasts.
final class DesktopTelegramNativeLogin extends TelegramNativeLoginPlatform {
  /// Creates an implementation that shows the login page with [_openBrowser].
  DesktopTelegramNativeLogin({
    @visibleForTesting this._openBrowser = _openSystemBrowser,
  });

  final Future<void> Function(Uri uri) _openBrowser;
  LibraryLoginAttempt? _attempt;

  /// Makes this the implementation in use. Called by Flutter.
  static void registerWith() {
    TelegramNativeLoginPlatform.instance = DesktopTelegramNativeLogin();
  }

  @override
  Future<String> signIn(TelegramLoginConfig config, {String? nonce}) async {
    config.checkClientId();
    final origin = config.requireLoopbackOrigin();
    final attempt = _attempt = LibraryLoginAttempt();
    LoopbackLoginServer? server;
    try {
      server = await LoopbackLoginServer.start(origin, config, nonce, attempt);
      if (!attempt.isDone) await _openBrowser(server.loginUri);
      return await attempt.idToken;
    } finally {
      _attempt = null;
      await server?.close();
    }
  }

  @override
  Future<bool> cancel() async => _attempt?.cancel() ?? false;

  static Future<void> _openSystemBrowser(Uri uri) async {
    // Neither command goes through a shell, so the URI needs no escaping.
    final (command, arguments) = Platform.isWindows
        ? ('rundll32.exe', ['url.dll,FileProtocolHandler', '$uri'])
        : ('xdg-open', ['$uri']);
    try {
      await Process.start(command, arguments, mode: ProcessStartMode.detached);
    } on ProcessException catch (e) {
      throw TelegramLoginException(
        TelegramLoginErrorCode.presentationFailed,
        'Could not open the browser with $command: ${e.message}',
      );
    }
  }
}
