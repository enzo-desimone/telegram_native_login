import 'package:flutter/services.dart';
import 'package:meta/meta.dart';

import '../../models/telegram_login_config.dart';
import '../../models/telegram_login_exception.dart';
import '../telegram_native_login_platform.dart';
import 'messages.g.dart';

/// Logs in through the native code of Android, iOS and macOS.
final class HostTelegramNativeLogin extends TelegramNativeLoginPlatform {
  /// Creates an implementation that talks to the host platform.
  HostTelegramNativeLogin({@visibleForTesting TelegramLoginHostApi? api})
    : _api = api ?? TelegramLoginHostApi();

  final TelegramLoginHostApi _api;

  @override
  Future<String> signIn(TelegramLoginConfig config, {String? nonce}) async {
    config.checkClientId();
    final request = LoginRequest(
      clientId: config.clientId,
      redirectUri: config.requireRedirectUri(),
      scopes: config.scopeValues,
      callbackScheme: config.callbackScheme,
      nonce: nonce,
    );
    final outcome = await _guard(() => _api.signIn(request));
    return switch (outcome) {
      LoginSuccess(:final idToken) => idToken,
      LoginFailure(:final code, :final message, :final httpStatus) =>
        throw TelegramLoginException(
          _errorCode(code),
          message,
          httpStatus: httpStatus,
        ),
    };
  }

  @override
  Future<bool> cancel() => _guard(_api.cancel);

  @override
  Future<bool> handleRedirect(Uri uri) =>
      _guard(() => _api.handleRedirect(uri.toString()));

  /// Expected failures are part of [LoginOutcome]. What is left are channel
  /// errors, such as a missing native implementation.
  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (e) {
      throw TelegramLoginException(
        TelegramLoginErrorCode.unknown,
        e.message ?? e.code,
      );
    }
  }

  static TelegramLoginErrorCode _errorCode(LoginErrorCode code) =>
      switch (code) {
        LoginErrorCode.cancelled => TelegramLoginErrorCode.cancelled,
        LoginErrorCode.accessDenied => TelegramLoginErrorCode.accessDenied,
        LoginErrorCode.invalidConfiguration =>
          TelegramLoginErrorCode.invalidConfiguration,
        LoginErrorCode.presentationFailed =>
          TelegramLoginErrorCode.presentationFailed,
        LoginErrorCode.network => TelegramLoginErrorCode.network,
        LoginErrorCode.server => TelegramLoginErrorCode.server,
        LoginErrorCode.invalidResponse =>
          TelegramLoginErrorCode.invalidResponse,
        LoginErrorCode.unknown => TelegramLoginErrorCode.unknown,
      };
}
