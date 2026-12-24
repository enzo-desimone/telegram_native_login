import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import '../models/telegram_login_config.dart';
import '../models/telegram_login_exception.dart';
import 'host/host_telegram_native_login.dart';

/// What a platform has to provide to support Telegram logins.
abstract class TelegramNativeLoginPlatform extends PlatformInterface {
  /// Creates a platform implementation.
  TelegramNativeLoginPlatform() : super(token: _token);

  static final Object _token = Object();

  static TelegramNativeLoginPlatform _instance = HostTelegramNativeLogin();

  /// The implementation in use.
  ///
  /// Defaults to the one backed by native code. The web and desktop
  /// implementations replace it when Flutter registers them.
  static TelegramNativeLoginPlatform get instance => _instance;

  static set instance(TelegramNativeLoginPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// Gets ready for the next [signIn]. Must not throw.
  Future<void> warmUp() async {}

  /// Runs a login and returns the encoded ID token.
  ///
  /// Throws a [TelegramLoginException] if the login does not succeed. The
  /// caller guarantees that there is no other login in progress.
  Future<String> signIn(TelegramLoginConfig config, {String? nonce});

  /// Cancels the login in progress. Returns whether there was one.
  Future<bool> cancel();

  /// Offers a redirect to the login in progress. Returns whether it was
  /// consumed.
  Future<bool> handleRedirect(Uri uri) async => false;
}
